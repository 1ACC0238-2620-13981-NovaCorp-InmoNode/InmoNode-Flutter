import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:inmonode/core/widgets/document_actions.dart';

/// Stripe's Payment Sheet on Android and iOS. Closing the sheet is not an error; [confirmed] asks the backend how
/// the charge went, since only the gateway's notification credits the installment.
Widget paymentForm(String secret, Future<void> Function() confirmed) => Align(
  alignment: Alignment.centerLeft,
  child: AsyncAction(
    label: 'Pagar con Stripe',
    action: () async {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: secret,
          merchantDisplayName: 'InmoNode',
          // iOS only: brings the buyer back after a bank's page in the browser. Its scheme is Stripe.urlScheme
          // and the URL type of ios/Runner/Info.plist.
          returnURL: 'inmonode://stripe-redirect',
        ),
      );
      try {
        await Stripe.instance.presentPaymentSheet();
      } on StripeException catch (e) {
        if (e.error.code == FailureCode.Canceled) return false;
        throw FormatException(
          e.error.localizedMessage ??
              'El pago no se completó. Inténtalo de nuevo.',
        );
      }
      await confirmed();
      return true;
    },
  ),
);
