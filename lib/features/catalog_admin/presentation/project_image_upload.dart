import 'package:file_selector/file_selector.dart';
import 'package:uuid/uuid.dart';
import 'package:inmonode/core/network/storage_upload.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

/// A JPG or PNG photo. iOS filters its file picker by type identifier, and file_selector refuses a group
/// without them there; Android and the web filter by extension.
const projectImageTypes = XTypeGroup(
  label: 'Fotografía',
  extensions: ['jpg', 'jpeg', 'png'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
);

Future<XFile?> pickProjectImage() =>
    openFile(acceptedTypeGroups: [projectImageTypes]);

/// Adds a JPG or PNG photo to the gallery of the project (US-57, Scenario 1). Answers false when no file was
/// chosen. The bytes decide the format, whatever the file is called.
Future<bool> uploadProjectImage(
  BuyerApi api,
  int projectId, {
  Future<XFile?> Function()? pickFile,
}) async {
  final file = await (pickFile ?? pickProjectImage)();
  if (file == null) return false;
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.length > 5242880) {
    throw const FormatException(
      'La fotografía debe pesar entre 1 byte y 5 MB.',
    );
  }
  final png =
      bytes.length >= 8 &&
      bytes[0] == 137 &&
      bytes[1] == 80 &&
      bytes[2] == 78 &&
      bytes[3] == 71;
  final jpeg =
      bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255;
  if (!png && !jpeg) {
    throw const FormatException('Selecciona una imagen JPG o PNG válida.');
  }
  final metadata = {
    'imageId': const Uuid().v4(),
    'contentType': png ? 'image/png' : 'image/jpeg',
    'sizeBytes': bytes.length,
  };
  final signed = await api.post(
    'projects/$projectId/images/upload-url',
    metadata,
  ) as Map<String, dynamic>;
  await putToStorage(signed, bytes);
  await api.post('projects/$projectId/images', metadata);
  return true;
}
