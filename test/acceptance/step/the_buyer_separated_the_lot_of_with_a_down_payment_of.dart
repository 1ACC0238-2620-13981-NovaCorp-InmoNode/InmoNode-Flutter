import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import 'the_buyer_chooses_the_lot_of_to_simulate.dart';
import 'the_buyer_enters_a_down_payment_of_and_a_term_of_months.dart';
import 'the_buyer_runs_the_simulation.dart';
import 'the_buyer_separates_the_lot.dart';

/// Usage: the buyer separated the lot {'N-01'} of {'Los Pinos'} with a down payment of {'4500'}
Future<void> theBuyerSeparatedTheLotOfWithADownPaymentOf(
  WidgetTester tester,
  String code,
  String project,
  String downPayment,
) async {
  await theBuyerChoosesTheLotOfToSimulate(tester, code, project);
  await theBuyerEntersADownPaymentOfAndATermOfMonths(tester, downPayment, 60);
  await theBuyerRunsTheSimulation(tester);
  await theBuyerSeparatesTheLot(tester);
  expect(find.byType(ReservationPage), findsOneWidget);
}
