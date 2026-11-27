import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:inmonode/core/network/api_response.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

/// Adds a JPG or PNG photo to the gallery of the project. Answers false when no file was chosen.
Future<bool> uploadProjectImage(BuyerApi api, int projectId) async {
  final file = await openFile(
    acceptedTypeGroups: [
      const XTypeGroup(label: 'Fotografía', extensions: ['jpg', 'jpeg', 'png']),
    ],
  );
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
  final client = http.Client();
  try {
    final response = await guardRequest(
      client.put(
        Uri.parse(signed['uploadUrl'] as String),
        headers: Map<String, String>.from(signed['headers'] as Map),
        body: bytes,
      ),
    );
    if (!response.isSuccessful) {
      throw const FormatException('No se pudo cargar la fotografía.');
    }
  } finally {
    client.close();
  }
  await api.post('projects/$projectId/images', metadata);
  return true;
}
