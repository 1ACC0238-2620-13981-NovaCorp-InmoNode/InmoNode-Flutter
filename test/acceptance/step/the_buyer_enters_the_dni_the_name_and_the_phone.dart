import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the buyer enters the DNI {'45678912'}, the name {'Ana Quispe'} and the phone {'987654321'}
Future<void> theBuyerEntersTheDniTheNameAndThePhone(
  WidgetTester tester,
  String document,
  String name,
  String phone,
) async {
  await enterField(tester, 'Número de DNI', document);
  await enterField(tester, 'Nombre completo', name);
  await enterField(tester, 'Teléfono', phone);
}
