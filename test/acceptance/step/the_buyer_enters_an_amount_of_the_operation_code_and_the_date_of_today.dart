import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the buyer enters an amount of {'4,500.00'}, the operation code {'OP-778899'} and the date of today
Future<void> theBuyerEntersAnAmountOfTheOperationCodeAndTheDateOfToday(
  WidgetTester tester,
  String amount,
  String operationCode,
) async {
  await enterField(tester, 'Monto pagado (PEN)', amount);
  await enterField(tester, 'Código de operación', operationCode);
  await tapButton(tester, field('Fecha de operación'));
  // The calendar opens on today, the latest day it allows; its last button confirms the day.
  await tapButton(tester, find.descendant(of: find.byType(DatePickerDialog), matching: find.byType(TextButton)).last);
}
