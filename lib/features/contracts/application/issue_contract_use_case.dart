import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_issuing_repository.dart';

/// US-21: issues the contract of a reservation with its generated PDF. The buyer can read it then, and the
/// Web Services send it to electronic signature on their own.
class IssueContractUseCase {
  final ContractIssuingRepository repository;

  const IssueContractUseCase({required this.repository});

  /// Throws an [ArgumentError] without asking the Web Services while [draft] is not ready.
  Future<void> execute(String transactionId, ContractDraft draft) async {
    if (!draft.isReady) throw ArgumentError.value(draft.status, 'draft', 'The contract PDF is not ready');
    await repository.issue(transactionId, draft);
  }
}
