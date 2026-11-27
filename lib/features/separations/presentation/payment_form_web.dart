import 'package:flutter/material.dart';
import 'package:flutter_stripe_web/flutter_stripe_web.dart';
import 'package:inmonode/core/widgets/document_actions.dart';

/// Stripe's Payment Element on Web. [confirmed] asks the backend how the charge went, since only the
/// gateway's notification credits the installment.
Widget paymentForm(String secret, Future<void> Function() confirmed) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    PaymentElement(clientSecret: secret, onCardChanged: (_) {}),
    const SizedBox(height: 12),
    AsyncAction(
      label: 'Confirmar pago',
      action: () async {
        try {
          await WebStripe.instance.confirmPaymentElement(
            ConfirmPaymentElementOptions(
              confirmParams: ConfirmPaymentParams(
                return_url: Uri.base.replace(query: '').toString(),
              ),
              redirect: PaymentConfirmationRedirect.ifRequired,
            ),
          );
        } catch (_) {
          throw const FormatException(
            'El pago no se completó. Revisa los datos de la tarjeta e inténtalo de nuevo.',
          );
        }
        await confirmed();
        return true;
      },
    ),
  ],
);
