import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/iam/presentation/session_view_model.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/infrastructure/recent_separations.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';
import 'package:inmonode/features/separations/presentation/installment_payment_page.dart';
import 'package:inmonode/features/separations/presentation/payment_progress_ring.dart';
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

  /// The transaction of the lot whose figures replace the portfolio's (US-27, Scenario 2); null for all.
  String? selectedLot;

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
          tooltip: 'Actualizar',
          onPressed: () => setState(reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<dynamic>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LoadFailure(
            message: actionError(snapshot.error!),
            onRetry: () => setState(reload),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final value = snapshot.data as Map<String, dynamic>;
        final statements = value['statements'] as List<dynamic>;
        // A lot that left the list after a reload shows the whole portfolio again.
        final selected = statements.firstWhere(
          (item) => item['transactionId'] == selectedLot,
          orElse: () => null,
        ) as Map<String, dynamic>?;
        return ReadingList(
          children: [
            FutureBuilder<List<RecentSeparation>>(
              future: recent,
              builder: (context, snapshot) => _RecentSeparations(
                api: widget.api,
                // Once its contract opens an account statement, the lot is listed below.
                separations: [
                  for (final separation
                      in snapshot.data ?? <RecentSeparation>[])
                    if (!statements.any(
                      (item) =>
                          item['transactionId'] == separation.transactionId,
                    ))
                      separation,
                ],
              ),
            ),
            if (selected == null)
              for (final total in value['totals'] as List<dynamic>) ...[
                _TotalsCard(total: total as Map<String, dynamic>),
                const SizedBox(height: 16),
              ]
            else ...[
              _LotFiguresCard(
                item: selected,
                onShowAll: () => setState(() => selectedLot = null),
              ),
              const SizedBox(height: 16),
            ],
            if (statements.isEmpty)
              const Text(
                'Aún no tienes estados de cuenta. Aparecerán cuando se emita el contrato de tu lote.',
              )
            else if (selected == null && statements.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Toca un lote para ver solo sus cifras.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            for (final item in statements)
              if (selected == null || item == selected) ...[
                _StatementCard(
                  api: widget.api,
                  item: item as Map<String, dynamic>,
                  onSelected: selected == null && statements.length > 1
                      ? () => setState(
                          () => selectedLot = item['transactionId'] as String,
                        )
                      : null,
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    ),
  );
}

num? _number(Object? value) => value is num ? value : num.tryParse('$value');

/// Saves the no-debt certificate of a lot paid in full (US-26). While anything is owed it is not requested: the
/// buyer reads the exact amount missing instead, late fees included.
Future<bool> requestNoDebtCertificate(
  BuyerApi api,
  Map<String, dynamic> item,
) async {
  if (item['fullyPaid'] != true) {
    throw FormatException(
      owedForCertificate(item['balance'], item['currency']),
    );
  }
  try {
    return await savePdf(
      api,
      'account-statements/${item['id']}/no-debt-certificate',
      'certificado-${item['id']}',
    );
  } on ApiException catch (e) {
    // Paid off on this screen but not on the server anymore, e.g. a late fee: its details name the balance.
    final owed = RegExp(r'owes exactly ([\d.]+) ([A-Z]{3})')
        .firstMatch(e.details ?? '');
    if (e.code != 'BUSINESS_RULE_VIOLATION' || owed == null) rethrow;
    throw FormatException(owedForCertificate(owed[1], owed[2]));
  }
}

String owedForCertificate(Object? balance, Object? currency) =>
    'Te falta pagar ${BuyerLabels.money(balance, currency)}, moras incluidas, '
    'para obtener el certificado de no adeudo.';

/// Separations made from this device that have no account statement yet.
class _RecentSeparations extends StatelessWidget {
  final BuyerApi api;
  final List<RecentSeparation> separations;
  const _RecentSeparations({required this.api, required this.separations});

  @override
  Widget build(BuildContext context) {
    if (separations.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Separaciones en curso',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, separation) in separations.indexed) ...[
                if (index > 0) const Divider(height: 1),
                ListTile(
                  title: Text(
                    separation.lotCode == null
                        ? 'Separación'
                        : 'Lote ${separation.lotCode}',
                  ),
                  subtitle: Text(
                    separation.requestedAt == null
                        ? 'Toca para ver su estado y adjuntar el comprobante.'
                        : 'Solicitada el ${Formats.dateTime(separation.requestedAt!)}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ReservationPage(
                        api: api,
                        transactionId: separation.transactionId,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// What the buyer invested and still owes in one currency.
class _TotalsCard extends StatelessWidget {
  final Map<String, dynamic> total;
  const _TotalsCard({required this.total});

  @override
  Widget build(BuildContext context) {
    final currency = total['currency'];
    final lots = total['lots'];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 24,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PaymentProgressRing(
              percentage: _number(total['progressPercentage']) ?? 0,
              size: 96,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lots == 1 ? 'Tu lote' : 'Tus $lots lotes',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 32,
                  runSpacing: 8,
                  children: [
                    _Figure(
                      label: 'Invertido',
                      value: BuyerLabels.money(total['invested'], currency),
                    ),
                    _Figure(
                      label: 'Saldo pendiente',
                      value: BuyerLabels.money(total['debt'], currency),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String label;
  final String value;
  const _Figure({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        Text(value, style: theme.textTheme.titleMedium),
      ],
    );
  }
}

/// The figures of one lot in place of the portfolio's (US-27, Scenario 2).
class _LotFiguresCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onShowAll;
  const _LotFiguresCard({required this.item, required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    final currency = item['currency'];
    final settled = item['fullyPaid'] == true;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 24,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PaymentProgressRing(
                  percentage: settled
                      ? 100
                      : _number(item['progressPercentage']) ?? 0,
                  size: 96,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Solo el lote ${item['lotCode']} de ${item['projectName']}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 32,
                      runSpacing: 8,
                      children: [
                        _Figure(
                          label: 'Invertido',
                          value: BuyerLabels.money(
                            item['paidAmount'],
                            currency,
                          ),
                        ),
                        _Figure(
                          label: 'Saldo pendiente',
                          value: BuyerLabels.money(item['balance'], currency),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onShowAll,
              icon: const Icon(Icons.close),
              label: const Text('Ver todos mis lotes'),
            ),
          ],
        ),
      ),
    );
  }
}

/// The account statement of one lot, with its next installment and its documents. While the portfolio shows
/// every lot, tapping it shows only that lot's figures.
class _StatementCard extends StatelessWidget {
  final BuyerApi api;
  final Map<String, dynamic> item;
  final VoidCallback? onSelected;
  const _StatementCard({
    required this.api,
    required this.item,
    this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = item['currency'];
    final next = item['nextInstallment'] as Map<String, dynamic>?;
    final overdue = item['overdueInstallments'] as int? ?? 0;
    final transactionId = item['transactionId'] as String;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item['projectName']} · Lote ${item['lotCode']}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Saldo ${BuyerLabels.money(item['balance'], currency)} · '
                'Avance ${BuyerLabels.percent(item['progressPercentage'])}',
              ),
              if (item['fullyPaid'] == true) ...[
                const SizedBox(height: 4),
                const SettledLabel(),
              ] else if (next != null)
                Text(
                  'Próxima cuota: N.º ${next['number']} por '
                  '${BuyerLabels.money(next['amountDue'], currency)}, '
                  'vence el ${BuyerLabels.date(next['dueDate'])}',
                ),
              if (overdue > 0)
                Text(
                  overdue == 1
                      ? 'Tienes 1 cuota vencida.'
                      : 'Tienes $overdue cuotas vencidas.',
                  style: TextStyle(color: theme.colorScheme.error),
                )
              else if (item['dueSoon'] == true)
                Text(
                  'Tu próxima cuota vence pronto.',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ReservationPage(
                          api: api,
                          transactionId: transactionId,
                        ),
                      ),
                    ),
                    child: const Text('Contrato y comprobantes'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => AccountStatementPage(
                          api: api,
                          transactionId: transactionId,
                        ),
                      ),
                    ),
                    child: const Text('Ver cuotas'),
                  ),
                  AsyncAction(
                    label: 'Certificado de no adeudo',
                    doneMessage: 'Certificado guardado en PDF.',
                    action: () => requestNoDebtCertificate(api, item),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The installments of one lot; those not paid open the online payment.
class AccountStatementPage extends StatefulWidget {
  final BuyerApi api;
  final String transactionId;
  const AccountStatementPage({
    super.key,
    required this.api,
    required this.transactionId,
  });

  @override
  State<AccountStatementPage> createState() => _AccountStatementPageState();
}

class _AccountStatementPageState extends State<AccountStatementPage> {
  late Future<dynamic> data;

  void reload() {
    data = widget.api.get(
      'reservations/${widget.transactionId}/account-statement',
    );
  }

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> pay(int statementId, int number) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => InstallmentPaymentPage(
          api: widget.api,
          statementId: statementId,
          number: number,
        ),
      ),
    );
    if (mounted) setState(reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Estado de cuenta'),
      actions: [
        IconButton(
          tooltip: 'Actualizar',
          onPressed: () => setState(reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<dynamic>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LoadFailure(
            message: actionError(snapshot.error!),
            onRetry: () => setState(reload),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final statement = snapshot.data as Map<String, dynamic>;
        final currency = statement['currency'];
        final installments = statement['installments'] as List<dynamic>;
        final settled = statement['fullyPaid'] == true;
        return ReadingList(
          children: [
            Wrap(
              spacing: 32,
              runSpacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PaymentProgressRing(
                  percentage: settled
                      ? 100
                      : _number(statement['progressPercentage']) ?? 0,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (settled) ...[
                      const SettledLabel(),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 32,
                      runSpacing: 8,
                      children: [
                        _Figure(
                          label: 'Pagado',
                          value: BuyerLabels.money(
                            statement['paidAmount'],
                            currency,
                          ),
                        ),
                        _Figure(
                          label: 'Saldo pendiente',
                          value: BuyerLabels.money(
                            statement['balance'],
                            currency,
                          ),
                        ),
                        _Figure(
                          label: 'Total',
                          value: BuyerLabels.money(
                            statement['totalAmount'],
                            currency,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            if (settled) ...[
              const SizedBox(height: 12),
              const Text(
                'Pagaste todas las cuotas: tu estado de cuenta está liquidado.',
              ),
            ],
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (index, installment) in installments.indexed) ...[
                    if (index > 0) const Divider(height: 1),
                    _InstallmentTile(
                      installment: installment as Map<String, dynamic>,
                      currency: currency,
                      onPay: () => pay(
                        statement['id'] as int,
                        installment['number'] as int,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Cada cuota se paga completa. Una cuota vencida suma su mora.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    ),
  );
}

class _InstallmentTile extends StatelessWidget {
  final Map<String, dynamic> installment;
  final Object? currency;
  final VoidCallback onPay;
  const _InstallmentTile({
    required this.installment,
    required this.currency,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final status = installment['status'];
    final penalty = _number(installment['penalty']) ?? 0;
    final paidAt = installment['paidAt'];
    final details = [
      'Vence el ${BuyerLabels.date(installment['dueDate'])}',
      // The payment date goes with the status, so the row keeps its width for the amount.
      status == 'PAID' && paidAt != null
          ? 'Pagada el ${BuyerLabels.dateTime(paidAt)}'
          : BuyerLabels.installmentStatus(status),
      if (penalty > 0) 'Mora ${BuyerLabels.money(penalty, currency)}',
    ].join(' · ');
    // A non-breaking space keeps "S/" with its amount when the row wraps next to the payment action.
    final amount = BuyerLabels.money(installment['amount'], currency).replaceAll(' ', String.fromCharCode(0x00A0));
    return ListTile(
      title: Text('Cuota ${installment['number']} · $amount'),
      subtitle: Text(
        details,
        style: status == 'OVERDUE'
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      trailing: status == 'PAID'
          ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary)
          : TextButton(
              onPressed: onPay,
              child: Text(
                'Pagar ${BuyerLabels.money(installment['amountDue'], currency)}',
              ),
            ),
    );
  }
}
