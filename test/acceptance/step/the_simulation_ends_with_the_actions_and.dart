import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/quotation_actions.dart';

/// Usage: the simulation ends with the actions {'Separar lote'} and {'Descargar cronograma en PDF'}
Future<void> theSimulationEndsWithTheActionsAnd(WidgetTester tester, String main, String secondary) async {
  final actions = find.byType(QuotationActions);
  expect(actions, findsOneWidget);
  // The main action is filled and the secondary one outlined.
  expect(find.descendant(of: actions, matching: find.widgetWithText(FilledButton, main)), findsOneWidget);
  expect(find.descendant(of: actions, matching: find.widgetWithText(OutlinedButton, secondary)), findsOneWidget);
  expect(
    tester.getTopLeft(actions).dy,
    greaterThan(tester.getTopLeft(find.text('Resultado de la simulación')).dy),
    reason: 'they close the result of the simulation',
  );
}
