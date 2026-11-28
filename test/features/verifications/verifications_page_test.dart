import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/verifications/presentation/verifications_page.dart';

http.Response json(Object? body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  testWidgets('a rejection asks for its reason, sends it and confirms it', (tester) async {
    final posts = <String, Object?>{};
    var pending = [
      {
        'evidenceId': 5,
        'amount': 4000,
        'currency': 'PEN',
        'operationDate': '2026-11-26',
        'operationCode': 'OP-778',
        'manuallyCorrected': false,
        'late': false,
        'submittedAt': DateTime(2026, 11, 27, 9, 30).toUtc().toIso8601String(),
        'channel': 'WEB',
        'initialAmount': 4500,
        'lotCode': 'A-02',
        'identityDocumentPending': false,
      },
    ];
    final api = BuyerApi(
      MockClient((request) async {
        if (request.method == 'POST') {
          posts[request.url.path] = jsonDecode(request.body);
          pending = [];
          return http.Response('', 204);
        }
        return json({'items': pending, 'totalCount': pending.length, 'page': 1, 'limit': 20});
      }),
    );
    await tester.pumpWidget(MaterialApp(home: VerificationsPage(api: api)));
    await tester.pumpAndSettle();
    expect(find.text('Lote A-02 · S/ 4,000.00'), findsOneWidget);
    expect(find.text('Inicial de la separación: S/ 4,500.00'), findsOneWidget);
    expect(find.text('El monto es menor que la inicial: solo puede rechazarse.'), findsOneWidget);

    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el motivo del rechazo.'), findsOneWidget);
    expect(posts, isEmpty);

    await tester.enterText(find.byType(TextFormField), 'Monto incompleto');
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(posts.values.single, {'reason': 'Monto incompleto'});
    expect(posts.keys.single, endsWith('/verifications/5/reject'));
    expect(find.text('Comprobante rechazado. El comprador verá el motivo.'), findsOneWidget);
    expect(find.text('0 comprobantes pendientes'), findsOneWidget);
  });

  Map<String, Object?> withVoucher(String url, DateTime expiresAt) => {
    'evidenceId': 7,
    'amount': 4500,
    'currency': 'PEN',
    'operationDate': '2026-11-26',
    'operationCode': 'OP-901',
    'late': false,
    'submittedAt': DateTime(2026, 11, 27, 9, 30).toUtc().toIso8601String(),
    'channel': 'WEB',
    'initialAmount': 4500,
    'lotCode': 'A-03',
    'voucherFileUrl': url,
    'voucherFileUrlExpiresAt': expiresAt.toUtc().toIso8601String(),
    'identityDocumentPending': false,
  };

  testWidgets('the voucher opens from its card while its link lasts', (tester) async {
    var reads = 0;
    final opened = <String>[];
    final api = BuyerApi(
      MockClient((request) async {
        reads++;
        final item = withVoucher('https://files.test/voucher-1', DateTime.now().add(const Duration(minutes: 9)));
        return json({'items': [item], 'totalCount': 1, 'page': 1, 'limit': 20});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationsPage(api: api, openLink: (url) async {
          opened.add(url);
          return true;
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ver documento de identidad'), findsNothing);

    await tester.tap(find.text('Ver comprobante'));
    await tester.pumpAndSettle();

    expect(opened, ['https://files.test/voucher-1']);
    expect(reads, 1);
  });

  testWidgets('a web voucher shows the data and the photo of the document the buyer registered (US-19, Scenario 3)', (
    tester,
  ) async {
    final opened = <String>[];
    final registered = {
      ...withVoucher('https://files.test/voucher-1', DateTime.now().add(const Duration(minutes: 9))),
      'identityDocumentUrl': 'https://files.test/buyer-profiles/7/photo.jpg',
      'identityDocumentUrlExpiresAt': DateTime.now().add(const Duration(minutes: 9)).toUtc().toIso8601String(),
      'buyer': {'documentType': 'DNI', 'documentNumber': '45678912', 'fullName': 'Ana Quispe', 'phone': '987654321'},
    };
    final api = BuyerApi(
      MockClient((request) async => json({'items': [registered], 'totalCount': 1, 'page': 1, 'limit': 20})),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationsPage(api: api, openLink: (url) async {
          opened.add(url);
          return true;
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Comprador: Ana Quispe · DNI 45678912 · Tel. 987654321'), findsOneWidget);
    expect(find.textContaining('no registró sus datos'), findsNothing);
    await tester.tap(find.text('Ver documento de identidad'));
    await tester.pumpAndSettle();
    expect(opened, ['https://files.test/buyer-profiles/7/photo.jpg']);
  });

  testWidgets('a web voucher whose buyer never registered their data says so', (tester) async {
    final item = withVoucher('https://files.test/voucher-1', DateTime.now().add(const Duration(minutes: 9)));
    final api = BuyerApi(MockClient((request) async => json({'items': [item], 'totalCount': 1, 'page': 1, 'limit': 20})));
    await tester.pumpWidget(MaterialApp(home: VerificationsPage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('El comprador no registró sus datos ni la foto de su documento.'), findsOneWidget);
    expect(find.textContaining('Comprador:'), findsNothing);
    expect(find.text('Ver documento de identidad'), findsNothing);
  });

  testWidgets('an expired voucher link is read again from the queue before opening it', (tester) async {
    var reads = 0;
    final opened = <String>[];
    final api = BuyerApi(
      MockClient((request) async {
        reads++;
        final item = reads == 1
            ? withVoucher('https://files.test/old', DateTime.now().subtract(const Duration(minutes: 1)))
            : withVoucher('https://files.test/new', DateTime.now().add(const Duration(minutes: 10)));
        return json({'items': [item], 'totalCount': 1, 'page': 1, 'limit': 20});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationsPage(api: api, openLink: (url) async {
          opened.add(url);
          return true;
        }),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ver comprobante'));
    await tester.pumpAndSettle();

    expect(opened, ['https://files.test/new']);
    expect(reads, 2);
  });

  testWidgets('approving a voucher tells the contract queue', (tester) async {
    var approved = 0;
    var pending = [withVoucher('https://files.test/voucher-1', DateTime.now().add(const Duration(minutes: 9)))];
    final api = BuyerApi(
      MockClient((request) async {
        if (request.method == 'POST') {
          pending = [];
          return http.Response('', 204);
        }
        return json({'items': pending, 'totalCount': pending.length, 'page': 1, 'limit': 20});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationsPage(api: api, onApproved: () => approved++),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(approved, 1);
    expect(find.text('Comprobante aprobado. El lote queda reservado.'), findsOneWidget);
  });

  testWidgets('a voucher under the initial that cannot be approved says why', (tester) async {
    var approved = 0;
    var reads = 0;
    final pending = [
      {...withVoucher('https://files.test/voucher-1', DateTime.now().add(const Duration(minutes: 9))), 'amount': 4000},
    ];
    final api = BuyerApi(
      MockClient((request) async {
        if (request.method == 'POST') {
          // As the Web Services answer it in Spanish: the reason is only in the details, in English.
          return json({
            'code': 'BUSINESS_RULE_VIOLATION',
            'message': 'Violación de regla de negocio',
            'details': 'the evidence amount 4000 is less than the down payment 4500 PEN',
          }, 422);
        }
        reads++;
        return json({'items': pending, 'totalCount': pending.length, 'page': 1, 'limit': 20});
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VerificationsPage(api: api, onApproved: () => approved++),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aprobar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No se puede aprobar: el monto de S/ 4,000.00 no cubre la inicial de S/ 4,500.00. '
        'Recházalo e indica el motivo al comprador.',
      ),
      findsOneWidget,
    );
    expect(find.text('Violación de regla de negocio'), findsNothing);
    expect(approved, 0);
    expect(reads, 2);
    expect(find.text('Lote A-03 · S/ 4,000.00'), findsOneWidget);
  });

  group('decisionRefusal', () {
    final item = <String, dynamic>{'amount': 4500, 'initialAmount': 4500, 'currency': 'PEN'};
    String? refusal(String code, String details, {bool approve = true}) => decisionRefusal(
      item,
      ApiException(statusCode: 422, code: code, message: 'Violación de regla de negocio', details: details),
      approve: approve,
    );

    test('names each reason the Web Services give to refuse an approval', () {
      expect(
        refusal('BUSINESS_RULE_VIOLATION', 'the evidence is late: it arrived after the reservation stopped holding '
            'its lot; reject it'),
        'No se puede aprobar: el comprobante llegó fuera de plazo. Recházalo e indica el motivo al comprador.',
      );
      expect(
        refusal('BUSINESS_RULE_VIOLATION', 'the reservation is VERIFIED, not waiting for verification'),
        'Esta separación ya no espera verificación. La lista se actualizó.',
      );
      expect(
        refusal('BUSINESS_RULE_VIOLATION', 'the evidence is in USD but the down payment is in PEN'),
        'No se puede aprobar: el comprobante está en otra moneda que la inicial. '
        'Recházalo e indica el motivo al comprador.',
      );
      expect(
        refusal('BUSINESS_RULE_VIOLATION', 'a rule this version does not know'),
        'No se puede aprobar este comprobante. Revisa sus datos o recházalo.',
      );
    });

    test('says a voucher decided elsewhere is gone, and leaves other errors as they are', () {
      expect(
        refusal('PAYMENT_EVIDENCE_CONFLICT', 'payment evidence 7 is already APPROVED', approve: false),
        'Este comprobante ya fue decidido. La lista se actualizó.',
      );
      expect(
        refusal('PAYMENT_EVIDENCE_NOT_FOUND', 'payment evidence 7'),
        'Este comprobante ya no está en la bandeja. La lista se actualizó.',
      );
      expect(refusal('BUSINESS_RULE_VIOLATION', 'anything', approve: false), isNull);
      expect(refusal('INTERNAL_ERROR', 'boom'), isNull);
    });
  });
}
