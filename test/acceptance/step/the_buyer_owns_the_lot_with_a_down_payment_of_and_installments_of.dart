import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: the buyer owns the lot {'N-01'} with a down payment of {4500} and {2} installments of {20250}
Future<void> theBuyerOwnsTheLotWithADownPaymentOfAndInstallmentsOf(
  WidgetTester tester,
  String code,
  num downPayment,
  num count,
  num amount,
) async {
  final world = World.current;
  world.buyer.own(
    world.catalog.lotCoded(code)!,
    downPayment: downPayment.toDouble(),
    installments: List.filled(count.toInt(), amount.toDouble()),
  );
}
