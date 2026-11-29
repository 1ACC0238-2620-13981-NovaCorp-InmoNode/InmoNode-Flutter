import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/infrastructure/contract_pages.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';
import 'package:inmonode/features/separations/presentation/contract_reading_page.dart';
import 'package:inmonode/features/vouchers/presentation/voucher_upload_page.dart';

class ReservationPage extends StatefulWidget {
  final BuyerApi api;
  final String transactionId;

  /// Draws the issued contract for its reading before the agreement; the one of the dependency container
  /// when not given.
  final ContractDrawer? drawContract;
  const ReservationPage({
    super.key,
    required this.api,
    required this.transactionId,
    this.drawContract,
  });
  @override
  State<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends State<ReservationPage> {
  int page = 1;

  /// The co-owner saved in this visit: the contract only names it once issued.
  Map<String, dynamic>? savedCoOwner;
  late Future<List<dynamic>> data;
  String get route => 'reservations/${widget.transactionId}';
  @override
  void initState() {
    super.initState();
    reload();
  }

  /// Reloads this page and tells "Mis lotes" that the separation changed.
  void changed() {
    if (getIt.isRegistered<BuyerActivity>()) getIt<BuyerActivity>().changed();
    if (mounted) setState(reload);
  }

  void reload() {
    data = Future.wait([
      widget.api.get('$route/payment-evidences?page=$page&limit=20'),
      widget.api.get('$route/contract'),
    ]);
  }

  Future<bool> designateCoOwner(Map<String, dynamic>? current) async {
    final coOwner = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _CoOwnerDialog(current: current),
    );
    if (coOwner == null) return false;
    final saved = await widget.api.post('$route/co-owner', coOwner);
    savedCoOwner = saved as Map<String, dynamic>?;
    changed();
    return true;
  }

