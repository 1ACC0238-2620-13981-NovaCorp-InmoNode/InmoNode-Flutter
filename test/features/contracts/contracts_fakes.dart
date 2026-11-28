import 'package:inmonode/features/contracts/application/generate_contract_use_case.dart';
import 'package:inmonode/features/contracts/application/get_contracts_to_issue_use_case.dart';
import 'package:inmonode/features/contracts/application/issue_contract_use_case.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_issuing_repository.dart';
import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';
import 'package:inmonode/features/contracts/presentation/contracts_view_model.dart';

/// The reservation of lot A-02 in Villa del Sol, verified on 27/11/2026 at 17:15, with a co-owner.
ContractToIssue testContract({String transactionId = 'tx-1', String lotCode = 'A-02', bool withCoOwner = true}) {
  return ContractToIssue(
    transactionId: transactionId,
    projectName: 'Villa del Sol',
    lotCode: lotCode,
    buyerEmail: 'comprador@example.test',
    initialAmount: 6200,
    currency: 'PEN',
    verifiedAt: DateTime(2026, 11, 27, 17, 15),
    coOwner: withCoOwner
        ? const ContractCoOwner(fullName: 'Ana Torres', documentType: 'DNI', documentNumber: '45678912')
        : null,
  );
}

/// The contract queue in memory. Each requested PDF stays in process for [processingReadings] readings and
/// then ends as [outcome]; every reading of a ready PDF gives a new link.
class FakeContractIssuingRepository implements ContractIssuingRepository {
  List<ContractToIssue> queue;
  int processingReadings;
  ContractDraftStatus outcome;

  /// Thrown by the next [issue], if set.
  Object? issueError;

  final List<String> requested = [];
  final List<(String, ContractDraft)> issued = [];
  final Map<String, int> readings = {};
  int queueReads = 0;

  FakeContractIssuingRepository({
    List<ContractToIssue>? queue,
    this.processingReadings = 1,
    this.outcome = ContractDraftStatus.ready,
  }) : queue = queue ?? [testContract()];

  @override
  Future<ContractQueuePage> getContractsToIssue({required int page, required int limit}) async {
    queueReads++;
    return ContractQueuePage(
      items: queue.skip((page - 1) * limit).take(limit).toList(),
      totalCount: queue.length,
      page: page,
      limit: limit,
    );
  }

  @override
  Future<ContractDraft> requestDraft(String transactionId) async {
    requested.add(transactionId);
    final requestId = 'request-${requested.length}';
    readings[requestId] = 0;
    return ContractDraft(requestId: requestId, status: ContractDraftStatus.processing);
  }

  @override
  Future<ContractDraft> getDraft(String requestId) async {
    final count = readings[requestId];
    if (count == null) throw const ContractDraftNotFound();
    readings[requestId] = count + 1;
    if (count + 1 <= processingReadings) {
      return ContractDraft(requestId: requestId, status: ContractDraftStatus.processing);
    }
    return switch (outcome) {
      ContractDraftStatus.ready => ContractDraft(
        requestId: requestId,
        status: ContractDraftStatus.ready,
        sizeBytes: 52000,
        downloadUrl: 'https://files.test/$requestId/${count + 1}',
      ),
      ContractDraftStatus.failed => ContractDraft(
        requestId: requestId,
        status: ContractDraftStatus.failed,
        failureCode: 'DOCUMENT_GENERATION_TIMEOUT',
      ),
      ContractDraftStatus.processing => ContractDraft(requestId: requestId, status: ContractDraftStatus.processing),
    };
  }

  @override
  Future<void> issue(String transactionId, ContractDraft draft) async {
    final error = issueError;
    if (error != null) throw error;
    issued.add((transactionId, draft));
    queue = [for (final contract in queue) if (contract.transactionId != transactionId) contract];
  }
}

/// The view model wired as in the app over [repository], without waits between readings.
ContractsViewModel contractsViewModel(FakeContractIssuingRepository repository, {List<String>? opened}) {
  return ContractsViewModel(
    getContractsToIssue: GetContractsToIssueUseCase(repository: repository),
    generateContract: GenerateContractUseCase(repository: repository, interval: Duration.zero, readings: 5),
    issueContract: IssueContractUseCase(repository: repository),
    openLink: (url) async {
      opened?.add(url);
      return true;
    },
  );
}
