// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['acceptance', 'US-19'])
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_published_project_asks_for_a_minimum_down_payment_of_charges_an_annual_rate_of_and_finances_up_to_months.dart';
import './step/its_lot_is_available_at.dart';
import './step/a_buyer_is_signed_in.dart';
import './step/the_buyer_chooses_the_lot_of_to_simulate.dart';
import './step/the_buyer_enters_a_down_payment_of_and_a_term_of_months.dart';
import './step/the_buyer_runs_the_simulation.dart';
import './step/the_simulation_ends_with_the_actions_and.dart';
import './step/the_buyer_separates_the_lot.dart';
import './step/the_lot_is_blocked_for_the_buyer_for_hour.dart';
import './step/the_separation_asks_for_the_voucher_of_the_down_payment.dart';
import './step/another_buyer_separates_the_lot_first.dart';
import './step/the_buyer_is_told.dart';
import './step/the_buyer_goes_back_to_the_project_where_the_lot_reads.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Formal lot separation from the web''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await thePublishedProjectAsksForAMinimumDownPaymentOfChargesAnAnnualRateOfAndFinancesUpToMonths(
          tester, 'Los Pinos', 10, 12.5, 60);
      await itsLotIsAvailableAt(tester, 'N-01', 45000);
      await aBuyerIsSignedIn(tester);
      await theBuyerChoosesTheLotOfToSimulate(tester, 'N-01', 'Los Pinos');
      await theBuyerEntersADownPaymentOfAndATermOfMonths(tester, '4500', 60);
      await theBuyerRunsTheSimulation(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Actions at the end of the simulation''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Actions at the end of the simulation''');
        await bddSetUp(tester);
        await theSimulationEndsWithTheActionsAnd(
            tester, 'Separar lote', 'Descargar cronograma en PDF');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Actions at the end of the simulation''',
          success,
        );
      }
    });
    testWidgets('''Successful lot block''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Successful lot block''');
        await bddSetUp(tester);
        await theBuyerSeparatesTheLot(tester);
        await theLotIsBlockedForTheBuyerForHour(tester, 'N-01', 1);
        await theSeparationAsksForTheVoucherOfTheDownPayment(
            tester, 'S/ 4,500.00');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Successful lot block''',
          success,
        );
      }
    });
    testWidgets('''Lot taken by concurrency''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Lot taken by concurrency''');
        await bddSetUp(tester);
        await anotherBuyerSeparatesTheLotFirst(tester, 'N-01');
        await theBuyerSeparatesTheLot(tester);
        await theBuyerIsTold(tester,
            'Otro comprador separó el lote N-01 hace un momento. Elige otro lote del proyecto.');
        await theBuyerGoesBackToTheProjectWhereTheLotReads(
            tester, 'Los Pinos', 'N-01', 'En separación');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Lot taken by concurrency''',
          success,
        );
      }
    });
  });
}
