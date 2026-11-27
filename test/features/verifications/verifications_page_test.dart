import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/verifications/presentation/verifications_page.dart';

http.Response json(Object? body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json'});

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
    expect(find.text('El monto es menor que la inicial.'), findsOneWidget);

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
}
