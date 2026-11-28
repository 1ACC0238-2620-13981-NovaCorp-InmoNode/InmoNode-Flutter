import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/vouchers/presentation/voucher_upload_page.dart';

import '../support/app_driver.dart';
import '../support/world.dart';

/// Usage: the buyer attaches the voucher {'transferencia.pdf'} of {1200} KB
Future<void> theBuyerAttachesTheVoucherOfKb(WidgetTester tester, String name, num kilobytes) async {
  if (find.byType(VoucherUploadPage).evaluate().isEmpty) {
    await tapButton(tester, find.widgetWithText(FilledButton, 'Adjuntar comprobante'));
  }
  // On Android and iOS a picked file takes its name from its path.
  World.current.filePicker.next = XFile.fromData(Uint8List(kilobytes.toInt() * 1024), name: name, path: name);
  await tapButton(tester, find.byIcon(Icons.attach_file));
}
