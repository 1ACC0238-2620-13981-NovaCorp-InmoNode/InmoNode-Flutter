import 'package:flutter/material.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

class VerificationsPage extends StatefulWidget {
  final BuyerApi api;
  const VerificationsPage({super.key, required this.api});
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

  void reload() {
    data = widget.api.get('verifications/pending?page=$page&limit=20');
  }

  Future<bool> decide(dynamic item, bool approve) async {
    final reason = TextEditingController();
    try {
      final answer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(approve ? 'Aprobar comprobante' : 'Rechazar comprobante'),
          content: TextField(
            controller: reason,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: approve ? 'Nota opcional' : 'Motivo obligatorio',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (approve || reason.text.trim().isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (answer != true) return false;
      await widget.api.post(
        'verifications/${item['evidenceId']}/${approve ? 'approve' : 'reject'}',
        {approve ? 'note' : 'reason': reason.text.trim()},
      );
      if (mounted) setState(reload);
      return true;
    } finally {
      reason.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Verificación de comprobantes'),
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
        final result = snapshot.data;
        final items = result is List
            ? result
            : result['items'] as List<dynamic>;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (items.isEmpty)
              const Text('No hay comprobantes pendientes en esta página.'),
            for (final item in items)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lote ${item['lotCode']} · ${item['currency']} ${item['amount']}',
                      ),
                      Text(
                        'Operación ${item['operationCode']} · ${item['operationDate']}',
                      ),
                      if (item['late'] == true)
                        const Text('Fuera de plazo: solo se permite rechazo.'),
                      Wrap(
                        spacing: 12,
                        children: [
                          if (item['late'] != true)
                            AsyncAction(
                              label: 'Aprobar',
                              doneMessage: 'Comprobante aprobado. El lote queda reservado.',
                              action: () => decide(item, true),
                            ),
                          AsyncAction(
                            label: 'Rechazar',
                            doneMessage: 'Comprobante rechazado. El comprador verá el motivo.',
                            action: () => decide(item, false),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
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
                  onPressed: items.length < 20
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
