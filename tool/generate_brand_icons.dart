import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/core/theme.dart';
import 'package:inmonode/core/widgets/inmonode_logo.dart';

/// Draws the app icons of Android, iOS and Web from the isotype the app paints (`InmoNodeMarkPainter`), so every
/// icon is the mark of the style guide. It needs the engine to draw, so it runs as a test:
///
///     flutter test tool/generate_brand_icons.dart
///
/// The adaptive icon and the launch screen of Android are vector drawables (android/app/src/main/res/drawable)
/// with the same geometry, so they are not generated here.
void main() {
  testWidgets('generates the brand icons', (tester) async {
    await tester.runAsync(() async {
      // Android before 8.0 (no adaptive icon): the mark on an off-white rounded square.
      const androidDensities = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192};
      for (final MapEntry(key: density, value: size) in androidDensities.entries) {
        await _write('android/app/src/main/res/mipmap-$density/ic_launcher.png', size, _Plate.rounded, 0.62);
      }

      // iOS rounds the corners itself and refuses an icon with an alpha channel: full-bleed and opaque.
      const iosIcons = {
        '20x20@1x': 20, '20x20@2x': 40, '20x20@3x': 60, '29x29@1x': 29, '29x29@2x': 58, '29x29@3x': 87, //
        '40x40@1x': 40, '40x40@2x': 80, '40x40@3x': 120, '60x60@2x': 120, '60x60@3x': 180, //
        '76x76@1x': 76, '76x76@2x': 152, '83.5x83.5@2x': 167, '1024x1024@1x': 1024,
      };
      for (final MapEntry(key: name, value: size) in iosIcons.entries) {
        await _write('ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-$name.png', size, _Plate.opaque, 0.6);
      }
      // The launch screen centers this image (96 pt) on the off-white background of LaunchScreen.storyboard.
      for (final (suffix, size) in [('', 96), ('@2x', 192), ('@3x', 288)]) {
        await _write('ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png', size, _Plate.none, 1);
      }

      // Web: the favicon, the install icons of the manifest and the home-screen icon of Safari.
      await _write('web/favicon.png', 32, _Plate.rounded, 0.78);
      await _write('web/icons/Icon-192.png', 192, _Plate.rounded, 0.62);
      await _write('web/icons/Icon-512.png', 512, _Plate.rounded, 0.62);
      // A maskable icon may be cut to a circle of 80 % of its side, so the mark stays well inside it.
      await _write('web/icons/Icon-maskable-192.png', 192, _Plate.opaque, 0.5);
      await _write('web/icons/Icon-maskable-512.png', 512, _Plate.opaque, 0.5);
      await _write('web/icons/apple-touch-icon.png', 180, _Plate.opaque, 0.6);
    });
  });
}

/// What the mark sits on.
enum _Plate {
  /// Transparent: the mark alone.
  none,

  /// An off-white square with rounded corners, on a transparent canvas.
  rounded,

  /// An off-white square that fills the canvas; written without an alpha channel.
  opaque,
}

/// Draws the mark, [markHeight] of the side tall, centered on its [plate], and writes it as a PNG of [size] px.
Future<void> _write(String path, int size, _Plate plate, double markHeight) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = size.toDouble();
  final background = Paint()..color = AppColors.offWhite;
  switch (plate) {
    case _Plate.none:
      break;
    case _Plate.rounded:
      canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & Size(side, side), Radius.circular(side * 0.2)), background);
    case _Plate.opaque:
      canvas.drawRect(Offset.zero & Size(side, side), background);
  }
  final markSide = side * markHeight;
  canvas.translate((side - markSide) / 2, (side - markSide) / 2);
  const InmoNodeMarkPainter().paint(canvas, Size(markSide, markSide));

  final image = await recorder.endRecording().toImage(size, size);
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final png = _encodePng(size, size, pixels!.buffer.asUint8List(), alpha: plate != _Plate.opaque);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png);
  stdout.writeln('$path ($size px)');
}

/// A PNG of 8-bit RGBA, or RGB when [alpha] is false (the pixels must then be opaque).
Uint8List _encodePng(int width, int height, Uint8List rgba, {required bool alpha}) {
  final channels = alpha ? 4 : 3;
  final rows = BytesBuilder(copy: false);
  for (var y = 0; y < height; y++) {
    final row = Uint8List(1 + width * channels); // Filter type 0 (none) leads each row.
    for (var x = 0; x < width; x++) {
      final from = (y * width + x) * 4;
      row.setRange(1 + x * channels, 1 + (x + 1) * channels, rgba, from);
    }
    rows.add(row);
  }
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, alpha ? 6 : 2);
  return (BytesBuilder(copy: false)
        ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        ..add(_chunk('IHDR', header.buffer.asUint8List()))
        ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(rows.takeBytes())))
        ..add(_chunk('IEND', Uint8List(0))))
      .takeBytes();
}

Uint8List _chunk(String type, List<int> data) {
  final typed = [...type.codeUnits, ...data];
  final length = ByteData(4)..setUint32(0, data.length);
  final crc = ByteData(4)..setUint32(0, _crc32(typed));
  return Uint8List.fromList([...length.buffer.asUint8List(), ...typed, ...crc.buffer.asUint8List()]);
}

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
