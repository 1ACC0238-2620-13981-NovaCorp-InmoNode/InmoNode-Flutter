import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/quotation_actions.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import '../quotations/quotation_fakes.dart';
import 'fake_buyer_backend.dart';

const transactionId = '3f2a9c1b-0000-4000-8000-000000000001';

const blockedReservation = {
  'transactionId': transactionId,
  'status': 'BLOCKED',
  'initialAmount': 3500,
  'currency': 'PEN',
  'waitingUntil': '2026-11-28T16:00:00Z',
  'evidences': <Object>[],
  'totalCount': 0,
};

void main() {
  late FakeBuyerBackend backend;

  setUp(() {
    // A buyer whose data an earlier separation registered: the separation page comes filled in (US-19, Scenario 3).
    backend = FakeBuyerBackend()..on('GET', 'buyer-profile', registeredBuyerProfile);
    getIt.registerSingleton<BuyerApi>(backend.api);
  });
  tearDown(() => getIt.reset());

  /// The end of a simulation, opened over a project page so that "Elegir otro lote" has somewhere to go back. The
  /// window is tall enough for the whole separation page.
  Future<void> openSimulation(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => Scaffold(body: QuotationActions(quotation: testQuotation()))),
              ),
              child: const Text('Proyecto'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Proyecto'));
    await tester.pumpAndSettle();
  }

  Future<void> confirmSeparation(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Separar lote'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar separación'));
    await tester.pumpAndSettle();
  }

  testWidgets('the simulation closes with "Separar lote" and the schedule in PDF (US-19, Scenario 4)', (tester) async {
    await openSimulation(tester);

    expect(find.widgetWithText(FilledButton, 'Separar lote'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Descargar cronograma en PDF'), findsOneWidget);
  });

  testWidgets('a separation holds the lot for an hour and opens its voucher upload (US-19, Scenario 1)', (
    tester,
  ) async {
    backend
      ..on('POST', 'lots/1/separation-requests', {
        'transactionId': transactionId,
        'status': 'BLOCKED',
        'requestedAt': '2026-11-28T15:00:00Z',
        'lockExpiresAt': '2026-11-28T16:00:00Z',
      }, 201)
      ..on('GET', 'reservations/$transactionId/payment-evidences', blockedReservation)
      ..on('GET', 'reservations/$transactionId/contract', {'availability': 'NOT_AVAILABLE'});
    await openSimulation(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Separar lote'));
    await tester.pumpAndSettle();
    expect(find.textContaining('quedará bloqueado a tu nombre por 1 hora'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar separación'));
    await tester.pumpAndSettle();

    expect(backend.sent('POST', 'lots/1/separation-requests'), [
      {'quotationId': 1},
    ]);
    expect(find.textContaining('Lote A-01 bloqueado a tu nombre hasta el'), findsOneWidget);
    expect(find.byType(ReservationPage), findsOneWidget);
    expect(find.text('Código de separación: 3F2A9C1B'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Adjuntar comprobante'), findsOneWidget);
  });

  testWidgets('a lot taken a moment before sends the buyer back to choose another (US-19, Scenario 2)', (
    tester,
  ) async {
    backend.on('POST', 'lots/1/separation-requests', {
      'code': 'LOT_CONFLICT',
      'message': 'El lote ya no está disponible; elige otro lote',
      'details': 'lot A-01 was taken by another operation; choose another lot',
    }, 409);
    await openSimulation(tester);

    await confirmSeparation(tester);

    expect(find.text('Lote no disponible'), findsOneWidget);
    expect(find.textContaining('Otro comprador separó el lote A-01 hace un momento.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Elegir otro lote'));
    await tester.pumpAndSettle();
    expect(find.byType(QuotationActions), findsNothing);
    expect(find.text('Proyecto'), findsOneWidget);
  });

  testWidgets('an expired simulation asks to simulate again instead of a generic rule violation', (tester) async {
    backend.on('POST', 'lots/1/separation-requests', {
      'code': 'BUSINESS_RULE_VIOLATION',
      'message': 'Violación de regla de negocio',
      'details': 'quotation 1 expired at 2026-11-18T23:52:17Z; simulate the financing again',
    }, 422);
    await openSimulation(tester);

    await confirmSeparation(tester);

    expect(find.text('Esta simulación venció. Vuelve a simular el financiamiento para separar el lote.'), findsOneWidget);
    expect(find.text('Violación de regla de negocio'), findsNothing);
    expect(find.byType(QuotationActions), findsOneWidget);
  });

  group('separationRefusal', () {
    ApiException error(String code, [String? details]) =>
        ApiException(statusCode: 400, code: code, message: 'mensaje del servidor', details: details);

    test('names the lot when it is gone, so the buyer chooses another', () {
      expect(separationRefusal(error('LOT_NOT_FOUND'), 'B-07'), contains('El lote B-07 ya no está publicado'));
      expect(lotIsGone(error('LOT_CONFLICT')), isTrue);
      expect(lotIsGone(error('LOT_NOT_FOUND')), isTrue);
      expect(lotIsGone(error('QUOTATION_NOT_FOUND')), isFalse);
    });

    test('asks to simulate again when the quotation no longer holds', () {
      expect(separationRefusal(error('QUOTATION_NOT_FOUND'), 'A-01'), contains('Vuelve a simular'));
      expect(separationRefusal(error('BUSINESS_RULE_VIOLATION', 'other rule'), 'A-01'), contains('Vuelve a simular'));
    });

    test('leaves any other error to the backend message', () {
      expect(separationRefusal(error('NETWORK_ERROR'), 'A-01'), isNull);
      expect(separationRefusal(error('UNAUTHORIZED'), 'A-01'), isNull);
    });
  });
}
