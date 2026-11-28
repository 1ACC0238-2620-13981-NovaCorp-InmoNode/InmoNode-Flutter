import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/infrastructure/contract_pages.dart';
import 'package:inmonode/features/separations/presentation/contract_reading_page.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import 'fake_buyer_backend.dart';

/// A white pixel stands in for a drawn page: the page keeps the size of an A4 sheet whatever its image.
final _pixel = MemoryImage(
  base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='),
);

List<ContractPage> a4Pages(int count) => [
  for (var i = 0; i < count; i++) ContractPage(image: _pixel, aspectRatio: 210 / 297),
];

const transactionId = 'tx-1';

Map<String, dynamic> issuedContract({String? acknowledgedAt}) => {
  'transactionId': transactionId,
  'availability': 'ISSUED',
  'contractId': 41,
  'issuedAt': '2026-11-27T22:19:49Z',
  'downloadUrl': 'https://files.test/contracts/41.pdf?signature=abc',
  'acknowledgedAt': acknowledgedAt,
  'status': 'ISSUED',
};

const verifiedReservation = {
  'transactionId': transactionId,
  'status': 'VERIFIED',
  'initialAmount': 4500,
  'currency': 'PEN',
  'evidences': <Object>[],
  'totalCount': 0,
};

void main() {
  void phoneWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder agreement() => find.byType(CheckboxListTile);
  bool agreementEnabled(WidgetTester tester) => tester.widget<CheckboxListTile>(agreement()).onChanged != null;
  FilledButton confirmButton(WidgetTester tester) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Registrar conformidad'));

  group('ContractReadingPage', () {
    testWidgets('the agreement stays disabled until the buyer scrolls to the end (US-22, Scenario 2)', (tester) async {
      phoneWindow(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ContractReadingPage(load: () async => a4Pages(4), onAgree: () async {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(agreementEnabled(tester), isFalse);
      expect(find.text('Recorre el contrato hasta la última página para habilitar la conformidad.'), findsOneWidget);
      expect(confirmButton(tester).onPressed, isNull);

      await tester.drag(find.byType(ListView), const Offset(0, -1500));
      await tester.pumpAndSettle();
      expect(agreementEnabled(tester), isFalse, reason: 'halfway is not the end');

      await tester.drag(find.byType(ListView), const Offset(0, -10000));
      await tester.pumpAndSettle();
      expect(find.text('Fin del contrato'), findsOneWidget);
      expect(agreementEnabled(tester), isTrue);

      await tester.drag(find.byType(ListView), const Offset(0, 10000));
      await tester.pumpAndSettle();
      expect(agreementEnabled(tester), isTrue, reason: 'scrolling back up keeps the reading');
    });

    testWidgets('checking the agreement and confirming registers it and closes (US-22, Scenario 1)', (tester) async {
      phoneWindow(tester);
      var agreements = 0;
      bool? closedWith;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => closedWith = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ContractReadingPage(load: () async => a4Pages(2), onAgree: () async => agreements++),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -10000));
      await tester.pumpAndSettle();

      await tester.tap(agreement());
      await tester.pumpAndSettle();
      expect(confirmButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Registrar conformidad'));
      await tester.pumpAndSettle();

      expect(agreements, 1);
      expect(closedWith, isTrue);
      expect(find.byType(ContractReadingPage), findsNothing);
    });

    testWidgets('a contract that fits on the screen counts as read', (tester) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ContractReadingPage(load: () async => a4Pages(1), onAgree: () async {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(agreementEnabled(tester), isTrue);
    });

    testWidgets('a contract that cannot be drawn offers to try again', (tester) async {
      phoneWindow(tester);
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: ContractReadingPage(
            load: () async {
              attempts++;
              if (attempts == 1) throw const FormatException('No se pudo descargar el contrato. Inténtalo de nuevo.');
              return a4Pages(1);
            },
            onAgree: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No se pudo descargar el contrato. Inténtalo de nuevo.'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.byType(Image), findsOneWidget);
    });
  });

  group('ReservationPage', () {
    late FakeBuyerBackend backend;

    setUp(() => backend = FakeBuyerBackend()..on('GET', 'reservations/$transactionId/payment-evidences', verifiedReservation));

    Future<void> open(WidgetTester tester, {List<String>? drawn}) async {
      phoneWindow(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ReservationPage(
            api: backend.api,
            transactionId: transactionId,
            drawContract: (url) async {
              drawn?.add(url);
              return a4Pages(2);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('an issued contract can be read and downloaded (US-21, Scenario 1)', (tester) async {
      backend.on('GET', 'reservations/$transactionId/contract', issuedContract());
      await open(tester);

      expect(find.text('Contrato emitido'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Leer contrato PDF'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'), findsOneWidget);
    });

    testWidgets('a paid separation not audited yet shows the contract in preparation, with nothing to download '
        '(US-21, Scenario 2)', (tester) async {
      backend.on('GET', 'reservations/$transactionId/contract', {
        'transactionId': transactionId,
        'availability': 'IN_PREPARATION',
      });
      await open(tester);

      expect(find.text('Contrato en elaboración'), findsOneWidget);
      expect(find.text('Leer contrato PDF'), findsNothing);
      expect(find.text('Leer y dar conformidad'), findsNothing);
    });

    testWidgets('the agreement reads a fresh link of the contract and registers its time (US-22)', (tester) async {
      var acknowledged = false;
      backend
        ..onRequest(
          'GET',
          'reservations/$transactionId/contract',
          (_) => json(issuedContract(acknowledgedAt: acknowledged ? '2026-11-28T15:30:00Z' : null)),
        )
        ..onRequest('POST', 'contracts/41/acknowledgment', (_) {
          acknowledged = true;
          return json({'contractId': 41, 'acknowledgedAt': '2026-11-28T15:30:00Z'});
        });
      final drawn = <String>[];
      await open(tester, drawn: drawn);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'));
      await tester.pumpAndSettle();
      expect(find.byType(ContractReadingPage), findsOneWidget);
      expect(drawn, ['https://files.test/contracts/41.pdf?signature=abc']);
      await tester.drag(find.byType(ListView), const Offset(0, -10000));
      await tester.pumpAndSettle();
      await tester.tap(agreement());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar conformidad'));
      await tester.pumpAndSettle();

      expect(backend.sent('POST', 'contracts/41/acknowledgment'), [null]);
      expect(find.byType(ContractReadingPage), findsNothing);
      expect(find.text('Conformidad registrada.'), findsOneWidget);
      expect(find.textContaining('Conformidad registrada el'), findsOneWidget);
      expect(find.text('Leer y dar conformidad'), findsNothing);
    });

    testWidgets('leaving the contract unread registers nothing', (tester) async {
      backend.on('GET', 'reservations/$transactionId/contract', issuedContract());
      await open(tester);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Leer y dar conformidad'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(backend.sent('POST', 'contracts/41/acknowledgment'), isEmpty);
      expect(find.text('Conformidad registrada.'), findsNothing);
    });
  });
}
