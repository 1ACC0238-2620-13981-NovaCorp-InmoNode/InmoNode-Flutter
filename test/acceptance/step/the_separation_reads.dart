import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

/// Usage: the separation reads {'Comprobante en verificación'}
Future<void> theSeparationReads(WidgetTester tester, String text) async {
  expect(find.descendant(of: find.byType(ReservationPage), matching: find.textContaining(text)), findsOneWidget);
}
