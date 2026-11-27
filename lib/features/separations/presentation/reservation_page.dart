import 'package:flutter/material.dart';
import 'package:inmonode/core/di/dependency_injection.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/separations/application/buyer_activity.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/vouchers/presentation/voucher_upload_page.dart';

class ReservationPage extends StatefulWidget {
  final BuyerApi api;
  final String transactionId;
  const ReservationPage({
    super.key,
    required this.api,
    required this.transactionId,
  });
  @override
  State<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends State<ReservationPage> {
  int page = 1;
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

  Future<void> coOwner() async {
    final name = TextEditingController();
    final document = TextEditingController();
    final key = GlobalKey<FormState>();
    try {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Designar co-propietario'),
          content: Form(
            key: key,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Ingresa el nombre.'
                      : null,
                ),
                TextFormField(
                  controller: document,
                  decoration: const InputDecoration(
                    labelText: 'DNI (8 dígitos)',
                  ),
                  validator: (v) => RegExp(r'^\d{8}$').hasMatch(v ?? '')
                      ? null
                      : 'Ingresa un DNI válido.',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(context, true);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      );
      if (accepted != true) return;
      await widget.api.post('$route/co-owner', {
        'fullName': name.text.trim(),
        'documentType': 'DNI',
        'documentNumber': document.text,
      });
      changed();
    } finally {
      name.dispose();
      document.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mi separación'),
      actions: [
        IconButton(
          onPressed: () => setState(reload),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<List<dynamic>>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(actionError(snapshot.error!)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final payments = snapshot.data![0] as Map<String, dynamic>;
        final contract = snapshot.data![1] as Map<String, dynamic>;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Estado: ${payments['status']}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'Inicial: ${payments['currency']} ${payments['initialAmount']}',
            ),
            if (payments['waitingUntil'] != null)
              Text(
                'Plazo para adjuntar el comprobante: ${payments['waitingUntil']}',
              ),
            const SizedBox(height: 24),
            const Text('Historial de comprobantes'),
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
                  onPressed: (payments['evidences'] as List).length < 20
                      ? null
                      : () => setState(() {
                          page++;
                          reload();
                        }),
                  child: const Text('Siguiente'),
                ),
              ],
            ),
            if (['BLOCKED', 'REJECTED'].contains(payments['status']))
              TextButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<bool>(
                      builder: (_) => VoucherUploadPage(
                        api: widget.api,
                        transactionId: widget.transactionId,
                        currency: payments['currency'] as String,
                      ),
                    ),
                  );
                  changed();
                },
                child: const Text('Adjuntar comprobante'),
              ),
            for (final evidence in payments['evidences'] as List<dynamic>)
              ListTile(
                title: Text(
                  '${evidence['currency']} ${evidence['amount']} · ${evidence['status']}',
                ),
                subtitle: Text(
                  '${evidence['operationDate']} · ${evidence['operationCode']}\n${evidence['rejectionReason'] ?? ''}',
                ),
                trailing: evidence['downloadUrl'] == null
                    ? null
                    : AsyncAction(
                        label: 'Abrir',
                        action: () =>
                            openDocument(evidence['downloadUrl'] as String),
                      ),
              ),
            const SizedBox(height: 24),
            Text(switch (contract['availability']) {
              'ISSUED' => 'Contrato emitido',
              'IN_PREPARATION' => 'Contrato en elaboración',
              _ => 'Contrato aún no disponible',
            }),
            if (contract['coOwner'] != null)
              Text('Co-propietario: ${contract['coOwner']['fullName']}'),
            AsyncAction(label: 'Designar co-propietario', action: coOwner),
            if (contract['downloadUrl'] != null)
              AsyncAction(
                label: 'Leer contrato PDF',
                action: () => openDocument(contract['downloadUrl'] as String),
              ),
            if (contract['signingUrl'] != null)
              AsyncAction(
                label: 'Firmar contrato',
                action: () => openDocument(contract['signingUrl'] as String),
              ),
            if (contract['signedDownloadUrl'] != null)
              AsyncAction(
                label: 'Descargar constancia de firma',
                action: () =>
                    openDocument(contract['signedDownloadUrl'] as String),
              ),
            if (contract['contractId'] != null &&
                contract['acknowledgedAt'] == null)
              AsyncAction(
                label: 'Dar conformidad al contrato',
                action: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Conformidad contractual'),
                      content: const Text(
                        'Declaro haber leído el contrato y acepto sus términos preliminares.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancelar'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Acepto'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  await widget.api.post(
                    'contracts/${contract['contractId']}/acknowledgment',
                  );
                  changed();
                },
              ),
            if (contract['acknowledgedAt'] != null)
              Text('Conformidad registrada: ${contract['acknowledgedAt']}'),
          ],
        );
      },
    ),
  );
}
