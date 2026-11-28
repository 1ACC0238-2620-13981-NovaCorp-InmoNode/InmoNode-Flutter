import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_assets_page.dart';
import 'package:inmonode/features/separations/presentation/quotation_actions.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

import '../quotations/quotation_fakes.dart';
import 'fake_buyer_backend.dart';

const transactionId = 'tx-1';

Map<String, dynamic> reservation(String status, List<Map<String, dynamic>> evidences) => {
  'transactionId': transactionId,
  'status': status,
  'initialAmount': 4500,
  'currency': 'PEN',
  'waitingUntil': status == 'REJECTED' ? '2026-11-28T16:00:00Z' : null,
  'evidences': evidences,
  'totalCount': evidences.length,
};

Map<String, dynamic> evidence(String status, {String? reason, String? downloadUrl}) => {
  'id': 'ev-$status',
  'amount': 4500,
  'currency': 'PEN',
  'operationCode': 'OP-1',
  'operationDate': '2026-11-27',
  'status': status,
  'rejectionReason': reason,
  'downloadUrl': downloadUrl,
  'late': false,
};

Map<String, dynamic> statement({bool dueSoon = false, int overdue = 0}) => {
  'id': 3,
  'transactionId': transactionId,
  'projectId': 1,
  'projectName': 'Villa del Sol',
  'lotId': 9,
  'lotCode': 'A-02',
  'currency': 'PEN',
  'paidAmount': 12000,
  'balance': 62230.44,
  'progressPercentage': 16.2,
  'fullyPaid': false,
  'overdueInstallments': overdue,
  'nextInstallment': {'number': 1, 'dueDate': '2026-12-01', 'amountDue': 2100.5, 'status': 'PENDING'},
  'dueSoon': dueSoon,
};

void main() {
  late FakeBuyerBackend backend;

  setUp(() => backend = FakeBuyerBackend());
  tearDown(() => getIt.reset());

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  group('US-18 schedule in PDF', () {
    testWidgets('the schedule is asked as a PDF of the quotation, and a document that is not one is not saved', (
      tester,
    ) async {
      getIt.registerSingleton<BuyerApi>(backend.api);
      backend.on('GET', 'quotations/1/download', {'status': 'GENERATING'});
      await show(tester, Scaffold(body: QuotationActions(quotation: testQuotation())));

      await tester.tap(find.widgetWithText(OutlinedButton, 'Descargar cronograma en PDF'));
      await tester.pumpAndSettle();

      expect(backend.requests.single.url.path, endsWith('/quotations/1/download'));
      expect(find.text('El documento todavía no está disponible.'), findsOneWidget);
      expect(find.text('Cronograma guardado en PDF.'), findsNothing);
    });
  });

  group('US-24 due dates', () {
    Future<void> openPortfolio(WidgetTester tester, Map<String, dynamic> item) async {
      backend.on('GET', 'account-statements', {
        'totals': <Object>[],
        'statements': [item],
      });
      await show(tester, BuyerAssetsPage(api: backend.api));
    }

    testWidgets('an installment due within 5 days is highlighted on the home (Scenario 1)', (tester) async {
      await openPortfolio(tester, statement(dueSoon: true));

      expect(find.text('Tu próxima cuota vence pronto.'), findsOneWidget);
      expect(find.text('Próxima cuota: N.º 1 por S/ 2,100.50, vence el 01/12/2026'), findsOneWidget);
    });

    testWidgets('overdue installments are counted on the home (Scenario 2)', (tester) async {
      await openPortfolio(tester, statement(overdue: 2, dueSoon: true));

      expect(find.text('Tienes 2 cuotas vencidas.'), findsOneWidget);
      expect(find.text('Tu próxima cuota vence pronto.'), findsNothing, reason: 'the overdue ones come first');
    });

    testWidgets('an installment far from its due date raises no alert', (tester) async {
      await openPortfolio(tester, statement());

      expect(find.text('Tu próxima cuota vence pronto.'), findsNothing);
      expect(find.textContaining('vencida'), findsNothing);
    });
  });

  group('US-25 payment vouchers', () {
    Future<void> openReservation(WidgetTester tester, Map<String, dynamic> payments) async {
      backend
        ..on('GET', 'reservations/$transactionId/payment-evidences', payments)
        ..on('GET', 'reservations/$transactionId/contract', {'availability': 'NOT_AVAILABLE'});
      await show(tester, ReservationPage(api: backend.api, transactionId: transactionId));
    }

    testWidgets('an approved voucher is listed as "Aprobado" and can be opened (Scenario 1)', (tester) async {
      await openReservation(
        tester,
        reservation('VERIFIED', [evidence('APPROVED', downloadUrl: 'https://files.test/vouchers/1.png?signature=a')]),
      );

      expect(find.text('S/ 4,500.00 · Aprobado'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Abrir'), findsOneWidget);
      expect(find.text('Adjuntar otro comprobante'), findsNothing);
    });

    testWidgets('a rejected voucher shows the reason and offers a substitute, keeping the history (Scenario 2)', (
      tester,
    ) async {
      await openReservation(
        tester,
        reservation('REJECTED', [
          evidence('REJECTED', reason: 'El comprobante es ilegible.'),
          evidence('APPROVED', downloadUrl: 'https://files.test/vouchers/0.png?signature=a'),
        ]),
      );

      expect(find.text('Comprobante rechazado'), findsOneWidget);
      expect(find.text('S/ 4,500.00 · Rechazado'), findsOneWidget);
      expect(find.textContaining('Motivo del rechazo: El comprobante es ilegible.'), findsOneWidget);
      expect(find.text('S/ 4,500.00 · Aprobado'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Adjuntar otro comprobante'), findsOneWidget);
    });
  });

  group('US-28 co-owner', () {
    testWidgets('a co-owner needs a valid DNI before it is sent for the contract (Scenario 1)', (tester) async {
      backend
        ..on('GET', 'reservations/$transactionId/payment-evidences', reservation('VERIFIED', const []))
        ..on('GET', 'reservations/$transactionId/contract', {'availability': 'IN_PREPARATION'})
        ..on('POST', 'reservations/$transactionId/co-owner', {
          'fullName': 'Ana Quispe',
          'documentType': 'DNI',
          'documentNumber': '45678912',
        });
      await show(tester, ReservationPage(api: backend.api, transactionId: transactionId));

      await tester.tap(find.widgetWithText(OutlinedButton, 'Designar co-propietario'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Nombre completo'), 'Ana Quispe');
      await tester.enterText(find.widgetWithText(TextFormField, 'DNI (8 dígitos)'), '4567');
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Ingresa un DNI válido.'), findsOneWidget);
      expect(backend.sent('POST', 'reservations/$transactionId/co-owner'), isEmpty);

      await tester.enterText(find.widgetWithText(TextFormField, 'DNI (8 dígitos)'), '45678912');
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(backend.sent('POST', 'reservations/$transactionId/co-owner'), [
        {'fullName': 'Ana Quispe', 'documentType': 'DNI', 'documentNumber': '45678912'},
      ]);
      expect(find.text('Co-propietario: Ana Quispe (DNI 45678912)'), findsOneWidget);
    });
  });
}
