import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/separation_request_page.dart';

import '../support/app_driver.dart';

/// Usage: the buyer asks to separate the lot
Future<void> theBuyerAsksToSeparateTheLot(WidgetTester tester) async {
  await tapButton(tester, find.widgetWithText(FilledButton, 'Separar lote'));
  expect(find.byType(SeparationRequestPage), findsOneWidget);
}
