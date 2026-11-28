import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/network/api_response.dart';

/// Uploads [bytes] with the presigned PUT the Web Services answered (`{uploadUrl, headers}`), sending the
/// headers exactly as given.
///
/// It uses a client of its own: the file repository must never receive the user's bearer token. On Web
/// the repository must allow PUT from the app's origin (CORS); otherwise the browser blocks the upload
/// before it leaves, which looks like a connection failure.
Future<void> putToStorage(
  Map<String, dynamic> signed,
  Uint8List bytes, {
  http.Client? client,
}) async {
  final storage = client ?? http.Client();
  try {
    final response = await guardRequest(
      storage.put(
        Uri.parse(signed['uploadUrl'] as String),
        headers: Map<String, String>.from(signed['headers'] as Map),
        body: bytes,
      ),
    );
    if (!response.isSuccessful) {
      throw const FormatException(
        'El almacenamiento rechazó el archivo. Vuelve a intentarlo; si se repite, avisa a soporte.',
      );
    }
  } on ApiException {
    throw const FormatException(
      'No se pudo subir el archivo al almacenamiento. Revisa tu conexión e inténtalo de nuevo; si se repite, avisa a soporte.',
    );
  } finally {
    if (client == null) storage.close();
  }
}
