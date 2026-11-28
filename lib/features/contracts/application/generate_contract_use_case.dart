import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_issuing_repository.dart';

/// US-45: has the Web Services write the contract PDF of a reservation, and waits for it.
///
/// The Web Services answer at once with the request in process and write the PDF in the background, in up to
/// 30 seconds; the request is read again until it is ready or failed.
class GenerateContractUseCase {
  final ContractIssuingRepository repository;

  /// The wait between two readings of a PDF in process.
  final Duration interval;

  /// The readings before giving the PDF back still in process.
  final int readings;

  const GenerateContractUseCase({
    required this.repository,
    this.interval = const Duration(seconds: 2),
    this.readings = 30,
  });

  /// The PDF once ready or failed, or still in process after [readings] readings.
  Future<ContractDraft> execute(String transactionId) async {
    return _wait(await repository.requestDraft(transactionId));
  }

  /// Reads [draft] again: for a new link to its PDF, or to keep waiting for one in process.
  Future<ContractDraft> refresh(ContractDraft draft) async {
    return _wait(await repository.getDraft(draft.requestId));
  }

  Future<ContractDraft> _wait(ContractDraft draft) async {
    var current = draft;
    for (var reading = 0; reading < readings && current.isProcessing; reading++) {
      await Future<void>.delayed(interval);
      current = await repository.getDraft(current.requestId);
    }
    return current;
  }
}
