import 'package:flutter/foundation.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/contracts/application/generate_contract_use_case.dart';
import 'package:inmonode/features/contracts/application/get_contracts_to_issue_use_case.dart';
import 'package:inmonode/features/contracts/application/issue_contract_use_case.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';
import 'package:inmonode/features/contracts/presentation/contract_labels.dart';

/// What a reservation of the queue is waiting for.
enum ContractTask { generating, checking, opening, issuing }

/// Where the contract of one reservation stands.
class ContractProgress {
  /// The PDF generated for it, if any: in process, ready or failed.
  final ContractDraft? draft;

  /// The request it waits for; null while it waits for the back office.
  final ContractTask? task;

  /// Why the last request failed.
  final String? error;

  const ContractProgress({this.draft, this.task, this.error});

  bool get isBusy => task != null;
}

/// "Contratos" of `FINANCE_ADMIN`: the queue of verified reservations without a contract (US-21). For each one
/// the back office has the Web Services generate the PDF (US-45), reads it and issues it.
class ContractsViewModel extends ChangeNotifier {
  static const String _unreadableMessage = 'No se pudo leer la respuesta del servidor. Inténtalo de nuevo.';

  final GetContractsToIssueUseCase getContractsToIssue;
  final GenerateContractUseCase generateContract;
  final IssueContractUseCase issueContract;

  /// Opens a PDF in the browser or the device's viewer.
  final Future<bool> Function(String url) openLink;

  ContractsViewModel({
    required this.getContractsToIssue,
    required this.generateContract,
    required this.issueContract,
    this.openLink = openDocument,
  });

  ContractQueuePage? queue;
  int page = 1;
  bool isLoading = false;
  String? loadError;

  /// By transaction id. A generated PDF is kept while finance moves between pages.
  final Map<String, ContractProgress> _progress = {};
  bool _disposed = false;

  ContractProgress progressOf(ContractToIssue contract) {
    return _progress[contract.transactionId] ?? const ContractProgress();
  }

  /// Reads [toPage] of the queue, or the current one again.
  Future<void> load([int? toPage]) async {
    if (isLoading) return;
    isLoading = true;
    loadError = null;
    _notify();
    try {
      final target = toPage ?? page;
      queue = await getContractsToIssue.execute(target);
      page = target;
    } on ApiException catch (e) {
      loadError = e.message;
    } catch (_) {
      loadError = _unreadableMessage;
    } finally {
      isLoading = false;
      _notify();
    }
  }

  Future<void> generate(ContractToIssue contract) {
    return _run(contract, ContractTask.generating, (current) async {
      return ContractProgress(draft: await generateContract.execute(contract.transactionId));
    });
  }

  /// Keeps waiting for a PDF that was still in process.
  Future<void> checkAgain(ContractToIssue contract) {
    return _run(contract, ContractTask.checking, (current) async {
      return ContractProgress(draft: await generateContract.refresh(current.draft!));
    });
  }

  /// Opens the generated PDF with a new link, since each one lasts 10 minutes.
  Future<void> openPdf(ContractToIssue contract) {
    return _run(contract, ContractTask.opening, (current) async {
      final draft = await generateContract.refresh(current.draft!);
      if (draft.isReady) await openLink(draft.downloadUrl!);
      return ContractProgress(draft: draft);
    });
  }

  /// Answers true once the contract is issued; the reservation then leaves the queue.
  Future<bool> issue(ContractToIssue contract) async {
    var issued = false;
    await _run(contract, ContractTask.issuing, (current) async {
      await issueContract.execute(contract.transactionId, current.draft!);
      issued = true;
      return const ContractProgress();
    });
    if (issued) {
      _progress.remove(contract.transactionId);
      await load();
    }
    return issued;
  }

  /// Runs one request of [contract] at a time and keeps its answer or its failure.
  Future<void> _run(
    ContractToIssue contract,
    ContractTask task,
    Future<ContractProgress> Function(ContractProgress current) request,
  ) async {
    final current = progressOf(contract);
    if (current.isBusy) return;
    final id = contract.transactionId;
    _progress[id] = ContractProgress(draft: current.draft, task: task);
    _notify();
    try {
      _progress[id] = await request(current);
    } on ContractRejection catch (rejection) {
      // A PDF that is gone has to be generated again.
      final keepsDraft = rejection is! ContractFileMissing && rejection is! ContractDraftNotFound;
      _progress[id] = ContractProgress(
        draft: keepsDraft ? current.draft : null,
        error: ContractLabels.rejection(rejection),
      );
    } catch (e) {
      _progress[id] = ContractProgress(draft: current.draft, error: actionError(e));
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
