import 'package:flutter_test/flutter_test.dart';

/// Usage: the buyer is told {'Otro comprador separó el lote N-01 hace un momento. Elige otro lote del proyecto.'}
Future<void> theBuyerIsTold(WidgetTester tester, String message) async {
  expect(find.text(message), findsOneWidget);
}
