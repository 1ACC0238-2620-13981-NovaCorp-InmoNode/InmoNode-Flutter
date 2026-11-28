import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';

import '../support/world.dart';

/// Usage: the lot {'N-01'} is still available
Future<void> theLotIsStillAvailable(WidgetTester tester, String code) async {
  final world = World.current;
  expect(world.catalog.lotCoded(code)!.status, LotStatus.available);
  expect(world.buyer.separations.where((separation) => separation.lot.code == code), isEmpty);
}
