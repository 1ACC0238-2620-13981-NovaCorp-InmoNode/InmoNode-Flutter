enum ContractDraftStatus {
  processing('PROCESSING'),
  ready('READY'),
  failed('FAILED');

  final String code;

  const ContractDraftStatus(this.code);

  /// Throws a [FormatException], shown as is, for a status this version does not know.
  static ContractDraftStatus fromCode(String code) {
    for (final status in values) {
      if (status.code == code) return status;
    }
    throw FormatException('El servidor respondió un estado del PDF que esta versión no conoce ($code).');
  }
}

/// The contract PDF the Web Services write in the background from the reservation, its lot and its project
/// (US-45).
class ContractDraft {
  /// Also the id of the stored PDF: the contract is issued with it.
  final String requestId;
  final ContractDraftStatus status;

  /// The size of the PDF once it is ready; the contract is issued with it.
  final int? sizeBytes;

  /// A link to read the PDF once it is ready. It lasts 10 minutes, so it is read again before opening it.
  final String? downloadUrl;

  /// Why it failed: DOCUMENT_GENERATION_TIMEOUT, DOCUMENT_GENERATION_FAILED or DOCUMENT_GENERATION_EXPIRED.
  final String? failureCode;

  const ContractDraft({
    required this.requestId,
    required this.status,
    this.sizeBytes,
    this.downloadUrl,
    this.failureCode,
  });

  bool get isProcessing => status == ContractDraftStatus.processing;

  bool get isReady => status == ContractDraftStatus.ready && sizeBytes != null;

  bool get hasFailed => status == ContractDraftStatus.failed;
}
