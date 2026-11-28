// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['acceptance', 'US-21'])
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_published_project_asks_for_a_minimum_down_payment_of_charges_an_annual_rate_of_and_finances_up_to_months.dart';
import './step/its_lot_is_available_at.dart';
import './step/a_buyer_is_signed_in.dart';
import './step/the_buyer_separated_the_lot_of_with_a_down_payment_of.dart';
import './step/the_back_office_issued_the_contract_of_the_lot.dart';
import './step/the_buyer_reloads_the_separation.dart';
import './step/the_contract_reads.dart';
import './step/the_contract_can_be_read_and_downloaded.dart';
import './step/the_back_office_verified_the_payment_of_the_lot.dart';
import './step/the_contract_cannot_be_downloaded_yet.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Approved contract documents''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await thePublishedProjectAsksForAMinimumDownPaymentOfChargesAnAnnualRateOfAndFinancesUpToMonths(
          tester, 'Los Pinos', 10, 12.5, 60);
      await itsLotIsAvailableAt(tester, 'N-01', 45000);
      await aBuyerIsSignedIn(tester);
      await theBuyerSeparatedTheLotOfWithADownPaymentOf(
          tester, 'N-01', 'Los Pinos', '4500');
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Approved documents available''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Approved documents available''');
        await bddSetUp(tester);
        await theBackOfficeIssuedTheContractOfTheLot(tester, 'N-01');
        await theBuyerReloadsTheSeparation(tester);
        await theContractReads(tester, 'Contrato emitido');
        await theContractCanBeReadAndDownloaded(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Approved documents available''',
          success,
        );
      }
    });
    testWidgets('''Contract not issued yet''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Contract not issued yet''');
        await bddSetUp(tester);
        await theBackOfficeVerifiedThePaymentOfTheLot(tester, 'N-01');
        await theBuyerReloadsTheSeparation(tester);
        await theContractReads(tester, 'Contrato en elaboración');
        await theContractCannotBeDownloadedYet(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Contract not issued yet''',
          success,
        );
      }
    });
  });
}
