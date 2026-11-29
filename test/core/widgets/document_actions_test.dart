import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:url_launcher/link.dart';

void main() {
  test('opens document links over https, and plain http only on a local development host', () {
    expect(documentUri('https://bucket.s3.amazonaws.com/contract.pdf'), isNotNull);
    expect(documentUri('http://localhost:9000/inmonode/contract.pdf'), isNotNull);
    expect(documentUri('http://10.0.2.2:9000/inmonode/contract.pdf'), isNotNull);
    expect(documentUri('http://files.example.com/contract.pdf'), isNull);
    expect(documentUri('javascript:alert(1)'), isNull);
    expect(documentUri('file:///sdcard/contract.pdf'), isNull);
    expect(documentUri('contract.pdf'), isNull);
  });

  group('on the Web, a file of the repository is downloaded rather than opened in a tab the browser blocks', () {
    final contract = Uri.parse('https://files.test/inmonode-vouchers/contracts/tx-1/6af1c9f4.pdf?X-Amz-Signature=x');

    test('reads the file with its type, named as asked with the extension of the link', () async {
      final file = await fetchDocument(
        contract,
        name: 'contrato-18E4B363',
        client: MockClient(
          (request) async => http.Response.bytes(
            Uint8List.fromList([37, 80, 68, 70]),
            200,
            headers: {'content-type': 'application/pdf'},
          ),
        ),
      );

      expect(file.name, 'contrato-18E4B363.pdf');
      expect(file.mimeType, 'application/pdf');
      expect(file.bytes, [37, 80, 68, 70]);
    });

    test('keeps the name of the link when none is given', () {
      expect(documentName(contract, null), '6af1c9f4.pdf');
      expect(documentName(Uri.parse('https://files.test/buyer-profiles/7/photo.jpg'), 'documento'), 'documento.jpg');
      expect(documentName(Uri.parse('https://files.test/'), null), 'documento');
    });

    test('says when the signed link expired, and when the file could not be read', () async {
      Future<Object?> failure(MockClient client) async {
        try {
          await fetchDocument(contract, client: client);
          return null;
        } on FormatException catch (e) {
          return e.message;
        }
      }

      expect(
        await failure(MockClient((request) async => http.Response('<Error>Request has expired</Error>', 403))),
        'El enlace del documento venció. Actualiza la página e inténtalo nuevamente.',
      );
      expect(
        await failure(MockClient((request) async => http.Response('', 500))),
        'No se pudo descargar el documento. Inténtalo nuevamente.',
      );
      expect(
        await failure(MockClient((request) async => throw http.ClientException('XMLHttpRequest error.'))),
        'No se pudo descargar el documento. Inténtalo nuevamente.',
      );
    });
  });

  testWidgets('a page of another site is a real link, which the browser does not block', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ExternalLinkButton(label: 'Firmar contrato', url: 'https://sign.test/s/abc'),
              ExternalLinkButton(label: 'Enlace inseguro', url: 'javascript:alert(1)'),
            ],
          ),
        ),
      ),
    );

    final link = tester.widget<Link>(find.byType(Link));
    expect(link.uri, Uri.parse('https://sign.test/s/abc'));
    expect(link.target, LinkTarget.blank);
    expect(find.widgetWithText(OutlinedButton, 'Firmar contrato'), findsOneWidget);
    expect(find.text('Enlace inseguro'), findsNothing);
  });

  Future<void> pumpAction(WidgetTester tester, Future<bool> Function() action) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AsyncAction(label: 'Guardar', doneMessage: 'Guardado.', action: action),
        ),
      ),
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirms an action that was done', (tester) async {
    await pumpAction(tester, () async => true);

    expect(find.text('Guardado.'), findsOneWidget);
  });

  testWidgets('stays silent when the user closed the dialog of the action', (tester) async {
    await pumpAction(tester, () async => false);

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('shows why an action failed instead of confirming it', (tester) async {
    await pumpAction(tester, () async => throw const FormatException('El archivo debe tener hasta 5 MB.'));

    expect(find.text('El archivo debe tener hasta 5 MB.'), findsOneWidget);
    expect(find.text('Guardado.'), findsNothing);
  });
}
