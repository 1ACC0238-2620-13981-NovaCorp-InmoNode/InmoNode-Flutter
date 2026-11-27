import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

http.Response json(Object? body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

const statement = {
  'id': 3,
  'transactionId': 'tx-1',
  'projectId': 1,
  'projectName': 'Villa del Sol',
  'lotId': 9,
  'lotCode': 'A-02',
  'currency': 'PEN',
  'balance': 62230.44,
  'progressPercentage': 16.2,
  'fullyPaid': false,
  'overdueInstallments': 0,
  'nextInstallment': {'number': 1, 'dueDate': '2026-12-27', 'amountDue': 2100.5, 'status': 'PENDING'},
  'dueSoon': false,
};

const blocked = {
  'transactionId': 'tx-1',
  'status': 'BLOCKED',
  'initialAmount': 4500,
  'currency': 'PEN',
  'evidences': <Object>[],
  'totalCount': 0,
  'page': 1,
  'limit': 20,
};

void main() {
  tearDown(() => getIt.reset());

  testWidgets('Mis lotes reloads when the buyer acts elsewhere, though the navigation keeps it alive', (tester) async {
    final activity = BuyerActivity();
    getIt.registerSingleton<BuyerActivity>(activity);
    var statements = <Object>[];
    final paths = <String>[];
    final api = BuyerApi(
      MockClient((request) async {
        paths.add(request.url.path);
        return json({
          'totals': [
            if (statements.isNotEmpty)
              {'currency': 'PEN', 'lots': 1, 'invested': 12000, 'debt': 62230.44, 'progressPercentage': 16.2},
          ],
          'statements': statements,
        });
      }),
    );
    await tester.pumpWidget(MaterialApp(home: BuyerAssetsPage(api: api)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aún no tienes estados de cuenta'), findsOneWidget);

    statements = [statement];
    activity.changed();
    await tester.pumpAndSettle();

    expect(find.text('Villa del Sol · Lote A-02'), findsOneWidget);
    expect(find.text('Saldo S/ 62,230.44 · Avance 16.2 %'), findsOneWidget);
    expect(find.text('Próxima cuota: N.º 1 por S/ 2,100.50, vence el 27/12/2026'), findsOneWidget);
    expect(find.text('S/ 12,000.00'), findsOneWidget);
    expect(paths, hasLength(2));
    expect(paths, everyElement(endsWith('/account-statements')));
  });

  testWidgets('a saved co-owner shows right away, though the contract names it only once issued', (tester) async {
    Map<String, dynamic>? posted;
    String? postedPath;
    final api = BuyerApi(
      MockClient((request) async {
        if (request.method == 'POST') {
          postedPath = request.url.path;
          posted = jsonDecode(request.body) as Map<String, dynamic>;
          return json(posted);
        }
        if (request.url.path.endsWith('/payment-evidences')) return json(blocked);
        return json({'transactionId': 'tx-1', 'availability': 'NOT_AVAILABLE', 'coOwner': null});
      }),
    );
    await tester.pumpWidget(MaterialApp(home: ReservationPage(api: api, transactionId: 'tx-1')));
    await tester.pumpAndSettle();
    expect(find.text('Lote separado: adjunta tu comprobante'), findsOneWidget);
    expect(find.text('Inicial: S/ 4,500.00'), findsOneWidget);

    await tester.tap(find.text('Designar co-propietario'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre completo'), 'Ana Pérez');
    await tester.enterText(find.widgetWithText(TextFormField, 'DNI (8 dígitos)'), '12345678');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(postedPath, endsWith('/reservations/tx-1/co-owner'));
    expect(posted, {'fullName': 'Ana Pérez', 'documentType': 'DNI', 'documentNumber': '12345678'});
    expect(find.text('Co-propietario registrado. Figurará en el contrato.'), findsOneWidget);
    expect(find.text('Co-propietario: Ana Pérez (DNI 12345678)'), findsOneWidget);
    expect(find.text('Cambiar co-propietario'), findsOneWidget);
  });

  testWidgets('an issued contract explains the addendum instead of offering a co-owner change', (tester) async {
    final api = BuyerApi(
      MockClient((request) async {
        if (request.url.path.endsWith('/payment-evidences')) return json({...blocked, 'status': 'VERIFIED'});
        return json({
          'transactionId': 'tx-1',
          'availability': 'ISSUED',
          'contractId': 7,
          'issuedAt': DateTime(2026, 11, 27, 17, 19).toUtc().toIso8601String(),
          'coOwner': {'fullName': 'Ana Pérez', 'documentType': 'DNI', 'documentNumber': '12345678'},
          'status': 'SIGNATURE_REQUESTED',
        });
      }),
    );
    await tester.pumpWidget(MaterialApp(home: ReservationPage(api: api, transactionId: 'tx-1')));
    await tester.pumpAndSettle();

    expect(find.text('Pago verificado'), findsOneWidget);
    expect(find.text('Emitido el 27/11/2026 17:19'), findsOneWidget);
    expect(find.text('Pendiente de tu firma electrónica'), findsOneWidget);
    expect(find.text('Co-propietario: Ana Pérez (DNI 12345678)'), findsOneWidget);
    expect(find.textContaining('solicita una adenda'), findsOneWidget);
    expect(find.text('Designar co-propietario'), findsNothing);
    expect(find.text('Cambiar co-propietario'), findsNothing);
    expect(find.text('Dar conformidad al contrato'), findsOneWidget);
  });
}
