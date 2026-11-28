// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['acceptance', 'US-22'])
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_published_project_asks_for_a_minimum_down_payment_of_charges_an_annual_rate_of_and_finances_up_to_months.dart';
import './step/its_lot_is_available_at.dart';
import './step/a_buyer_is_signed_in.dart';
import './step/the_buyer_separated_the_lot_of_with_a_down_payment_of.dart';
import './step/the_back_office_issued_the_contract_of_the_lot.dart';
import './step/the_buyer_reloads_the_separation.dart';
import './step/the_buyer_reads_the_contract_to_the_end.dart';
import './step/the_buyer_agrees_to_the_contract.dart';
import './step/the_agreement_to_the_contract_of_the_lot_is_registered.dart';
import './step/the_separation_reads.dart';
import './step/the_buyer_opens_the_contract_without_reading_it_to_the_end.dart';
import './step/the_agreement_cannot_be_checked_yet.dart';
import './step/the_buyer_is_told.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Preliminary agreement to the contract''', () {
    Future<void> bddSetUp(WidgetTester tester) async {
      await thePublishedProjectAsksForAMinimumDownPaymentOfChargesAnAnnualRateOfAndFinancesUpToMonths(
          tester, 'Los Pinos', 10, 12.5, 60);
      await itsLotIsAvailableAt(tester, 'N-01', 45000);
      await aBuyerIsSignedIn(tester);
      await theBuyerSeparatedTheLotOfWithADownPaymentOf(
          tester, 'N-01', 'Los Pinos', '4500');
      await theBackOfficeIssuedTheContractOfTheLot(tester, 'N-01');
      await theBuyerReloadsTheSeparation(tester);
    }

    Future<void> beforeEach(String title, [List<String>? tags]) async {
      await Hooks.beforeEach(title, tags);
    }

    Future<void> afterEach(String title, bool success,
        [List<String>? tags]) async {
      await Hooks.afterEach(title, success, tags);
    }

    testWidgets('''Agreement timestamp''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Agreement timestamp''');
        await bddSetUp(tester);
        await theBuyerReadsTheContractToTheEnd(tester);
        await theBuyerAgreesToTheContract(tester);
        await theAgreementToTheContractOfTheLotIsRegistered(tester, 'N-01');
        await theSeparationReads(tester, 'Conformidad registrada el');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Agreement timestamp''',
          success,
        );
      }
    });
    testWidgets('''Reading before agreeing''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Reading before agreeing''');
        await bddSetUp(tester);
        await theBuyerOpensTheContractWithoutReadingItToTheEnd(tester);
        await theAgreementCannotBeCheckedYet(tester);
        await theBuyerIsTold(tester,
            'Recorre el contrato hasta la última página para habilitar la conformidad.');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Reading before agreeing''',
          success,
        );
      }
    });
  });
}
