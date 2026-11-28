import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the buyer agrees to the contract
Future<void> theBuyerAgreesToTheContract(WidgetTester tester) async {
  await tapButton(tester, find.byType(CheckboxListTile));
  await tapButton(tester, find.widgetWithText(FilledButton, 'Registrar conformidad'));
}
