import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../support/app_driver.dart';
import '../support/world.dart';

/// Usage: the buyer sends the voucher
Future<void> theBuyerSendsTheVoucher(WidgetTester tester) async {
  // The file goes to the file repository through a client the app opens for it, never the session's one.
  await http.runWithClient(
    () => tapButton(tester, find.widgetWithText(OutlinedButton, 'Enviar a verificación')),
    () => World.current.buyer.fileRepository,
  );
}