  Future<void> attachVoucher(String currency, Object? initialAmount) async {
    final sent = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => VoucherUploadPage(
          api: widget.api,
          transactionId: widget.transactionId,
          currency: currency,
          initialAmount: initialAmount,
        ),
      ),
    );
    if (sent != true) return;
    changed();
    if (mounted) showMessage(context, 'Comprobante enviado a verificación.');
  }

  /// Opens the contract to read it whole; the agreement is registered from there (US-22).
  Future<bool> acknowledge(Object contractId) async {
    final agreed = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ContractReadingPage(
          load: readContract,
          onAgree: () =>
              widget.api.post('contracts/$contractId/acknowledgment'),
        ),
      ),
    );
    if (agreed != true) return false;
    changed();
    return true;
  }

  /// Asks for the contract again, since the link read with this page may have expired.
  Future<List<ContractPage>> readContract() async {
    final contract =
        await widget.api.get('$route/contract') as Map<String, dynamic>;
    final url = contract['downloadUrl'] as String?;
    if (url == null) {
      throw const FormatException('El contrato todavía no está disponible.');
    }
    final draw =
        widget.drawContract ??
        (getIt.isRegistered<ContractDrawer>()
            ? getIt<ContractDrawer>()
            : drawContractPages);
    return draw(url);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi separación'),
      actions: [
        IconButton(
          tooltip: 'Actualizar',
          onPressed: () => setState(reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<List<dynamic>>(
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
        final payments = snapshot.data![0] as Map<String, dynamic>;
        final contract = snapshot.data![1] as Map<String, dynamic>;
        final theme = Theme.of(context);
        final status = payments['status'];
        final currency = payments['currency'] as String;
        final evidences = payments['evidences'] as List<dynamic>;
        final totalCount = payments['totalCount'] as int? ?? evidences.length;
        final waitingVoucher = ['BLOCKED', 'REJECTED'].contains(status);
        final coOwner =
            contract['coOwner'] as Map<String, dynamic>? ?? savedCoOwner;
        final issued = contract['availability'] == 'ISSUED';
        final signature = BuyerLabels.signatureStatus(contract['status']);
        return ReadingList(
          children: [
            Text(
              BuyerLabels.reservationStatus(status),
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Código de separación: ${separationCode(widget.transactionId)}',
            ),
            Text(
              'Inicial: ${BuyerLabels.money(payments['initialAmount'], currency)}',
            ),
            if (waitingVoucher && payments['waitingUntil'] != null)
              Text(
                'Adjunta el comprobante antes del ${BuyerLabels.dateTime(payments['waitingUntil'])}.',
              ),
            if (waitingVoucher) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: () =>
                      attachVoucher(currency, payments['initialAmount']),
                  icon: const Icon(Icons.upload_file),
                  label: Text(
                    status == 'REJECTED'
                        ? 'Adjuntar otro comprobante'
                        : 'Adjuntar comprobante',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('Comprobantes', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (evidences.isEmpty)
              const Text('Aún no adjuntaste comprobantes.')
            else
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (index, evidence) in evidences.indexed) ...[
                      if (index > 0) const Divider(height: 1),
                      _EvidenceTile(evidence: evidence as Map<String, dynamic>),
                    ],
                  ],
                ),
              ),
            if (page > 1 || totalCount > page * 20)
              Row(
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
            const SizedBox(height: 24),
            Text('Contrato', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(BuyerLabels.contractAvailability(contract['availability'])),
            if (issued && contract['issuedAt'] != null)
              Text('Emitido el ${BuyerLabels.dateTime(contract['issuedAt'])}'),
            if (issued && signature != null) Text(signature),
            if (contract['acknowledgedAt'] != null)
              Text(
                'Conformidad registrada el ${BuyerLabels.dateTime(contract['acknowledgedAt'])}',
              ),
            const SizedBox(height: 12),
            if (coOwner != null)
              Text(
                'Co-propietario: ${coOwner['fullName']} (${coOwner['documentType']} ${coOwner['documentNumber']})',
              ),
            // After issuance the backend refuses changes: they need a legal addendum.
            if (issued)
              Text(
                'Para designar o cambiar al co-propietario después de la emisión, solicita una adenda en atención al cliente.',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (!issued)
                  AsyncAction(
                    label: coOwner == null
                        ? 'Designar co-propietario'
                        : 'Cambiar co-propietario',
                    doneMessage:
                        'Co-propietario registrado. Figurará en el contrato.',
                    action: () => designateCoOwner(coOwner),
                  ),
                if (contract['downloadUrl'] != null)
                  AsyncAction(
                    label: 'Leer contrato PDF',
                    action: () => openDocument(
                      contract['downloadUrl'] as String,
                      name: 'contrato-${separationCode(widget.transactionId)}',
                    ),
                  ),
                // The provider's signing page, not a file.
                if (contract['signingUrl'] != null)
                  ExternalLinkButton(
                    label: 'Firmar contrato',
                    url: contract['signingUrl'] as String,
                  ),
                if (contract['signedDownloadUrl'] != null)
                  AsyncAction(
                    label: 'Descargar constancia de firma',
                    action: () => openDocument(
                      contract['signedDownloadUrl'] as String,
                      name:
                          'constancia-de-firma-${separationCode(widget.transactionId)}',
                    ),
                  ),
                if (contract['contractId'] != null &&
                    contract['acknowledgedAt'] == null)
                  AsyncAction(
                    label: 'Leer y dar conformidad',
                    doneMessage: 'Conformidad registrada.',
                    action: () => acknowledge(contract['contractId'] as Object),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

/// The start of the transaction id, enough for the buyer to name the separation to the back office.
String separationCode(String transactionId) =>
    transactionId.split('-').first.toUpperCase();

/// One voucher sent for the down payment, with the back office's decision.
class _EvidenceTile extends StatelessWidget {
  final Map<String, dynamic> evidence;
  const _EvidenceTile({required this.evidence});

  @override
  Widget build(BuildContext context) {
    final reason = evidence['rejectionReason'] as String?;
    final url = evidence['downloadUrl'] as String?;
    return ListTile(
      title: Text(
        '${BuyerLabels.money(evidence['amount'], evidence['currency'])} · '
        '${BuyerLabels.evidenceStatus(evidence['status'])}',
      ),
      subtitle: Text(
        [
          'Operación ${evidence['operationCode']} del ${BuyerLabels.date(evidence['operationDate'])}',
          if (evidence['late'] == true) 'Llegó fuera de plazo.',
          if (reason != null && reason.isNotEmpty)
            'Motivo del rechazo: $reason',
        ].join('\n'),
      ),
      isThreeLine: reason != null && reason.isNotEmpty,
      trailing: url == null
          ? null
          : AsyncAction(
              label: 'Abrir',
              action: () => openDocument(
                url,
                name: 'comprobante-${evidence['operationCode']}',
              ),
            ),
    );
  }
}

/// Asks for the co-owner's name and DNI. It owns its fields, so they live until its closing animation ends.
class _CoOwnerDialog extends StatefulWidget {
  final Map<String, dynamic>? current;
  const _CoOwnerDialog({this.current});

  @override
  State<_CoOwnerDialog> createState() => _CoOwnerDialogState();
}

class _CoOwnerDialogState extends State<_CoOwnerDialog> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(
    text: widget.current?['fullName'] as String?,
  );
  late final document = TextEditingController(
    text: widget.current?['documentNumber'] as String?,
  );

  @override
  void dispose() {
    name.dispose();
    document.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Designar co-propietario'),
    content: Form(
      key: form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: name,
            maxLength: 200,
            decoration: const InputDecoration(labelText: 'Nombre completo'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Ingresa el nombre.' : null,
          ),
          TextFormField(
            controller: document,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'DNI (8 dígitos)'),
            validator: (v) => RegExp(r'^\d{8}$').hasMatch(v ?? '')
                ? null
                : 'Ingresa un DNI válido.',
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!form.currentState!.validate()) return;
          Navigator.pop(context, {
            'fullName': name.text.trim(),
            'documentType': 'DNI',
            'documentNumber': document.text,
          });
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}
