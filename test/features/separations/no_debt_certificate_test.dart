import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';

import 'fake_buyer_backend.dart';

Map<String, dynamic> statement({required bool settled, num balance = 0}) => {
  'id': 3,
  'transactionId': 'tx-1',
  'projectId': 1,
  'projectName': 'Villa del Sol',
  'lotId': 9,
  'lotCode': 'A-02',
  'currency': 'PEN',
  'paidAmount': 12000,
  'balance': balance,
  'progressPercentage': settled ? 100 : 16.2,
  'fullyPaid': settled,
  'overdueInstallments': 0,
  'dueSoon': false,
};

void main() {
  late FakeBuyerBackend backend;

  setUp(() => backend = FakeBuyerBackend());

  Future<void> open(WidgetTester tester, Map<String, dynamic> item) async {
    backend.on('GET', 'account-statements', {
      'totals': <Object>[],
      'statements': [item],
    });
    await tester.pumpWidget(MaterialApp(home: BuyerAssetsPage(api: backend.api)));
    await tester.pumpAndSettle();
  }

  Future<void> askForCertificate(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(OutlinedButton, 'Certificado de no adeudo'));
    await tester.pumpAndSettle();
  }

  testWidgets('a lot that still owes tells the exact amount missing and asks for no certificate (US-26, Scenario 2)', (
    tester,
  ) async {
    await open(tester, statement(settled: false, balance: 62230.44));

    await askForCertificate(tester);

    expect(
      find.text('Te falta pagar S/ 62,230.44, moras incluidas, para obtener el certificado de no adeudo.'),
      findsOneWidget,
    );
    expect(backend.requests.where((request) => request.url.path.endsWith('/no-debt-certificate')), isEmpty);
  });

  testWidgets('a balance the server still sees, such as a late fee, is named from its answer', (tester) async {
    backend.on('GET', 'account-statements/3/no-debt-certificate', {
      'code': 'BUSINESS_RULE_VIOLATION',
      'message': 'Violación de regla de negocio',
      'details': 'the account statement still owes exactly 21.00 PEN, late fees included',
    }, 422);
    await open(tester, statement(settled: true));

    await askForCertificate(tester);

    expect(
      find.text('Te falta pagar S/ 21.00, moras incluidas, para obtener el certificado de no adeudo.'),
      findsOneWidget,
    );
    expect(find.text('Violación de regla de negocio'), findsNothing);
  });

  testWidgets('a lot paid in full is marked settled and asks the server for its certificate (US-26, Scenario 1)', (
    tester,
  ) async {
    backend.onRequest(
      'GET',
      'account-statements/3/no-debt-certificate',
      (_) => failure(404, 'ACCOUNT_STATEMENT_NOT_FOUND', 'Recurso no encontrado'),
    );
    await open(tester, statement(settled: true));
    expect(find.text('Liquidado'), findsOneWidget);

    await askForCertificate(tester);

    expect(backend.requests.where((request) => request.url.path.endsWith('/account-statements/3/no-debt-certificate')),
        hasLength(1));
  });
}
