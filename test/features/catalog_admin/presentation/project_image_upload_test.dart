import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/features/catalog_admin/presentation/project_image_upload.dart';

import '../../separations/fake_buyer_backend.dart';

/// A file whose first bytes are [header], padded to [size].
XFile file(String name, List<int> header, [int size = 64]) =>
    XFile.fromData(Uint8List(size)..setRange(0, header.length, header), name: name, path: name);

const pngHeader = [137, 80, 78, 71, 13, 10, 26, 10];
const jpegHeader = [255, 216, 255, 224];
const gifHeader = [71, 73, 70, 56, 57, 97];

void main() {
  late FakeBuyerBackend backend;
  late List<http.Request> storage;

  setUp(() {
    storage = [];
    backend = FakeBuyerBackend()
      ..on('POST', 'projects/7/images/upload-url', {
        'uploadUrl': 'https://files.test/projects/7/photo?signature=abc',
        'headers': {'Content-Type': 'image/png'},
      })
      ..on('POST', 'projects/7/images', {'url': 'https://files.test/projects/7/photo'}, 201);
  });

  Future<bool> upload(XFile? chosen) => http.runWithClient(
    () => uploadProjectImage(backend.api, 7, pickFile: () async => chosen),
    () => MockClient((request) async {
      storage.add(request);
      return http.Response('', 200);
    }),
  );

  test('a PNG photo is stored and added to the project (US-57, Scenario 1)', () async {
    expect(await upload(file('render.png', pngHeader, 2048)), isTrue);

    final [metadata] = backend.sent('POST', 'projects/7/images/upload-url');
    expect(metadata, containsPair('contentType', 'image/png'));
    expect(metadata, containsPair('sizeBytes', 2048));
    expect(storage.single.method, 'PUT');
    expect(storage.single.headers, isNot(contains('authorization')));
    expect(backend.sent('POST', 'projects/7/images'), [metadata]);
  });

  test('the bytes decide the format, whatever the name says', () async {
    await upload(file('foto.png', jpegHeader));

    expect(backend.sent('POST', 'projects/7/images/upload-url').single, containsPair('contentType', 'image/jpeg'));
  });

  test('a file of another format is refused before anything is stored (US-57, Scenario 1)', () async {
    await expectLater(
      upload(file('animation.png', gifHeader)),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'Selecciona una imagen JPG o PNG válida.')),
    );
    expect(backend.requests, isEmpty);
    expect(storage, isEmpty);
  });

  test('a photo over 5 MB is refused before anything is stored (US-57, Scenario 1)', () async {
    await expectLater(
      upload(file('render.png', pngHeader, 5242881)),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('5 MB'))),
    );
    expect(backend.requests, isEmpty);
  });

  test('closing the picker uploads nothing', () async {
    expect(await upload(null), isFalse);
    expect(backend.requests, isEmpty);
  });
}
