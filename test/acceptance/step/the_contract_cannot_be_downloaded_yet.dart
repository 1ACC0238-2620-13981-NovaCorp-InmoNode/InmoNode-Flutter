import 'package:flutter_test/flutter_test.dart';

/// Usage: the contract cannot be downloaded yet
Future<void> theContractCannotBeDownloadedYet(WidgetTester tester) async {
  expect(find.text('Leer contrato PDF'), findsNothing);
  expect(find.text('Leer y dar conformidad'), findsNothing);
  expect(find.textContaining('Emitido el '), findsNothing);
}
