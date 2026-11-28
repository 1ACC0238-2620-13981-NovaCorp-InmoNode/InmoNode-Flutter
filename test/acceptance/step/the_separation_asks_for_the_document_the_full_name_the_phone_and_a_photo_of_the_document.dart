import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the separation asks for the document, the full name, the phone and a photo of the document
Future<void> theSeparationAsksForTheDocumentTheFullNameThePhoneAndAPhotoOfTheDocument(WidgetTester tester) async {
  expect(find.textContaining('Es tu primera separación'), findsOneWidget);
  for (final label in ['Número de DNI', 'Nombre completo', 'Teléfono']) {
    expect(field(label), findsOneWidget);
    expect(tester.widget<TextField>(field(label)).controller!.text, isEmpty, reason: label);
  }
  expect(find.widgetWithText(OutlinedButton, 'Adjuntar foto del documento'), findsOneWidget);
}
