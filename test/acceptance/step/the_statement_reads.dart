import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';

/// Usage: the statement reads {'Liquidado'}
Future<void> theStatementReads(WidgetTester tester, String text) async {
  expect(find.descendant(of: find.byType(AccountStatementPage), matching: find.text(text)), findsOneWidget);
}
