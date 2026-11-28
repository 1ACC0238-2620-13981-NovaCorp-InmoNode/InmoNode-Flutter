import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';

import '../support/world.dart';

/// Usage: the lot {'N-01'} waits for the financial verification
Future<void> theLotWaitsForTheFinancialVerification(WidgetTester tester, String code) async {
  final world = World.current;
  expect(world.catalog.lotCoded(code)!.status, LotStatus.pendingVerification);
  expect(world.buyer.separationOf(code).status, 'PENDING_VERIFICATION');
  final upload = world.buyer.files.values.single;
  expect(upload.headers.keys.map((name) => name.toLowerCase()), isNot(contains('authorization')));
}
