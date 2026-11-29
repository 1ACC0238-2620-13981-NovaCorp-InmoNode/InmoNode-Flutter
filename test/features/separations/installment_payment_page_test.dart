import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/installment_payment_page.dart';

import 'fake_buyer_backend.dart';

const route = 'account-statements/3/installments/2/payment-intents';

/// `InstallmentPaymentIntentResource`, as the Web Services answer it (US-55).
Map<String, dynamic> intent(String status) => {
  'id': 'pi-1',
  'status': status,
  'amount': 2121.5,
  'currency': 'PEN',
  'clientSecret': 'pi_secret_test',
  'failureReason': null,
};

/// Stands for the gateway's form: one button that pays, as the Payment Sheet or the Payment Element do.
Widget gatewayForm(String secret, Future<void> Function() confirmed) =>
    OutlinedButton(onPressed: confirmed, child: const Text('Pagar en la pasarela'));

void main() {
  late FakeBuyerBackend backend;
  late List<String> answers;

  setUp(() {
    backend = FakeBuyerBackend()..on('POST', route, intent('OPEN'), 201);
    // The gateway's notification arrives after the readings the test leaves OPEN.
    answers = [];
    backend.onRequest('GET', '$route/pi-1', (_) => json(intent(answers.isEmpty ? 'SUCCEEDED' : answers.removeAt(0))));
  });

  Future<void> open(WidgetTester tester, {int checks = 15}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: InstallmentPaymentPage(
          api: backend.api,
          statementId: 3,
          number: 2,
          form: gatewayForm,
          confirmationInterval: const Duration(seconds: 1),
          confirmationChecks: checks,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  int readings() => backend.requests.where((request) => request.method == 'GET').length;

  testWidgets('before paying, the page offers only the gateway form', (tester) async {
    await open(tester);

    expect(find.text('S/ 2,121.50'), findsOneWidget);
    expect(find.text('Pendiente de pago'), findsOneWidget);
    expect(find.text('Pagar en la pasarela'), findsOneWidget);
    expect(find.text('Consultar confirmación del pago'), findsNothing);
    expect(readings(), 0);
  });

  testWidgets('after paying, the page waits for the confirmation itself and shows the installment paid (US-55)', (
    tester,
  ) async {
    answers = ['OPEN', 'OPEN'];
    await open(tester);

    await tester.tap(find.text('Pagar en la pasarela'));
    await tester.pump();
    await tester.pump();

    // The form is not offered again while the gateway's notification is on its way.
    expect(find.text('Confirmando el pago con la pasarela…'), findsOneWidget);
    expect(find.text('Pagar en la pasarela'), findsNothing);
    expect(find.text('Consultar confirmación del pago'), findsNothing);

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(readings(), 3);
    expect(find.text('Pago acreditado'), findsOneWidget);
    expect(find.text('Tu cuota quedó pagada y ya figura en tu estado de cuenta.'), findsOneWidget);
    expect(find.text('Volver al estado de cuenta'), findsOneWidget);
    expect(find.text('Confirmando el pago con la pasarela…'), findsNothing);
    expect(find.text('Consultar confirmación del pago'), findsNothing);
    expect(find.text('Pagar en la pasarela'), findsNothing);
  });

  testWidgets('a late confirmation can be asked for again, and the button leaves once it arrives', (tester) async {
    answers = ['OPEN', 'OPEN'];
    await open(tester, checks: 2);

    await tester.tap(find.text('Pagar en la pasarela'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(readings(), 2);
    expect(find.text('Esperando la confirmación del pago'), findsOneWidget);
    expect(find.text('Consultar confirmación del pago'), findsOneWidget);
    expect(find.text('Pagar en la pasarela'), findsNothing);

    await tester.tap(find.text('Consultar confirmación del pago'));
    await tester.pumpAndSettle();

    expect(find.text('Pago acreditado'), findsOneWidget);
    expect(find.text('Consultar confirmación del pago'), findsNothing);
  });

  testWidgets('a payment that no longer applies says so and leads back to the statement', (tester) async {
    answers = ['UNAPPLIED'];
    await open(tester);

    await tester.tap(find.text('Pagar en la pasarela'));
    await tester.pumpAndSettle();

    expect(find.text('Cobrado sin aplicar: finanzas lo reembolsará'), findsOneWidget);
    expect(find.text('Tu cuota quedó pagada y ya figura en tu estado de cuenta.'), findsNothing);
    expect(find.text('Volver al estado de cuenta'), findsOneWidget);
    expect(find.text('Consultar confirmación del pago'), findsNothing);
  });
}
