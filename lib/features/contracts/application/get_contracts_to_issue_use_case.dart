import 'package:inmonode/features/contracts/domain/contract_issuing_repository.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';

/// US-21: the reservations whose contract the back office can issue now, one page at a time.
class GetContractsToIssueUseCase {
  static const int pageSize = 20;

  final ContractIssuingRepository repository;

  const GetContractsToIssueUseCase({required this.repository});

  Future<ContractQueuePage> execute(int page) => repository.getContractsToIssue(page: page, limit: pageSize);
}
