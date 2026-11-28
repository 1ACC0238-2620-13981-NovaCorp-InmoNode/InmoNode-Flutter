import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/contract_reading_page.dart';

import '../support/app_driver.dart';

/// Usage: the buyer reads the contract to the end
Future<void> theBuyerReadsTheContractToTheEnd(WidgetTester tester) async {
  await tapButton(tester, find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'));
  final reading = find.byType(ContractReadingPage);
  expect(reading, findsOneWidget);
  await tester.scrollUntilVisible(
    find.text('Fin del contrato'),
    600,
    scrollable: find.descendant(of: reading, matching: find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}
