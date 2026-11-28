import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';
import '../support/world.dart';

/// A PNG of one white pixel: the app checks that the bytes are a photo and shows its preview.
final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Usage: the buyer attaches the photo {'dni.png'} of the document
Future<void> theBuyerAttachesThePhotoOfTheDocument(WidgetTester tester, String name) async {
  // On Android and iOS a picked file takes its name from its path.
  World.current.filePicker.next = XFile.fromData(_photo, name: name, path: name);
  await tapButton(tester, find.widgetWithText(OutlinedButton, 'Adjuntar foto del documento'));
  expect(find.byType(Image), findsOneWidget, reason: 'the page shows the photo it will send');
}
