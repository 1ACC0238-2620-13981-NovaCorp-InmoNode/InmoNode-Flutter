import 'package:flutter_test/flutter_test.dart';

/// Usage: the voucher of {'S/ 4,500.00'} is listed as {'En verificación'}
Future<void> theVoucherOfIsListedAs(WidgetTester tester, String amount, String state) async {
  expect(find.text('$amount · $state'), findsOneWidget);
}
