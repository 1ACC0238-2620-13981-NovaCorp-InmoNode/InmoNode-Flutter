import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';

/// The device's file picker: it answers the file the scenario chose, or nothing when the buyer closes it.
class FakeFilePicker extends FileSelectorPlatform {
  XFile? next;

  /// Every picker the app opened, with the types it accepted.
  final List<List<XTypeGroup>> opened = [];

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async {
    opened.add(acceptedTypeGroups ?? const []);
    return next;
  }
}
