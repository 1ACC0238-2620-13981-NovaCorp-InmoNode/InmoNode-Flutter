/// The co-owner as the Web Services send it (`CoOwnerResource`).
class CoOwnerDto {
  final String fullName;
  final String documentType;
  final String documentNumber;

  const CoOwnerDto({required this.fullName, required this.documentType, required this.documentNumber});

  factory CoOwnerDto.fromJson(Map<String, dynamic> json) {
    return CoOwnerDto(
      fullName: json['fullName'] as String,
      documentType: json['documentType'] as String,
      documentNumber: json['documentNumber'] as String,
    );
  }
}

/// One entry of `GET /contracts/to-issue` (`ContractToIssueResource`).
class ContractToIssueDto {
  final String transactionId;
  final String projectName;
  final String lotCode;
  final String? buyerEmail;
  final double initialAmount;
  final String currency;
  final String verifiedAt;
  final CoOwnerDto? coOwner;
  final CoOwnerDto? buyer;

  const ContractToIssueDto({
    required this.transactionId,
    required this.projectName,
    required this.lotCode,
    this.buyerEmail,
    required this.initialAmount,
    required this.currency,
    required this.verifiedAt,
    this.coOwner,
    this.buyer,
  });

  factory ContractToIssueDto.fromJson(Map<String, dynamic> json) {
    final coOwner = json['coOwner'];
    final buyer = json['buyer'];
    return ContractToIssueDto(
      transactionId: json['transactionId'] as String,
      projectName: json['projectName'] as String,
      lotCode: json['lotCode'] as String,
      buyerEmail: json['buyerEmail'] as String?,
      initialAmount: (json['initialAmount'] as num).toDouble(),
      currency: json['currency'] as String,
      verifiedAt: json['verifiedAt'] as String,
      coOwner: coOwner == null ? null : CoOwnerDto.fromJson(coOwner as Map<String, dynamic>),
      // The buyer resource also carries the phone, which the queue does not show.
      buyer: buyer == null ? null : CoOwnerDto.fromJson(buyer as Map<String, dynamic>),
    );
  }
}

/// `GET /contracts/to-issue` (`ContractToIssuePageResource`).
class ContractQueuePageDto {
  final List<ContractToIssueDto> items;
  final int totalCount;
  final int page;
  final int limit;

  const ContractQueuePageDto({required this.items, required this.totalCount, required this.page, required this.limit});

  factory ContractQueuePageDto.fromJson(Map<String, dynamic> json) {
    return ContractQueuePageDto(
      items: [
        for (final item in json['items'] as List<dynamic>) ContractToIssueDto.fromJson(item as Map<String, dynamic>),
      ],
      totalCount: (json['totalCount'] as num).toInt(),
      page: (json['page'] as num).toInt(),
      limit: (json['limit'] as num).toInt(),
    );
  }
}

/// A PDF the Web Services write in the background (`DocumentRequestResource`).
class DocumentRequestDto {
  final String requestId;
  final String status;
  final int? sizeBytes;
  final String? downloadUrl;
  final String? failureCode;

  const DocumentRequestDto({
    required this.requestId,
    required this.status,
    this.sizeBytes,
    this.downloadUrl,
    this.failureCode,
  });

  factory DocumentRequestDto.fromJson(Map<String, dynamic> json) {
    return DocumentRequestDto(
      requestId: json['requestId'] as String,
      status: json['status'] as String,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt(),
      downloadUrl: json['downloadUrl'] as String?,
      failureCode: json['failureCode'] as String?,
    );
  }
}
