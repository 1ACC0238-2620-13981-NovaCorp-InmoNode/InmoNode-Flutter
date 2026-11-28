import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: the contract can be read and downloaded
Future<void> theContractCanBeReadAndDownloaded(WidgetTester tester) async {
  expect(find.textContaining('Emitido el '), findsOneWidget);
  expect(find.widgetWithText(OutlinedButton, 'Leer contrato PDF'), findsOneWidget);
  expect(find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'), findsOneWidget);
}
