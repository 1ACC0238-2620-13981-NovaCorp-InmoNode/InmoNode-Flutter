import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Usage: the buyer separates the lot
Future<void> theBuyerSeparatesTheLot(WidgetTester tester) async {
  await tapButton(tester, find.widgetWithText(FilledButton, 'Separar lote'));
  await tapButton(tester, find.widgetWithText(FilledButton, 'Confirmar separación'));
}
