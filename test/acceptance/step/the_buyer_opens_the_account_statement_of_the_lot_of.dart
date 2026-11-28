import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';

import '../support/app_driver.dart';

/// Usage: the buyer opens the account statement of the lot {'N-01'} of {'Los Pinos'}
Future<void> theBuyerOpensTheAccountStatementOfTheLotOf(WidgetTester tester, String code, String project) async {
  await openSection(tester, 'Mis lotes');
  final card = find.ancestor(of: find.text('$project · Lote $code'), matching: find.byType(Card)).first;
  await tapButton(tester, find.descendant(of: card, matching: find.widgetWithText(TextButton, 'Ver cuotas')));
  expect(find.byType(AccountStatementPage), findsOneWidget);
}
