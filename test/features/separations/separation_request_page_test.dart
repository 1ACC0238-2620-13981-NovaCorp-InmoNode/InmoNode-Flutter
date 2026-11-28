import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/quotation_actions.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';
import 'package:inmonode/features/separations/presentation/separation_request_page.dart';

import '../../acceptance/support/fake_file_picker.dart';
import '../quotations/quotation_fakes.dart';
import 'fake_buyer_backend.dart';

const transactionId = '3f2a9c1b-0000-4000-8000-000000000001';

/// A real PNG of one white pixel, so the page can show its preview.
final pngPhoto = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  late FakeBuyerBackend backend;
  late FakeFilePicker picker;
  late List<http.Request> storage;

  setUp(() {
    backend = FakeBuyerBackend()
      ..on('POST', 'lots/1/separation-requests', {
        'transactionId': transactionId,
        'status': 'BLOCKED',
        'requestedAt': '2026-11-28T15:00:00Z',
        'lockExpiresAt': '2026-11-28T16:00:00Z',
      }, 201)
      ..on('GET', 'reservations/$transactionId/payment-evidences', {
        'transactionId': transactionId,
        'status': 'BLOCKED',
        'initialAmount': 3500,
        'currency': 'PEN',
        'waitingUntil': '2026-11-28T16:00:00Z',
        'evidences': <Object>[],
        'totalCount': 0,
      })
      ..on('GET', 'reservations/$transactionId/contract', {'availability': 'NOT_AVAILABLE'})
      ..on('POST', 'buyer-profile/identity-document/upload-url', {
        'uploadUrl': 'https://files.inmonode.test/buyer-profiles/7/photo.png?signature=test',
        'objectKey': 'buyer-profiles/7/photo.png',
        'headers': {'Content-Type': 'image/png'},
      })
      ..onRequest('PUT', 'buyer-profile', (request) => json({...registeredBuyerProfile, 'phone': '912345678'}));
    getIt.registerSingleton<BuyerApi>(backend.api);
    picker = FakeFilePicker();
    FileSelectorPlatform.instance = picker;
    storage = [];
  });
  tearDown(() => getIt.reset());

  /// The end of a simulation, in a window tall enough for the whole separation page.
  Future<void> openSimulation(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: QuotationActions(quotation: testQuotation())),
      ),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Separar lote'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  /// Confirms, with the file repository answering the photo's upload.
  Future<void> confirm(WidgetTester tester) => http.runWithClient(
    () async {
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar separación'));
      await tester.pumpAndSettle();
    },
    () => MockClient((request) async {
      storage.add(request);
      return http.Response('', 200);
    }),
  );

  testWidgets('the first separation asks for the buyer data and the photo before the lot is held (US-19, Scenario 3)', (
    tester,
  ) async {
    backend.onRequest('GET', 'buyer-profile', (_) => failure(404, 'BUYER_PROFILE_NOT_FOUND', 'Recurso no encontrado'));
    await openSimulation(tester);

    expect(find.byType(SeparationRequestPage), findsOneWidget);
    expect(find.textContaining('quedará bloqueado a tu nombre por 1 hora'), findsOneWidget);
    expect(find.textContaining('Es tu primera separación'), findsOneWidget);
    await confirm(tester);
    expect(find.text('Ingresa los 8 dígitos de tu DNI.'), findsOneWidget);
    expect(find.text('Ingresa tu nombre como figura en el documento.'), findsOneWidget);
    expect(find.text('Ingresa un teléfono de 7 a 15 dígitos.'), findsOneWidget);

    await tester.enterText(field('Número de DNI'), '45678912');
    await tester.enterText(field('Nombre completo'), ' Ana  Quispe ');
    await tester.enterText(field('Teléfono'), '987 654 321');
    await confirm(tester);
    expect(find.text('Adjunta una foto de tu documento de identidad.'), findsOneWidget);
    expect(backend.sent('PUT', 'buyer-profile'), isEmpty);

    picker.next = XFile.fromData(pngPhoto, name: 'dni.png', path: 'dni.png');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Adjuntar foto del documento'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsOneWidget);
    expect(picker.opened.single.single.extensions, ['jpg', 'jpeg', 'png']);
    await confirm(tester);

    final photo = backend.sent('POST', 'buyer-profile/identity-document/upload-url').single as Map<String, dynamic>;
    expect(photo['contentType'], 'image/png');
    expect(photo['sizeBytes'], pngPhoto.length);
    expect(storage.single.method, 'PUT');
    expect(storage.single.headers['Authorization'], isNull, reason: 'the file repository never gets the session');
    expect(storage.single.bodyBytes, pngPhoto);
    expect(backend.sent('PUT', 'buyer-profile'), [
      {
        'documentType': 'DNI',
        'documentNumber': '45678912',
        'fullName': 'Ana Quispe',
        'phone': '987654321',
        'identityDocument': photo,
      },
    ]);
    final order = [for (final request in backend.requests) '${request.method} ${request.url.path.split('/v1/').last}'];
    expect(order.indexOf('PUT buyer-profile'), lessThan(order.indexOf('POST lots/1/separation-requests')));
    expect(find.byType(ReservationPage), findsOneWidget);
  });

  testWidgets('the next separations come with the data filled in and save nothing when unchanged', (tester) async {
    backend.on('GET', 'buyer-profile', registeredBuyerProfile);
    await openSimulation(tester);

    expect(find.textContaining('Son los datos de tu separación anterior'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '45678912'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Ana Quispe'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '987654321'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Ver foto registrada'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Cambiar foto'), findsOneWidget);
    await confirm(tester);

    expect(backend.sent('PUT', 'buyer-profile'), isEmpty);
    expect(backend.sent('POST', 'buyer-profile/identity-document/upload-url'), isEmpty);
    expect(backend.sent('POST', 'lots/1/separation-requests'), [
      {'quotationId': 1},
    ]);
    expect(find.byType(ReservationPage), findsOneWidget);
  });

  testWidgets('a corrected phone is saved before separating, keeping the registered photo', (tester) async {
    backend.on('GET', 'buyer-profile', registeredBuyerProfile);
    await openSimulation(tester);

    await tester.enterText(field('Teléfono'), '912-345-678');
    await confirm(tester);

    expect(backend.sent('PUT', 'buyer-profile'), [
      {
        'documentType': 'DNI',
        'documentNumber': '45678912',
        'fullName': 'Ana Quispe',
        'phone': '912345678',
        'identityDocument': null,
      },
    ]);
    expect(storage, isEmpty);
    expect(find.byType(ReservationPage), findsOneWidget);
  });

  testWidgets('a RUC has 11 digits', (tester) async {
    backend.on('GET', 'buyer-profile', registeredBuyerProfile);
    await openSimulation(tester);

    await tester.tap(find.text('RUC'));
    await tester.pumpAndSettle();
    expect(field('Razón social o nombre completo'), findsOneWidget);
    await confirm(tester);

    expect(find.text('Ingresa los 11 dígitos de tu RUC.'), findsOneWidget);
    expect(backend.sent('POST', 'lots/1/separation-requests'), isEmpty);
  });

  testWidgets('a photo that is not a JPG or a PNG is refused at once', (tester) async {
    backend.onRequest('GET', 'buyer-profile', (_) => failure(404, 'BUYER_PROFILE_NOT_FOUND', 'Recurso no encontrado'));
    await openSimulation(tester);

    picker.next = XFile.fromData(Uint8List.fromList('GIF89a'.codeUnits), name: 'dni.png', path: 'dni.png');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Adjuntar foto del documento'));
    await tester.pumpAndSettle();

    expect(find.text('Formato no admitido: adjunta una foto JPG o PNG del documento.'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('going back from the page separates nothing', (tester) async {
    backend.on('GET', 'buyer-profile', registeredBuyerProfile);
    await openSimulation(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(SeparationRequestPage), findsNothing);
    expect(backend.sent('POST', 'lots/1/separation-requests'), isEmpty);
  });
}
