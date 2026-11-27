import 'package:flutter/material.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/load_failure.dart';
import 'package:inmonode/core/widgets/message_banner.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';
import 'package:inmonode/features/contracts/presentation/contract_labels.dart';
import 'package:inmonode/features/contracts/presentation/contracts_view_model.dart';

/// "Contratos" section of `FINANCE_ADMIN`: the verified reservations waiting for their contract (US-21). Finance
/// has the Web Services generate each PDF (US-45), reads it and issues it; the buyer can then read it, and it is
/// sent to electronic signature.
///
/// The view model keeps the generated PDFs, so it lives as long as this section: it is created once and
/// discarded when the session ends.
class ContractsPage extends StatefulWidget {
  final ContractsViewModel Function() createViewModel;

  /// Signals an approved voucher in "Verificaciones": the queue is read again.
  final Listenable? activity;

  const ContractsPage({super.key, required this.createViewModel, this.activity});

  @override
  State<ContractsPage> createState() => _ContractsPageState();
}

class _ContractsPageState extends State<ContractsPage> {
  late final ContractsViewModel _viewModel = widget.createViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.load();
    widget.activity?.addListener(_reload);
  }

  @override
  void dispose() {
    widget.activity?.removeListener(_reload);
    _viewModel.dispose();
    super.dispose();
  }

  void _reload() => _viewModel.load();

  Future<void> _issue(ContractToIssue contract) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Emitir contrato'),
        content: Text(
          'El comprador del lote ${contract.lotCode} podrá leer y descargar este contrato, y se le enviará a firma '
          'electrónica. No se puede deshacer.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Emitir')),
        ],
      ),
    );
    if (confirmed != true) return;
    if (await _viewModel.issue(contract) && mounted) {
      showMessage(context, 'Contrato del lote ${contract.lotCode} emitido. Se enviará a firma electrónica.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final viewModel = _viewModel;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Contratos por emitir'),
            actions: [
              IconButton(
                tooltip: 'Actualizar',
                onPressed: viewModel.isLoading ? null : _reload,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _body(viewModel),
        );
      },
    );
  }

  Widget _body(ContractsViewModel viewModel) {
    final queue = viewModel.queue;
    if (queue == null) {
      final error = viewModel.loadError;
      return error == null ? const Center(child: CircularProgressIndicator()) : LoadFailure(message: error, onRetry: _reload);
    }
    return ReadingList(
      children: [
        // A refresh keeps the queue on screen and reports its progress or failure above it.
        if (viewModel.isLoading) ...[const LinearProgressIndicator(), const SizedBox(height: 12)],
        if (viewModel.loadError != null) ...[MessageBanner.error(viewModel.loadError!), const SizedBox(height: 12)],
        Text(ContractLabels.queueCount(queue.totalCount), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text('Separaciones con el pago verificado y sin contrato, de la más antigua a la más reciente.'),
        const SizedBox(height: 12),
        if (queue.items.isEmpty) const Text('No hay contratos por emitir en esta página.'),
        for (final contract in queue.items) ...[
          _ContractCard(
            contract: contract,
            progress: viewModel.progressOf(contract),
            onGenerate: () => viewModel.generate(contract),
            onCheckAgain: () => viewModel.checkAgain(contract),
            onOpenPdf: () => viewModel.openPdf(contract),
            onIssue: () => _issue(contract),
          ),
          const SizedBox(height: 12),
        ],
        if (queue.hasPrevious || queue.hasNext)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: queue.hasPrevious && !viewModel.isLoading ? () => viewModel.load(queue.page - 1) : null,
                child: const Text('Anterior'),
              ),
              Text('Página ${queue.page}'),
              TextButton(
                onPressed: queue.hasNext && !viewModel.isLoading ? () => viewModel.load(queue.page + 1) : null,
                child: const Text('Siguiente'),
              ),
            ],
          ),
      ],
    );
  }
}

/// One reservation of the queue, with its PDF and the next step.
class _ContractCard extends StatelessWidget {
  final ContractToIssue contract;
  final ContractProgress progress;
  final VoidCallback onGenerate;
  final VoidCallback onCheckAgain;
  final VoidCallback onOpenPdf;
  final VoidCallback onIssue;

  const _ContractCard({
    required this.contract,
    required this.progress,
    required this.onGenerate,
    required this.onCheckAgain,
    required this.onOpenPdf,
    required this.onIssue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coOwner = contract.coOwner;
    final draft = progress.draft;
    final busy = progress.isBusy;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lote ${contract.lotCode} · ${contract.projectName}', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('Comprador: ${contract.buyerEmail ?? 'cuenta eliminada'}'),
            Text(
              'Inicial verificada: ${Formats.money(contract.initialAmount, currency: contract.currency)} '
              'el ${Formats.dateTime(contract.verifiedAt)}',
            ),
            Text(coOwner == null ? 'Sin co-propietario' : 'Co-propietario: ${ContractLabels.coOwner(coOwner)}'),
            const SizedBox(height: 12),
            if (busy) ...[
              Text(switch (progress.task!) {
                ContractTask.generating => 'Generando el PDF del contrato…',
                ContractTask.checking => 'Consultando el PDF…',
                ContractTask.opening => 'Abriendo el PDF…',
                ContractTask.issuing => 'Emitiendo el contrato…',
              }),
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ] else if (draft != null) ...[
              if (draft.isReady)
                Text('PDF listo (${ContractLabels.size(draft.sizeBytes!)}). Revísalo antes de emitirlo.')
              else if (draft.isProcessing)
                const Text('El PDF sigue en proceso. Consulta de nuevo en unos segundos.')
              else
                Text(ContractLabels.draftFailure(draft.failureCode), style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 12),
            ],
            if (progress.error != null) ...[MessageBanner.error(progress.error!), const SizedBox(height: 12)],
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (draft == null || draft.hasFailed)
                  FilledButton.icon(
                    onPressed: busy ? null : onGenerate,
                    icon: const Icon(Icons.description_outlined),
                    label: Text(draft == null ? 'Generar contrato' : 'Generar de nuevo'),
                  ),
                if (draft != null && draft.isProcessing)
                  OutlinedButton(onPressed: busy ? null : onCheckAgain, child: const Text('Consultar de nuevo')),
                if (draft != null && draft.isReady) ...[
                  OutlinedButton.icon(
                    onPressed: busy ? null : onOpenPdf,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Ver PDF'),
                  ),
                  FilledButton.icon(
                    onPressed: busy ? null : onIssue,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Emitir contrato'),
                  ),
                  // A co-owner designated after the PDF was written needs a new one.
                  TextButton(onPressed: busy ? null : onGenerate, child: const Text('Generar de nuevo')),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
