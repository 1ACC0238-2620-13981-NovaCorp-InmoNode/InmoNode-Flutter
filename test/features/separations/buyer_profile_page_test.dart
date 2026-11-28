import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/features/iam/application/refresh_session_use_case.dart';
import 'package:inmonode/features/iam/application/restore_session_use_case.dart';
import 'package:inmonode/features/iam/application/sign_out_use_case.dart';
import 'package:inmonode/features/iam/presentation/profile_page.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_profile_page.dart';

import '../../acceptance/support/fake_file_picker.dart';
import '../iam/iam_fakes.dart';
import 'fake_buyer_backend.dart';
import 'separation_request_page_test.dart' show pngPhoto;

void main() {
  late FakeBuyerBackend backend;
  late FakeFilePicker picker;
  late List<http.Request> storage;

  setUp(() {
    backend = FakeBuyerBackend()
      ..on('POST', 'buyer-profile/identity-document/upload-url', {
        'uploadUrl': 'https://files.inmonode.test/buyer-profiles/7/photo.png?signature=test',
        'objectKey': 'buyer-profiles/7/photo.png',
        'headers': {'Content-Type': 'image/png'},
      });
    getIt.registerSingleton<BuyerApi>(backend.api);
    picker = FakeFilePicker();
    FileSelectorPlatform.instance = picker;
    storage = [];
  });
  tearDown(() => getIt.reset());

  /// The buyer's profile, as the role navigation shows it, in a window tall enough for the whole data page.
  Future<void> openProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sessions = InMemorySessionRepository();
    final auth = FakeAuthRepository();
    final session = SessionViewModel(
      restoreSession: RestoreSessionUseCase(
        sessionRepository: sessions,
        refreshSession: RefreshSessionUseCase(authRepository: auth, sessionRepository: sessions),
        now: () => fixedNow,
      ),
      endSession: SignOutUseCase(authRepository: auth, sessionRepository: sessions),
    )..onSignedIn(testSession());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfilePage(viewModel: session, actions: const [BuyerDataButton()]),
        ),
      ),
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Datos de comprador'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  /// Saves, with the file repository answering the photo's upload.
  Future<void> save(WidgetTester tester) => http.runWithClient(
    () async {
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar datos'));
      await tester.pumpAndSettle();
    },
    () => MockClient((request) async {
      storage.add(request);
      return http.Response('', 200);
    }),
  );

  testWidgets('the buyer corrects their data from the profile and keeps the photo (US-19, Scenario 3)', (tester) async {
    backend
      ..on('GET', 'buyer-profile', registeredBuyerProfile)
      ..onRequest('PUT', 'buyer-profile', (_) => json({...registeredBuyerProfile, 'phone': '912345678'}));
    await openProfile(tester);

    expect(find.byType(BuyerProfilePage), findsOneWidget);
    expect(find.textContaining('tu contrato te nombra con ellos'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Número de DNI')).controller!.text, '45678912');
    expect(tester.widget<TextFormField>(field('Nombre completo')).controller!.text, 'Ana Quispe');
    expect(find.widgetWithText(OutlinedButton, 'Ver foto registrada'), findsOneWidget);

    await tester.enterText(field('Teléfono'), '912 345 678');
    await save(tester);

    expect(backend.sent('PUT', 'buyer-profile'), [
      {
        'documentType': 'DNI',
        'documentNumber': '45678912',
        'fullName': 'Ana Quispe',
        'phone': '912345678',
        'identityDocument': null,
      },
    ]);
    expect(storage, isEmpty, reason: 'the registered photo stays');
    expect(find.text('Tus datos de comprador quedaron guardados.'), findsOneWidget);

    await save(tester);
    expect(backend.sent('PUT', 'buyer-profile'), hasLength(1), reason: 'nothing changed since the last save');
  });

  testWidgets('a buyer who never separated registers their data and the photo from the profile', (tester) async {
    backend
      ..onRequest('GET', 'buyer-profile', (_) => failure(404, 'BUYER_PROFILE_NOT_FOUND', 'Recurso no encontrado'))
      ..onRequest('PUT', 'buyer-profile', (_) => json(registeredBuyerProfile));
    await openProfile(tester);

    expect(find.textContaining('Aún no registras tus datos'), findsOneWidget);
    await tester.enterText(field('Número de DNI'), '45678912');
    await tester.enterText(field('Nombre completo'), 'Ana Quispe');
    await tester.enterText(field('Teléfono'), '987654321');
    await save(tester);
    expect(find.text('Adjunta una foto de tu documento de identidad.'), findsOneWidget);
    expect(backend.sent('PUT', 'buyer-profile'), isEmpty);

    picker.next = XFile.fromData(pngPhoto, name: 'dni.png', path: 'dni.png');
    await tester.tap(find.widgetWithText(OutlinedButton, 'Adjuntar foto del documento'));
    await tester.pumpAndSettle();
    await save(tester);

    final photo = backend.sent('POST', 'buyer-profile/identity-document/upload-url').single as Map<String, dynamic>;
    expect(storage.single.bodyBytes, pngPhoto);
    expect((backend.sent('PUT', 'buyer-profile').single as Map<String, dynamic>)['identityDocument'], photo);
    expect(find.text('Tus datos de comprador quedaron guardados.'), findsOneWidget);
    expect(find.textContaining('Ya registraste una foto de tu documento'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Ver foto registrada'), findsOneWidget);
  });

  testWidgets('the data page says when the data cannot be loaded and tries again', (tester) async {
    var calls = 0;
    backend.onRequest(
      'GET',
      'buyer-profile',
      (_) => ++calls == 1
          ? failure(503, 'SERVICE_UNAVAILABLE', 'El servicio no está disponible')
          : json(registeredBuyerProfile),
    );
    await openProfile(tester);

    expect(find.text('El servicio no está disponible'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Reintentar'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field('Nombre completo')).controller!.text, 'Ana Quispe');
  });
}
