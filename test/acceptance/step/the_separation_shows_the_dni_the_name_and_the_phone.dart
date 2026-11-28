import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the separation shows the DNI {'45678912'}, the name {'Ana Quispe'} and the phone {'987654321'}
Future<void> theSeparationShowsTheDniTheNameAndThePhone(
  WidgetTester tester,
  String document,
  String name,
  String phone,
) async {
  expect(find.textContaining('Son los datos de tu separación anterior'), findsOneWidget);
  expect(tester.widget<TextField>(field('Número de DNI')).controller!.text, document);
  expect(tester.widget<TextField>(field('Nombre completo')).controller!.text, name);
  expect(tester.widget<TextField>(field('Teléfono')).controller!.text, phone);
  expect(find.widgetWithText(OutlinedButton, 'Ver foto registrada'), findsOneWidget);
}
