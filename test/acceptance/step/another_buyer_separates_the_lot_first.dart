import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';

import '../support/world.dart';

/// Usage: another buyer separates the lot {'N-01'} first
Future<void> anotherBuyerSeparatesTheLotFirst(WidgetTester tester, String code) async {
  World.current.catalog.lotCoded(code)!.status = LotStatus.blocked;
}
