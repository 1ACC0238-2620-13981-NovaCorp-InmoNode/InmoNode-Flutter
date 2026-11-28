import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/network/storage_upload.dart';

void main() {
  final signed = {
    'uploadUrl': 'https://bucket.s3.amazonaws.com/vouchers/v-1?X-Amz-Signature=abc',
    'headers': {'Content-Type': 'image/png'},
  };
  final bytes = Uint8List.fromList([137, 80, 78, 71]);

  test('sends the file with the signed headers only, never the bearer token', () async {
    late http.Request sent;
    await putToStorage(
      signed,
      bytes,
      client: MockClient((request) async {
        sent = request;
        return http.Response('', 200);
      }),
    );

    expect(sent.method, 'PUT');
    expect(sent.url.toString(), signed['uploadUrl']);
    expect(sent.headers['Content-Type'], 'image/png');
    expect(sent.headers.keys.map((key) => key.toLowerCase()), isNot(contains('authorization')));
    expect(sent.bodyBytes, bytes);
  });

  test('says the repository refused the file when it answers an error', () async {
    await expectLater(
      putToStorage(signed, bytes, client: MockClient((_) async => http.Response('', 403))),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('rechazó el archivo'))),
    );
  });

  test('says the file did not reach the repository when the browser blocks the upload', () async {
    await expectLater(
      putToStorage(
        signed,
        bytes,
        client: MockClient((_) async => throw http.ClientException('XMLHttpRequest error.')),
      ),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('No se pudo subir el archivo'))),
    );
  });
}
