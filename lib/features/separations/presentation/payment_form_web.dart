import 'package:flutter/material.dart';
import 'package:flutter_stripe_web/flutter_stripe_web.dart';
import 'package:inmonode/core/widgets/document_actions.dart';

Widget paymentForm(String secret, Future<void> Function() confirmed) => Column(
  children: [
    PaymentElement(clientSecret: secret, onCardChanged: (_) {}),
    AsyncAction(
      label: 'Confirmar pago',
      action: () async {
        await WebStripe.instance.confirmPaymentElement(
          ConfirmPaymentElementOptions(
            confirmParams: ConfirmPaymentParams(
              return_url: Uri.base.replace(query: '').toString(),
            ),
            redirect: PaymentConfirmationRedirect.ifRequired,
          ),
        );
        await confirmed();
      },
    ),
  ],
);
