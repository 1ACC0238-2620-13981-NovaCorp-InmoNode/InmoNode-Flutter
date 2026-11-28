import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/contract_reading_page.dart';

import '../support/app_driver.dart';

/// Usage: the buyer opens the contract without reading it to the end
Future<void> theBuyerOpensTheContractWithoutReadingItToTheEnd(WidgetTester tester) async {
  await tapButton(tester, find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'));
  expect(find.byType(ContractReadingPage), findsOneWidget);
  expect(find.text('Fin del contrato'), findsNothing);
}
