import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';
import 'package:inmonode/features/separations/presentation/payment_progress_ring.dart';

import 'fake_buyer_backend.dart';

Map<String, dynamic> lot(
  String transactionId,
  String code, {
  required num paid,
  required num balance,
  required num progress,
  bool settled = false,
}) => {
  'id': code.hashCode,
  'transactionId': transactionId,
  'projectId': 1,
  'projectName': 'Villa del Sol',
  'lotId': code.hashCode,
  'lotCode': code,
  'currency': 'PEN',
  'paidAmount': paid,
  'balance': balance,
  'progressPercentage': progress,
  'fullyPaid': settled,
  'overdueInstallments': 0,
  'nextInstallment': settled ? null : {'number': 2, 'dueDate': '2026-12-27', 'amountDue': 2100.5, 'status': 'PENDING'},
  'dueSoon': false,
};

final portfolio = {
  'totals': [
    {'currency': 'PEN', 'lots': 2, 'invested': 31000, 'debt': 90000, 'progressPercentage': 25.6},
  ],
  'statements': [
    lot('tx-1', 'A-02', paid: 12000, balance: 62000, progress: 16.2),
    lot('tx-2', 'B-07', paid: 19000, balance: 28000, progress: 40.4),
  ],
};

void main() {
  late FakeBuyerBackend backend;

  setUp(() => backend = FakeBuyerBackend()..on('GET', 'account-statements', portfolio));

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: BuyerAssetsPage(api: backend.api)));
    await tester.pumpAndSettle();
  }

  double ringFraction(WidgetTester tester) => tester.widget<PaymentProgressRing>(find.byType(PaymentProgressRing)).fraction;

  testWidgets('the home adds up the investment and the debt of every lot (US-27, Scenario 1)', (tester) async {
    await open(tester);

    expect(find.text('Tus 2 lotes'), findsOneWidget);
    expect(find.text('S/ 31,000.00'), findsOneWidget);
    expect(find.text('S/ 90,000.00'), findsOneWidget);
    expect(ringFraction(tester), closeTo(0.256, 0.0001));
    expect(find.text('Villa del Sol · Lote A-02'), findsOneWidget);
    expect(find.text('Villa del Sol · Lote B-07'), findsOneWidget);
  });

  testWidgets('choosing a lot of the list shows only its figures, until the buyer asks for all (US-27, Scenario 2)', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('Villa del Sol · Lote B-07'));
    await tester.pumpAndSettle();

    expect(find.text('Solo el lote B-07 de Villa del Sol'), findsOneWidget);
    expect(find.text('S/ 19,000.00'), findsOneWidget);
    expect(find.text('S/ 28,000.00'), findsOneWidget);
    expect(ringFraction(tester), closeTo(0.404, 0.0001));
    expect(find.text('Tus 2 lotes'), findsNothing);
    expect(find.text('Villa del Sol · Lote A-02'), findsNothing);

    await tester.tap(find.text('Ver todos mis lotes'));
    await tester.pumpAndSettle();

    expect(find.text('Tus 2 lotes'), findsOneWidget);
    expect(find.text('Villa del Sol · Lote A-02'), findsOneWidget);
    expect(find.text('Villa del Sol · Lote B-07'), findsOneWidget);
  });

  testWidgets('a single lot is the whole portfolio, so there is nothing to choose', (tester) async {
    backend.on('GET', 'account-statements', {
      'totals': [
        {'currency': 'PEN', 'lots': 1, 'invested': 12000, 'debt': 62000, 'progressPercentage': 16.2},
      ],
      'statements': [lot('tx-1', 'A-02', paid: 12000, balance: 62000, progress: 16.2)],
    });
    await open(tester);

    await tester.tap(find.text('Villa del Sol · Lote A-02'));
    await tester.pumpAndSettle();

    expect(find.text('Tu lote'), findsOneWidget);
    expect(find.textContaining('Solo el lote'), findsNothing);
    expect(find.text('Toca un lote para ver solo sus cifras.'), findsNothing);
  });
}
