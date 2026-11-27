import 'package:flutter/material.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';

class VerificationsPage extends StatefulWidget {
  final BuyerApi api;

  /// Called once a voucher is approved: its reservation can get its contract now.
  final VoidCallback? onApproved;

  /// Opens a file of the queue in the browser or the device's viewer.
  final Future<bool> Function(String url) openLink;

  const VerificationsPage({
    super.key,
    required this.api,
    this.onApproved,
    this.openLink = openDocument,
  });
  @override
  State<VerificationsPage> createState() => _VerificationsPageState();
}

class _VerificationsPageState extends State<VerificationsPage> {
  int page = 1;
  late Future<dynamic> data;
  @override
  void initState() {
    super.initState();
    reload();
  }

  String get pagePath => 'verifications/pending?page=$page&limit=20';

  void reload() {
    data = widget.api.get(pagePath);
  }

  Future<bool> decide(dynamic item, bool approve) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _DecisionDialog(approve: approve),
    );
    if (text == null) return false;
    await widget.api.post(
      'verifications/${item['evidenceId']}/${approve ? 'approve' : 'reject'}',
      {approve ? 'note' : 'reason': text},
    );
    if (approve) widget.onApproved?.call();
    if (mounted) setState(reload);
    return true;
  }

  /// Opens the voucher or the identity document of [item], named by its [field]. Their links last 10
  /// minutes, so an expired one is read again from the queue first.
  Future<bool> openFile(Map<String, dynamic> item, String field) async {
    var current = item;
    if (_expired(item['${field}ExpiresAt'])) {
      final fresh = await widget.api.get(pagePath);
      if (mounted) {
        setState(() {
          data = Future.value(fresh);
        });
      }
      final items = fresh is List ? fresh : fresh['items'] as List<dynamic>;
      final same = items.cast<Map<String, dynamic>>().where(
        (other) => other['evidenceId'] == item['evidenceId'],
      );
      if (same.isEmpty) {
        throw const FormatException('Este comprobante ya fue decidido.');
      }
      current = same.first;
    }
    final url = current[field] as String?;
    if (url == null) {
      throw const FormatException('El archivo ya no está disponible.');
    }
    return widget.openLink(url);
  }

  /// Whether a link expires within the next 30 seconds, the time to open it.
  static bool _expired(Object? expiresAt) {
    final moment = expiresAt is String ? DateTime.tryParse(expiresAt) : null;
    return moment != null &&
        DateTime.now().isAfter(moment.subtract(const Duration(seconds: 30)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Verificación de comprobantes'),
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
        final result = snapshot.data;
        final items = result is List
            ? result
            : result['items'] as List<dynamic>;
        final totalCount = result is Map
            ? (result['totalCount'] as num?)?.toInt() ?? items.length
            : items.length;
        return ReadingList(
          children: [
            Text(
              totalCount == 1
                  ? '1 comprobante pendiente'
                  : '$totalCount comprobantes pendientes',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Text('No hay comprobantes pendientes en esta página.'),
            for (final item in items) ...[
              _PendingCard(
                item: item as Map<String, dynamic>,
                onDecide: (approve) => decide(item, approve),
                onOpen: (field) => openFile(item, field),
              ),
              const SizedBox(height: 12),
            ],
            if (page > 1 || totalCount > page * 20)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: page == 1
                        ? null
                        : () => setState(() {
                            page--;
                            reload();
                          }),
                    child: const Text('Anterior'),
                  ),
                  Text('Página $page'),
                  TextButton(
                    onPressed: totalCount <= page * 20
                        ? null
                        : () => setState(() {
                            page++;
                            reload();
                          }),
                    child: const Text('Siguiente'),
                  ),
                ],
              ),
          ],
        );
      },
    ),
  );
}

/// One evidence of the queue: what was paid against what the reservation asks for.
class _PendingCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final Future<bool> Function(bool approve) onDecide;

  /// Opens the file whose link is in [field] of [item].
  final Future<bool> Function(String field) onOpen;
  const _PendingCard({
    required this.item,
    required this.onDecide,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = item['currency'];
    final amount = num.tryParse('${item['amount']}');
    final initial = num.tryParse('${item['initialAmount']}');
    final late = item['late'] == true;
    final details = [
      'Operación ${item['operationCode']} del ${BuyerLabels.date(item['operationDate'])}',
      'Inicial de la separación: ${BuyerLabels.money(item['initialAmount'], currency)}',
      'Recibido el ${BuyerLabels.dateTime(item['submittedAt'])} · '
          '${item['channel'] == 'FIELD' ? 'Agente de campo' : 'Portal web'}',
      if (item['manuallyCorrected'] == true)
        'El agente corrigió los datos que leyó el OCR.',
      if (item['discountAmount'] != null)
        'Descuento acordado: ${BuyerLabels.money(item['discountAmount'], currency)}',
      if (item['bonus'] != null) 'Bono: ${item['bonus']}',
      if (item['negotiationNotes'] != null)
        'Notas de la negociación: ${item['negotiationNotes']}',
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lote ${item['lotCode']} · ${BuyerLabels.money(item['amount'], currency)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            for (final line in details) Text(line),
            if (amount != null && initial != null && amount < initial)
              Text(
                'El monto es menor que la inicial.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (late)
              Text(
                'Llegó fuera de plazo: solo puede rechazarse.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (item['identityDocumentPending'] == true)
              Text(
                'Documento de identidad pendiente.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                // The file first: finance compares it with the data read from it before deciding.
                if (item['voucherFileUrl'] != null)
                  AsyncAction(
                    label: 'Ver comprobante',
                    action: () => onOpen('voucherFileUrl'),
                  ),
                if (item['identityDocumentUrl'] != null)
                  AsyncAction(
                    label: 'Ver documento de identidad',
                    action: () => onOpen('identityDocumentUrl'),
                  ),
                if (!late)
                  AsyncAction(
                    label: 'Aprobar',
                    doneMessage:
                        'Comprobante aprobado. El lote queda reservado.',
                    action: () => onDecide(true),
                  ),
                AsyncAction(
                  label: 'Rechazar',
                  doneMessage:
                      'Comprobante rechazado. El comprador verá el motivo.',
                  action: () => onDecide(false),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the rejection's reason, or an optional note to approve. Answers null when cancelled; it owns
/// its field, so the field lives until its closing animation ends.
class _DecisionDialog extends StatefulWidget {
  final bool approve;
  const _DecisionDialog({required this.approve});

  @override
  State<_DecisionDialog> createState() => _DecisionDialogState();
}

class _DecisionDialogState extends State<_DecisionDialog> {
  final form = GlobalKey<FormState>();
  final text = TextEditingController();

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final approve = widget.approve;
    return AlertDialog(
      title: Text(approve ? 'Aprobar comprobante' : 'Rechazar comprobante'),
      content: Form(
        key: form,
        child: TextFormField(
          controller: text,
          maxLength: 500,
          autofocus: true,
          decoration: InputDecoration(
            labelText: approve ? 'Nota (opcional)' : 'Motivo del rechazo',
            helperText: approve ? null : 'El comprador lo leerá.',
          ),
          validator: (v) => approve || (v ?? '').trim().isNotEmpty
              ? null
              : 'Escribe el motivo del rechazo.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(context, text.text.trim());
            }
          },
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}
