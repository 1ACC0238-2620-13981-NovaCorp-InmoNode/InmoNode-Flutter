import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the back office verified the payment of the lot {'N-01'}
Future<void> theBackOfficeVerifiedThePaymentOfTheLot(WidgetTester tester, String code) async {
  final buyer = World.current.buyer;
  buyer.verifyPayment(buyer.separationOf(code));
}
