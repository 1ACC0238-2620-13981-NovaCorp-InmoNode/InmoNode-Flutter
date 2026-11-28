import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';
import 'the_buyer_asks_to_separate_the_lot.dart';
import 'the_buyer_attaches_the_photo_of_the_document.dart';
import 'the_buyer_confirms_the_separation.dart';
import 'the_buyer_enters_the_dni_the_name_and_the_phone.dart';

/// Usage: the buyer separates the lot
///
/// A buyer separating for the first time fills in their data and attaches the photo of their document, as the
/// page asks them to (US-19, Scenario 3); after that the page comes filled in and they only confirm.
Future<void> theBuyerSeparatesTheLot(WidgetTester tester) async {
  await theBuyerAsksToSeparateTheLot(tester);
  if (World.current.buyer.profile == null) {
    await theBuyerEntersTheDniTheNameAndThePhone(tester, '45678912', 'Ana Quispe', '987654321');
    await theBuyerAttachesThePhotoOfTheDocument(tester, 'dni.png');
  }
  await theBuyerConfirmsTheSeparation(tester);
}
