import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/features/vouchers/presentation/voucher_upload_page.dart';

import '../separations/fake_buyer_backend.dart';

/// On Android and iOS an XFile takes its name from its path, as the picker gives it.
XFile picked(String name, int size) =>
    XFile.fromData(Uint8List(size), name: name, path: name);

void main() {
  late FakeBuyerBackend backend;
  late List<http.Request> storage;

  setUp(() {
    storage = [];
    backend = FakeBuyerBackend()
      ..on('POST', 'vouchers/upload-url', {
        'uploadUrl': 'https://files.test/vouchers/v1?signature=abc',
        'headers': {'Content-Type': 'image/png'},
      })
      ..on('POST', 'vouchers', {'status': 'PENDING'}, 201);
  });

  /// The upload page over a reservation, so it has a page to go back to; [onSent] gets what it answers.
  Future<void> open(
    WidgetTester tester,
    XFile? file, {
    void Function(bool?)? onSent,
  }) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final sent = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => VoucherUploadPage(
                    api: backend.api,
                    transactionId: 'tx-1',
                    currency: 'PEN',
                    initialAmount: 4500,
                    pickFile: () async => file,
                  ),
                ),
              );
              onSent?.call(sent);
            },
            child: const Text('Mi separación'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mi separación'));
    await tester.pumpAndSettle();
  }

  Future<void> chooseFile(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.attach_file));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester) async {
    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Enviar a verificación'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'missing transfer data points at each field and sends nothing (US-20, Scenario 3)',
    (tester) async {
      await open(tester, picked('voucher.png', 2048));
      await chooseFile(tester);

      await send(tester);

      expect(
        find.text('Ingresa el monto, con hasta dos decimales.'),
        findsOneWidget,
      );
      expect(find.text('Ingresa el código de operación.'), findsOneWidget);
      expect(find.text('Selecciona la fecha.'), findsOneWidget);
      expect(backend.requests, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Monto pagado (PEN)'),
        '0',
      );
      await send(tester);
      expect(
        find.text('Ingresa el monto, con hasta dos decimales.'),
        findsOneWidget,
      );
      expect(backend.requests, isEmpty);
    },
  );

  testWidgets(
    'the operation date cannot be later than today (US-20, Scenario 3)',
    (tester) async {
      await open(tester, null);

      await tester.tap(
        find.widgetWithText(TextFormField, 'Fecha de operación'),
      );
      await tester.pumpAndSettle();

      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      final today = DateTime.now();
      expect(DateUtils.dateOnly(picker.lastDate), DateUtils.dateOnly(today));
    },
  );

  testWidgets(
    'a file over 5 MB is not kept and the buyer hears why (US-20, Scenario 2)',
    (tester) async {
      await open(tester, picked('voucher.jpg', maxVoucherBytes + 1));

      await chooseFile(tester);

      expect(
        find.text(
          'El archivo supera los 5 MB. Adjunta una foto o un PDF más liviano.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Seleccionar JPG, PNG o PDF (hasta 5 MB)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a file that is not a JPG, a PNG or a PDF is refused as an unsupported format (US-20, Scenario 2)',
    (tester) async {
      await open(tester, picked('voucher.gif', 2048));

      await chooseFile(tester);

      expect(
        find.text(
          'Formato no admitido: adjunta el comprobante en JPG, PNG o PDF.',
        ),
        findsOneWidget,
      );
      expect(find.text('voucher.gif'), findsNothing);
    },
  );

  testWidgets(
    'a valid voucher is uploaded with its transfer data and goes back to the separation (US-20, Scenario 1)',
    (tester) async {
      bool? sent;
      await http.runWithClient(
        () async {
          await open(
            tester,
            picked('Voucher.PNG', 2048),
            onSent: (value) => sent = value,
          );
          await chooseFile(tester);
          expect(find.text('Voucher.PNG'), findsOneWidget);
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Monto pagado (PEN)'),
            '4,500.00',
          );
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Código de operación'),
            ' OP-778899 ',
          );
          await tester.tap(
            find.widgetWithText(TextFormField, 'Fecha de operación'),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();

          await send(tester);
        },
        () => MockClient((request) async {
          storage.add(request);
          return http.Response('', 200);
        }),
      );

      final today = DateTime.now();
      final day =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final [metadata] = backend.sent('POST', 'vouchers/upload-url');
      expect(metadata, containsPair('reservationId', 'tx-1'));
      expect(metadata, containsPair('contentType', 'image/png'));
      expect(metadata, containsPair('sizeBytes', 2048));
      expect(storage.single.method, 'PUT');
      expect(
        storage.single.url.toString(),
        'https://files.test/vouchers/v1?signature=abc',
      );
      expect(storage.single.headers, isNot(contains('authorization')));
      expect(backend.sent('POST', 'vouchers'), [
        {
          ...metadata as Map<String, dynamic>,
          'amount': 4500,
          'currency': 'PEN',
          'operationDate': day,
          'operationCode': 'OP-778899',
          'manuallyCorrected': false,
        },
      ]);
      expect(sent, isTrue);
      expect(find.byType(VoucherUploadPage), findsNothing);
    },
  );

  test('only JPG, PNG and PDF files have a content type', () {
    expect(voucherContentType('scan.JPEG'), 'image/jpeg');
    expect(voucherContentType('scan.jpg'), 'image/jpeg');
    expect(voucherContentType('scan.pdf'), 'application/pdf');
    expect(voucherContentType('scan.heic'), isNull);
    expect(voucherContentType('scan'), isNull);
  });
}
