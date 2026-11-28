import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/presentation/project_detail_page.dart';
import 'package:inmonode/features/quotations/presentation/simulation_panel.dart';

import '../support/app_driver.dart';

/// Usage: the buyer goes back to the project {'Los Pinos'}, where the lot {'N-01'} reads {'En separación'}
Future<void> theBuyerGoesBackToTheProjectWhereTheLotReads(
  WidgetTester tester,
  String project,
  String code,
  String state,
) async {
  await tapButton(tester, find.widgetWithText(FilledButton, 'Elegir otro lote'));
  expect(find.byType(SimulationPanel), findsNothing);
  expect(find.widgetWithText(AppBar, project), findsOneWidget);
  final tile = find.ancestor(of: find.text('Lote $code'), matching: find.byType(LotTile));
  expect(find.descendant(of: tile, matching: find.text(state)), findsOneWidget);
}
