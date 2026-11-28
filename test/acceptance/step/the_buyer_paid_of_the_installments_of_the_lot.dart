import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the buyer paid {1} of the installments of the lot {'N-01'}
Future<void> theBuyerPaidOfTheInstallmentsOfTheLot(WidgetTester tester, num count, String code) async {
  World.current.buyer.separationOf(code).statement!.pay(count.toInt());
}
