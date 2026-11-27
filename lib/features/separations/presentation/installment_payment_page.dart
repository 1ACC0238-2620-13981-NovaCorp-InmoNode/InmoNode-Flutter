import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:uuid/uuid.dart';

import 'payment_form_native.dart'
    if (dart.library.js_interop) 'payment_form_web.dart';

class InstallmentPaymentPage extends StatefulWidget {
  final BuyerApi api;
  final int statementId;
  final int number;
  const InstallmentPaymentPage({
    super.key,
    required this.api,
    required this.statementId,
    required this.number,
  });
  @override
  State<InstallmentPaymentPage> createState() => _InstallmentPaymentPageState();
}

class _InstallmentPaymentPageState extends State<InstallmentPaymentPage> {
  final attempt = const Uuid().v4();
  late Future<dynamic> intent;
  Map<String, dynamic>? status;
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Pagar cuota ${widget.number}')),
    body: FutureBuilder<dynamic>(
      future: intent,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(actionError(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final payment = snapshot.data as Map<String, dynamic>;
        final current = status ?? payment;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('${payment['currency']} ${payment['amount']}'),
            Text('Estado confirmado por el servidor: ${current['status']}'),
            if (current['failureReason'] != null)
              Text('${current['failureReason']}'),
            if (current['status'] == 'OPEN' && payment['clientSecret'] != null)
              paymentForm(
                payment['clientSecret'] as String,
                () => refresh(payment),
              ),
            AsyncAction(
              label: 'Consultar confirmación del pago',
              action: () async {
                await refresh(payment);
                return true;
              },
            ),
          ],
        );
      },
    ),
  );
}
