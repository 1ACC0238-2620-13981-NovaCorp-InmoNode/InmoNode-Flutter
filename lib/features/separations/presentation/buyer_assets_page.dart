import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/infrastructure/recent_separations.dart';
import 'package:inmonode/features/separations/presentation/installment_payment_page.dart';
import 'package:inmonode/features/separations/presentation/reservation_page.dart';

class BuyerAssetsPage extends StatefulWidget {
  final BuyerApi api;
  const BuyerAssetsPage({super.key, required this.api});
  @override
  State<BuyerAssetsPage> createState() => _BuyerAssetsPageState();
}

class _BuyerAssetsPageState extends State<BuyerAssetsPage> {
  BuyerActivity? activity;
  late Future<List<RecentSeparation>> recent;
  late Future<dynamic> data;

  Future<List<RecentSeparation>> loadRecent() =>
      getIt.isRegistered<SessionViewModel>() &&
          getIt<SessionViewModel>().session != null
      ? RecentSeparations(getIt<SessionViewModel>().session!.userId).read()
      : Future.value([]);

  /// This page stays alive in the navigation: it reads again when asked or when the buyer acts.
  void reload() {
    data = widget.api.get('account-statements');
    recent = loadRecent();
  }

  void changed() {
    if (mounted) setState(reload);
  }

  @override
  void initState() {
    super.initState();
    reload();
    if (getIt.isRegistered<BuyerActivity>()) {
      activity = getIt<BuyerActivity>()..addListener(changed);
    }
  }

  @override
  void dispose() {
    activity?.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mis lotes'),
      actions: [
        IconButton(
          onPressed: () => setState(reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<dynamic>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(actionError(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final value = snapshot.data as Map<String, dynamic>;
        final statements = value['statements'] as List<dynamic>;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            FutureBuilder<List<RecentSeparation>>(
              future: recent,
              builder: (context, snapshot) => Column(
                children: [
                  // Once its contract opens an account statement, the lot is listed below.
                  for (final separation
                      in snapshot.data ?? <RecentSeparation>[])
                    if (!statements.any(
                      (item) =>
                          item['transactionId'] == separation.transactionId,
                    ))
                      ListTile(
                        title: Text(
                          separation.lotCode == null
                              ? 'Separación reciente'
                              : 'Separación del lote ${separation.lotCode}',
                        ),
                        subtitle: Text(separation.transactionId),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => ReservationPage(
                              api: widget.api,
                              transactionId: separation.transactionId,
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            for (final total in value['totals'] as List<dynamic>)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  '${total['currency']} · Invertido ${total['invested']} · Saldo ${total['debt']}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            if (statements.isEmpty)
              const Text(
                'Aún no tienes estados de cuenta. Aparecerán cuando se emita el contrato.',
              ),
            for (final item in statements)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item['projectName']} · ${item['lotCode']}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Saldo ${item['currency']} ${item['balance']} · Avance ${item['progressPercentage']} %',
                      ),
                      if (item['dueSoon'] == true)
                        Text(
                          'Cuota próxima o vencida: ${item['nextInstallment']?['dueDate']}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      Wrap(
                        spacing: 12,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => ReservationPage(
                                  api: widget.api,
                                  transactionId:
                                      item['transactionId'] as String,
                                ),
                              ),
                            ),
                            child: const Text('Contrato y recibos'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => AccountStatementPage(
                                  api: widget.api,
                                  transactionId:
                                      item['transactionId'] as String,
                                ),
                              ),
                            ),
                            child: const Text('Ver cuotas'),
                          ),
                          if (item['fullyPaid'] == true)
                            AsyncAction(
                              label: 'Certificado de no adeudo',
                              action: () => savePdf(
                                widget.api,
                                'account-statements/${item['id']}/no-debt-certificate',
                                'certificado-${item['id']}',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class AccountStatementPage extends StatelessWidget {
  final BuyerApi api;
  final String transactionId;
  const AccountStatementPage({
    super.key,
    required this.api,
    required this.transactionId,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Estado de cuenta')),
    body: FutureBuilder<dynamic>(
      future: api.get('reservations/$transactionId/account-statement'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(actionError(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final statement = snapshot.data as Map<String, dynamic>;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Pagado: ${statement['paidAmount']} · Saldo: ${statement['balance']} ${statement['currency']}',
            ),
            for (final installment
                in statement['installments'] as List<dynamic>)
              ListTile(
                title: Text(
                  'Cuota ${installment['number']} · ${installment['status']}',
                ),
                subtitle: Text(
                  'Vence ${installment['dueDate']} · Mora ${installment['penalty']}',
                ),
                trailing: installment['status'] == 'PAID'
                    ? const Text('Pagada')
                    : TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => InstallmentPaymentPage(
                              api: api,
                              statementId: statement['id'] as int,
                              number: installment['number'] as int,
                            ),
                          ),
                        ),
                        child: Text(
                          'Pagar ${statement['currency']} ${installment['amountDue']}',
                        ),
                      ),
              ),
          ],
        );
      },
    ),
  );
}
