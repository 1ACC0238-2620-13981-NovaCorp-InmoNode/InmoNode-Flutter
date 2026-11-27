import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:inmonode/core/widgets/document_actions.dart';

Widget paymentForm(String secret, Future<void> Function() confirmed) =>
    AsyncAction(
      label: 'Pagar con Stripe',
      action: () async {
        await Stripe.instance.initPaymentSheet(
          paymentSheetParameters: SetupPaymentSheetParameters(
            paymentIntentClientSecret: secret,
            merchantDisplayName: 'InmoNode',
          ),
        );
        await Stripe.instance.presentPaymentSheet();
        await confirmed();
      },
    );
