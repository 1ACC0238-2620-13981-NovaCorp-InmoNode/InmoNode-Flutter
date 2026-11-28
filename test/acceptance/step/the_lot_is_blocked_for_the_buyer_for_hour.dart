import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import '../support/world.dart';

/// Usage: the lot {'N-01'} is blocked for the buyer for {1} hour
Future<void> theLotIsBlockedForTheBuyerForHour(WidgetTester tester, String code, num hours) async {
  final world = World.current;
  final separation = world.buyer.separationOf(code);
  expect(separation.lockExpiresAt.difference(separation.requestedAt), Duration(hours: hours.toInt()));
  expect(world.catalog.lotCoded(code)!.status, LotStatus.blocked);
  expect(find.textContaining('Lote $code bloqueado a tu nombre hasta el '), findsOneWidget);
  expect(find.text('Código de separación: ${separationCode(separation.transactionId)}'), findsOneWidget);
}
