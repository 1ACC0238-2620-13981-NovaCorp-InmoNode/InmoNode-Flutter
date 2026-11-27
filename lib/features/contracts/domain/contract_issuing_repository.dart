import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';

/// Contract queue of the finance back office (`FINANCE_ADMIN`). Refusals are thrown as a `ContractRejection`.
abstract class ContractIssuingRepository {
  /// The verified web reservations without a contract, oldest verification first.
  Future<ContractQueuePage> getContractsToIssue({required int page, required int limit});

  /// Asks the Web Services to write the contract PDF of a reservation. It starts in process.
  Future<ContractDraft> requestDraft(String transactionId);

  /// Reads a requested PDF again: its status, and once ready its size and a new link.
  Future<ContractDraft> getDraft(String requestId);

  /// Issues the contract of a reservation with its ready PDF.
  Future<void> issue(String transactionId, ContractDraft draft);
}
