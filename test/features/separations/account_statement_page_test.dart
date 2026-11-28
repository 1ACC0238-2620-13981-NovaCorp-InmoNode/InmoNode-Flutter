import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';
import 'package:inmonode/features/separations/presentation/payment_progress_ring.dart';

import 'fake_buyer_backend.dart';

Map<String, dynamic> installment(int number, String status, {num penalty = 0, String? paidAt}) => {
  'number': number,
  'dueDate': '2026-${(10 + number).toString().padLeft(2, '0')}-27',
  'amount': 2100.5,
  'penalty': penalty,
  'amountDue': 2100.5 + penalty,
  'status': status,
  'paidAt': paidAt,
};

Map<String, dynamic> statement({required bool settled}) => {
  'id': 3,
  'transactionId': 'tx-1',
  'currency': 'PEN',
  'totalAmount': settled ? 74830.44 : 74851.44,
  'paidAmount': settled ? 74830.44 : 12100.5,
  'balance': settled ? 0 : 62750.94,
  'progressPercentage': settled ? 100 : 16.2,
  'fullyPaid': settled,
  'installments': settled
      ? [installment(1, 'PAID', paidAt: '2026-11-20T15:00:00Z'), installment(2, 'PAID', paidAt: '2026-12-20T15:00:00Z')]
      : [installment(1, 'OVERDUE', penalty: 21), installment(2, 'PENDING')],
};

void main() {
  late FakeBuyerBackend backend;

  setUp(() => backend = FakeBuyerBackend());

  Future<void> open(WidgetTester tester, Map<String, dynamic> body) async {
    backend.on('GET', 'reservations/tx-1/account-statement', body);
    await tester.pumpWidget(MaterialApp(home: AccountStatementPage(api: backend.api, transactionId: 'tx-1')));
    await tester.pumpAndSettle();
  }

  testWidgets('the statement shows what was paid, what is owed and a chart of the progress (US-23, Scenario 1)', (
    tester,
  ) async {
    await open(tester, statement(settled: false));

    final ring = tester.widget<PaymentProgressRing>(find.byType(PaymentProgressRing));
    expect(ring.fraction, closeTo(0.162, 0.0001));
    expect(find.text('16.2 %'), findsOneWidget);
    expect(find.text('S/ 12,100.50'), findsOneWidget);
    expect(find.text('S/ 62,750.94'), findsOneWidget);
    expect(find.text('S/ 74,851.44'), findsOneWidget);
    expect(find.byType(SettledLabel), findsNothing);
  });

  testWidgets('an overdue installment is marked "Vencida" with its late fee, and pays with it (US-24, Scenario 2)', (
    tester,
  ) async {
    await open(tester, statement(settled: false));

    expect(find.text('Vence el 27/11/2026 · Vencida · Mora S/ 21.00'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Pagar S/ 2,121.50'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Pagar S/ 2,100.50'), findsOneWidget);
  });

  testWidgets('a statement paid in full reads "Liquidado", owes 0.00 and fills the chart (US-23, Scenario 2)', (
    tester,
  ) async {
    await open(tester, statement(settled: true));

    expect(find.byType(SettledLabel), findsOneWidget);
    expect(find.text('Liquidado'), findsOneWidget);
    expect(find.text('S/ 0.00'), findsOneWidget);
    expect(tester.widget<PaymentProgressRing>(find.byType(PaymentProgressRing)).fraction, 1);
    expect(find.text('100 %'), findsOneWidget);
    expect(find.textContaining('Pagar'), findsNothing);
  });

  test('the chart never fills past the circle nor below empty', () {
    expect(const PaymentProgressRing(percentage: 130).fraction, 1);
    expect(const PaymentProgressRing(percentage: -5).fraction, 0);
  });
}
