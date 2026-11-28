import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

/// Usage: the separation asks for the voucher of the down payment {'S/ 4,500.00'}
Future<void> theSeparationAsksForTheVoucherOfTheDownPayment(WidgetTester tester, String amount) async {
  expect(find.byType(ReservationPage), findsOneWidget);
  expect(find.text('Lote separado: adjunta tu comprobante'), findsOneWidget);
  expect(find.text('Inicial: $amount'), findsOneWidget);
  expect(find.textContaining('Adjunta el comprobante antes del '), findsOneWidget);
  expect(find.widgetWithText(FilledButton, 'Adjuntar comprobante'), findsOneWidget);
}
