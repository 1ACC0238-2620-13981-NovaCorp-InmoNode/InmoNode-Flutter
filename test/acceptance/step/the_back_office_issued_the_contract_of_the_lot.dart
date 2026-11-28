import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the back office issued the contract of the lot {'N-01'}
Future<void> theBackOfficeIssuedTheContractOfTheLot(WidgetTester tester, String code) async {
  final buyer = World.current.buyer;
  buyer.issueContract(buyer.separationOf(code));
}
