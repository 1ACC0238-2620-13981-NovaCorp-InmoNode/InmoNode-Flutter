import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';

/// Usage: the statement shows {'S/ 24,750.00'} paid and {'S/ 20,250.00'} owed
Future<void> theStatementShowsPaidAndOwed(WidgetTester tester, String paid, String owed) async {
  void expectFigure(String label, String value) {
    final caption = find.descendant(of: find.byType(AccountStatementPage), matching: find.text(label));
    final figure = find.ancestor(of: caption, matching: find.byType(Column)).first;
    expect(find.descendant(of: figure, matching: find.text(value)), findsOneWidget, reason: label);
  }

  expectFigure('Pagado', paid);
  expectFigure('Saldo pendiente', owed);
}
