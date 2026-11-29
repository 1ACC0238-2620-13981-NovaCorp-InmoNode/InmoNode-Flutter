import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';
import 'package:uuid/uuid.dart';

import 'payment_form_native.dart'
    if (dart.library.js_interop) 'payment_form_web.dart';

/// The gateway's form for the payment with [secret]; [confirmed] runs once the gateway took the payment.
typedef PaymentFormBuilder = Widget Function(
  String secret,
  Future<void> Function() confirmed,
);

class InstallmentPaymentPage extends StatefulWidget {
  final BuyerApi api;
  final int statementId;
  final int number;
  final PaymentFormBuilder form;

  /// How often, and how many times, the page asks whether the gateway's notification arrived after paying.
  final Duration confirmationInterval;
  final int confirmationChecks;
  const InstallmentPaymentPage({
    super.key,
    required this.api,
    required this.statementId,
    required this.number,
    this.form = paymentForm,
    this.confirmationInterval = const Duration(seconds: 2),
    this.confirmationChecks = 15,
  });
  @override
  State<InstallmentPaymentPage> createState() => _InstallmentPaymentPageState();
}

class _InstallmentPaymentPageState extends State<InstallmentPaymentPage> {
  final attempt = const Uuid().v4();
  late Future<dynamic> intent;
  Map<String, dynamic>? status;

  /// The gateway took the payment, so its form is not offered again: the installment is not paid twice.
  bool paid = false;

  /// Asking the backend whether the gateway's notification arrived.
  bool confirming = false;

  String get route =>
      'account-statements/${widget.statementId}/installments/${widget.number}/payment-intents';
  @override
  void initState() {
    super.initState();
    intent = start();
  }

  Future<dynamic> start() async {
    final result = await widget.api.post(route, null, {
      'Idempotency-Key': attempt,
    }) as Map<String, dynamic>;
    if (result['publishableKey'] != null) {
      Stripe.publishableKey = result['publishableKey'] as String;
      // The scheme of the Payment Sheet's returnURL on iOS (payment_form_native.dart).
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        Stripe.urlScheme = 'inmonode';
      }
      await Stripe.instance.applySettings();
    }
    return result;
  }

  Future<void> refresh(Map<String, dynamic> payment) async {
    final result =
        await widget.api.get('$route/${payment['id']}') as Map<String, dynamic>;
    if (result['status'] == 'SUCCEEDED' &&
        getIt.isRegistered<BuyerActivity>()) {
      getIt<BuyerActivity>().changed();
    }
    if (mounted) setState(() => status = result);
  }

  /// The installment is credited when the gateway notifies the backend, a few seconds after the form closes:
  /// the page asks until it is, so the buyer does not have to.
  Future<void> awaitConfirmation(Map<String, dynamic> payment) async {
    setState(() {
      paid = true;
      confirming = true;
    });
    for (var check = 0; check < widget.confirmationChecks; check++) {
      if (check > 0) await Future<void>.delayed(widget.confirmationInterval);
      if (!mounted) return;
      try {
        await refresh(payment);
      } catch (_) {
        // A failed reading is retried with the next one.
      }
      final current = status?['status'];
      if (current != null && current != 'OPEN') break;
    }
    if (mounted) setState(() => confirming = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Pagar cuota ${widget.number}')),
    body: FutureBuilder<dynamic>(
      future: intent,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LoadFailure(
            message: actionError(snapshot.error!),
            onRetry: () => setState(() => intent = start()),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final payment = snapshot.data as Map<String, dynamic>;
        final current = status ?? payment;
        final state = current['status'];
        final open = state == 'OPEN';
        final credited = state == 'SUCCEEDED';
        final theme = Theme.of(context);
        return ReadingList(
          children: [
            Text(
              BuyerLabels.money(payment['amount'], payment['currency']),
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              'Incluye la mora, si la cuota está vencida.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (confirming)
              const Row(
                children: [
                  SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text('Confirmando el pago con la pasarela…')),
                ],
              )
            else
              Text(
                open && !paid
                    ? 'Pendiente de pago'
                    : BuyerLabels.paymentStatus(state),
                style: credited
                    ? theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      )
                    : null,
              ),
            if (current['failureReason'] != null && !credited)
              Text(
                'El último intento fue rechazado: ${current['failureReason']}',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (open && !paid && payment['clientSecret'] != null) ...[
              const SizedBox(height: 16),
              widget.form(
                payment['clientSecret'] as String,
                () => awaitConfirmation(payment),
              ),
            ],
            // The notification is late: the buyer can ask again, but not pay again.
            if (open && paid && !confirming) ...[
              const SizedBox(height: 8),
              Text(
                'La pasarela aún no confirma el pago. Suele tardar unos segundos: consúltalo de nuevo.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: AsyncAction(
                  label: 'Consultar confirmación del pago',
                  action: () async {
                    await refresh(payment);
                    return true;
                  },
                ),
              ),
            ],
            if (!open) ...[
              if (credited)
                const Text(
                  'Tu cuota quedó pagada y ya figura en tu estado de cuenta.',
                ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Volver al estado de cuenta'),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}
