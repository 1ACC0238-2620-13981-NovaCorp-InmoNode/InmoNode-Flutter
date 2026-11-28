import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../support/app_driver.dart';
import '../support/world.dart';

/// Usage: the buyer confirms the separation
Future<void> theBuyerConfirmsTheSeparation(WidgetTester tester) async {
  // A new photo goes to the file repository through a client the app opens for it, never the session's one.
  await http.runWithClient(
    () => tapButton(tester, find.widgetWithText(FilledButton, 'Confirmar separación')),
    () => World.current.buyer.fileRepository,
  );
}
