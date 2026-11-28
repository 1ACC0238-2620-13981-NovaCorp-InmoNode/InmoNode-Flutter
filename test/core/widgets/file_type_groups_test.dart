import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog_admin/presentation/project_image_upload.dart';
import 'package:inmonode/features/vouchers/presentation/voucher_upload_page.dart';

/// The type identifier iOS gives each extension the app accepts.
const _identifiers = {'jpg': 'public.jpeg', 'jpeg': 'public.jpeg', 'png': 'public.png', 'pdf': 'com.adobe.pdf'};

void main() {
  // file_selector on iOS throws an ArgumentError for a group that allows only some files but names no type
  // identifier, so the picker would never open there. Android and the web read the extensions instead.
  for (final (name, group) in [('voucher', voucherFileTypes), ('project photo', projectImageTypes)]) {
    test('the $name picker filters the same files on Android, iOS and the web', () {
      expect(group.allowsAny, isFalse);
      expect(group.uniformTypeIdentifiers, isNotEmpty);
      expect(
        group.uniformTypeIdentifiers!.toSet(),
        {for (final extension in group.extensions!) _identifiers[extension]},
      );
    });
  }
}
