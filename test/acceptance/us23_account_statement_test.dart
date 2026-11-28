// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['acceptance', 'US-23'])
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_published_project_asks_for_a_minimum_down_payment_of_charges_an_annual_rate_of_and_finances_up_to_months.dart';
import './step/its_lot_is_available_at.dart';
import './step/the_buyer_owns_the_lot_with_a_down_payment_of_and_installments_of.dart';
import './step/a_buyer_is_signed_in.dart';
import './step/the_buyer_paid_of_the_installments_of_the_lot.dart';
import './step/the_buyer_opens_the_account_statement_of_the_lot_of.dart';
import './step/the_statement_shows_paid_and_owed.dart';
import './step/the_progress_chart_is_filled_to.dart';
import './step/the_statement_reads.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Account statement''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await thePublishedProjectAsksForAMinimumDownPaymentOfChargesAnAnnualRateOfAndFinancesUpToMonths(
          tester, 'Los Pinos', 10, 12.5, 60);
      await itsLotIsAvailableAt(tester, 'N-01', 45000);
      await theBuyerOwnsTheLotWithADownPaymentOfAndInstallmentsOf(
          tester, 'N-01', 4500, 2, 20250);
      await aBuyerIsSignedIn(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Amortization up to date''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Amortization up to date''');
        await bddSetUp(tester);
        await theBuyerPaidOfTheInstallmentsOfTheLot(tester, 1, 'N-01');
        await theBuyerOpensTheAccountStatementOfTheLotOf(
            tester, 'N-01', 'Los Pinos');
        await theStatementShowsPaidAndOwed(
            tester, 'S/ 24,750.00', 'S/ 20,250.00');
        await theProgressChartIsFilledTo(tester, '55 %');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Amortization up to date''',
          success,
        );
      }
    });
    testWidgets('''Lot paid in full''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Lot paid in full''');
        await bddSetUp(tester);
        await theBuyerPaidOfTheInstallmentsOfTheLot(tester, 2, 'N-01');
        await theBuyerOpensTheAccountStatementOfTheLotOf(
            tester, 'N-01', 'Los Pinos');
        await theStatementReads(tester, 'Liquidado');
        await theStatementShowsPaidAndOwed(tester, 'S/ 45,000.00', 'S/ 0.00');
        await theProgressChartIsFilledTo(tester, '100 %');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Lot paid in full''',
          success,
        );
      }
    });
  });
}
