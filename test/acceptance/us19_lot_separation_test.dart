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
import './step/the_buyer_asks_to_separate_the_lot.dart';
import './step/the_separation_asks_for_the_document_the_full_name_the_phone_and_a_photo_of_the_document.dart';
import './step/the_buyer_confirms_the_separation.dart';
import './step/the_lot_is_still_available.dart';
import './step/the_buyer_enters_the_dni_the_name_and_the_phone.dart';
import './step/the_buyer_attaches_the_photo_of_the_document.dart';
import './step/the_buyer_data_are_registered_as_the_dni_the_name_and_the_phone.dart';
import './step/the_buyer_registered_the_dni_the_name_and_the_phone_on_an_earlier_separation.dart';
import './step/the_separation_shows_the_dni_the_name_and_the_phone.dart';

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
    testWidgets('''Buyer data on the first separation''', (tester) async {
      var success = true;
      try {
        await beforeEach('''Buyer data on the first separation''');
        await bddSetUp(tester);
        await theBuyerAsksToSeparateTheLot(tester);
        await theSeparationAsksForTheDocumentTheFullNameThePhoneAndAPhotoOfTheDocument(
            tester);
        await theBuyerConfirmsTheSeparation(tester);
        await theBuyerIsTold(tester, 'Ingresa los 8 dígitos de tu DNI.');
        await theLotIsStillAvailable(tester, 'N-01');
        await theBuyerEntersTheDniTheNameAndThePhone(
            tester, '45678912', 'Ana Quispe', '987654321');
        await theBuyerConfirmsTheSeparation(tester);
        await theBuyerIsTold(
            tester, 'Adjunta una foto de tu documento de identidad.');
        await theLotIsStillAvailable(tester, 'N-01');
        await theBuyerAttachesThePhotoOfTheDocument(tester, 'dni.png');
        await theBuyerConfirmsTheSeparation(tester);
        await theLotIsBlockedForTheBuyerForHour(tester, 'N-01', 1);
        await theBuyerDataAreRegisteredAsTheDniTheNameAndThePhone(
            tester, '45678912', 'Ana Quispe', '987654321');
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Buyer data on the first separation''',
          success,
        );
      }
    });
    testWidgets('''Buyer data filled in on the next separations''',
        (tester) async {
      var success = true;
      try {
        await beforeEach('''Buyer data filled in on the next separations''');
        await bddSetUp(tester);
        await theBuyerRegisteredTheDniTheNameAndThePhoneOnAnEarlierSeparation(
            tester, '45678912', 'Ana Quispe', '987654321');
        await theBuyerAsksToSeparateTheLot(tester);
        await theSeparationShowsTheDniTheNameAndThePhone(
            tester, '45678912', 'Ana Quispe', '987654321');
        await theBuyerConfirmsTheSeparation(tester);
        await theLotIsBlockedForTheBuyerForHour(tester, 'N-01', 1);
      } catch (_) {
        success = false;
        rethrow;
      } finally {
        await afterEach(
          '''Buyer data filled in on the next separations''',
          success,
        );
      }
    });
  });
}
