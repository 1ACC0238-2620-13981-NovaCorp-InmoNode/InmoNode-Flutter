import 'dart:typed_data';

/// The Web Services accept photos of up to 5 MB: the project gallery (US-57) and the buyer's identity
/// document (US-19).
const int maxPhotoBytes = 5242880;

/// `image/png` or `image/jpeg` when [bytes] start like one, or null for anything else. The bytes decide
/// the format, whatever the file is called.
String? photoContentType(Uint8List bytes) {
  final png =
      bytes.length >= 8 &&
      bytes[0] == 137 &&
      bytes[1] == 80 &&
      bytes[2] == 78 &&
      bytes[3] == 71;
  if (png) return 'image/png';
  final jpeg =
      bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255;
  return jpeg ? 'image/jpeg' : null;
}
