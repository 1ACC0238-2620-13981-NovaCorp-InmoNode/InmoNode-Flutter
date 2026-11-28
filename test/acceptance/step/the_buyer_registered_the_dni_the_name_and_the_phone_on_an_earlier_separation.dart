import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the buyer registered the DNI {'45678912'}, the name {'Ana Quispe'} and the phone {'987654321'} on an earlier separation
Future<void> theBuyerRegisteredTheDniTheNameAndThePhoneOnAnEarlierSeparation(
  WidgetTester tester,
  String document,
  String name,
  String phone,
) async {
  World.current.buyer.registerProfile(document: document, name: name, phone: phone);
}
