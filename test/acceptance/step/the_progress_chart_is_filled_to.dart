import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/payment_progress_ring.dart';

/// Usage: the progress chart is filled to {'55 %'}
Future<void> theProgressChartIsFilledTo(WidgetTester tester, String percentage) async {
  final chart = find.byType(PaymentProgressRing);
  expect(chart, findsOneWidget);
  final value = num.parse(percentage.replaceAll('%', '').trim());
  expect(tester.widget<PaymentProgressRing>(chart).fraction, closeTo(value / 100, 0.0005));
  expect(find.descendant(of: chart, matching: find.text(percentage)), findsOneWidget);
}
