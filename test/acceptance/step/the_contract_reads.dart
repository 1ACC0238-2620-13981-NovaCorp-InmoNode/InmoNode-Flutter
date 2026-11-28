import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

/// Usage: the contract reads {'Contrato emitido'}
Future<void> theContractReads(WidgetTester tester, String availability) async {
  expect(find.descendant(of: find.byType(ReservationPage), matching: find.text(availability)), findsOneWidget);
}
