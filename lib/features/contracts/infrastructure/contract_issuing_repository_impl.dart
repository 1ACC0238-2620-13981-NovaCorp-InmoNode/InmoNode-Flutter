import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_issuing_repository.dart';
import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';
import 'package:inmonode/features/contracts/infrastructure/remote/contract_dtos.dart';
import 'package:inmonode/features/contracts/infrastructure/remote/contracts_api.dart';

class ContractIssuingRepositoryImpl implements ContractIssuingRepository {
  final ContractsApi api;

  const ContractIssuingRepositoryImpl({required this.api});

  @override
  Future<ContractQueuePage> getContractsToIssue({required int page, required int limit}) {
    return _guard(() async {
      final queue = await api.getContractsToIssue(page: page, limit: limit);
      return ContractQueuePage(
        items: [for (final dto in queue.items) _toContract(dto)],
        totalCount: queue.totalCount,
        page: queue.page,
        limit: queue.limit,
      );
    });
  }

  @override
  Future<ContractDraft> requestDraft(String transactionId) {
    return _guard(() async => _toDraft(await api.requestContractDocument(transactionId)));
  }

  @override
  Future<ContractDraft> getDraft(String requestId) {
    return _guard(() async => _toDraft(await api.getDocumentRequest(requestId)));
  }

  @override
  Future<void> issue(String transactionId, ContractDraft draft) {
    return _guard(
      () => api.issueContract(transactionId, documentId: draft.requestId, sizeBytes: draft.sizeBytes!),
    );
  }

  /// Turns the refusals the back office can act on into a [ContractRejection]; any other failure goes on.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ApiException catch (e) {
      final rejection = switch (e.code) {
        'CONTRACT_CONFLICT' => const ContractAlreadyIssued(),
        'BUSINESS_RULE_VIOLATION' => const ReservationNotIssuable(),
        'RESERVATION_NOT_FOUND' => const ReservationNotFound(),
        'CONTRACT_FILE_NOT_UPLOADED' => const ContractFileMissing(),
        'DOCUMENT_REQUEST_NOT_FOUND' => const ContractDraftNotFound(),
        _ => null,
      };
      if (rejection == null) rethrow;
      throw rejection;
    }
  }

  ContractToIssue _toContract(ContractToIssueDto dto) {
    final coOwner = dto.coOwner;
    final buyer = dto.buyer;
    return ContractToIssue(
      transactionId: dto.transactionId,
      projectName: dto.projectName,
      lotCode: dto.lotCode,
      buyerEmail: dto.buyerEmail,
      initialAmount: dto.initialAmount,
      currency: dto.currency,
      verifiedAt: DateTime.parse(dto.verifiedAt),
      coOwner: coOwner == null
          ? null
          : ContractCoOwner(
              fullName: coOwner.fullName,
              documentType: coOwner.documentType,
              documentNumber: coOwner.documentNumber,
            ),
      buyer: buyer == null
          ? null
          : ContractBuyer(
              fullName: buyer.fullName,
              documentType: buyer.documentType,
              documentNumber: buyer.documentNumber,
            ),
    );
  }

  ContractDraft _toDraft(DocumentRequestDto dto) {
    return ContractDraft(
      requestId: dto.requestId,
      status: ContractDraftStatus.fromCode(dto.status),
      sizeBytes: dto.sizeBytes,
      downloadUrl: dto.downloadUrl,
      failureCode: dto.failureCode,
    );
  }
}
