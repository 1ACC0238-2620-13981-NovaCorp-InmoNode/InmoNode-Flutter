import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import '../support/app_driver.dart';

/// Usage: the buyer reloads the separation
Future<void> theBuyerReloadsTheSeparation(WidgetTester tester) async {
  await tapButton(tester, find.descendant(of: find.byType(ReservationPage), matching: find.byTooltip('Actualizar')));
}
