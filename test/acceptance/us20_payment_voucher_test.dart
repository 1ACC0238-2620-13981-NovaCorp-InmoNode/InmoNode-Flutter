// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@Tags(['acceptance', 'US-20'])
import 'package:flutter_test/flutter_test.dart';

import './hook/hooks.dart';
import './step/the_published_project_asks_for_a_minimum_down_payment_of_charges_an_annual_rate_of_and_finances_up_to_months.dart';
import './step/its_lot_is_available_at.dart';
import './step/a_buyer_is_signed_in.dart';
import './step/the_buyer_separated_the_lot_of_with_a_down_payment_of.dart';
import './step/the_buyer_attaches_the_voucher_of_kb.dart';
import './step/the_buyer_enters_an_amount_of_the_operation_code_and_the_date_of_today.dart';
import './step/the_buyer_sends_the_voucher.dart';
import './step/the_separation_reads.dart';
import './step/the_voucher_of_is_listed_as.dart';
import './step/the_lot_waits_for_the_financial_verification.dart';
import './step/the_buyer_is_told.dart';
import './step/no_voucher_is_uploaded.dart';
import './step/the_field_is_marked_with.dart';

void main() {
  setUpAll(() async {
    await Hooks.beforeAll();
  });
  tearDownAll(() async {
    await Hooks.afterAll();
  });

  group('''Payment voucher upload''', () {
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

    testWidgets('''Evidence received''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Evidence received''');
        await bddSetUp(tester);
        await theBuyerAttachesTheVoucherOfKb(tester, 'transferencia.pdf', 1200);
        await theBuyerEntersAnAmountOfTheOperationCodeAndTheDateOfToday(
            tester, '4,500.00', 'OP-778899');
        await theBuyerSendsTheVoucher(tester);
        await theSeparationReads(tester, 'Comprobante en verificación');
        await theVoucherOfIsListedAs(tester, 'S/ 4,500.00', 'En verificación');
        await theLotWaitsForTheFinancialVerification(tester, 'N-01');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Evidence received''',
          success,
        );
      }
    });
    testWidgets('''Invalid file''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Invalid file''');
        await bddSetUp(tester);
        await theBuyerAttachesTheVoucherOfKb(tester, 'transferencia.pdf', 6000);
        await theBuyerIsTold(tester,
            'El archivo supera los 5 MB. Adjunta una foto o un PDF más liviano.');
        await noVoucherIsUploaded(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Invalid file''',
          success,
        );
      }
    });
    testWidgets('''Incomplete transfer data''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Incomplete transfer data''');
        await bddSetUp(tester);
        await theBuyerAttachesTheVoucherOfKb(tester, 'transferencia.pdf', 1200);
        await theBuyerSendsTheVoucher(tester);
        await theFieldIsMarkedWith(tester, 'Monto pagado (PEN)',
            'Ingresa el monto, con hasta dos decimales.');
        await theFieldIsMarkedWith(
            tester, 'Código de operación', 'Ingresa el código de operación.');
        await theFieldIsMarkedWith(
            tester, 'Fecha de operación', 'Selecciona la fecha.');
        await noVoucherIsUploaded(tester);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Incomplete transfer data''',
          success,
        );
      }
    });
  });
}
