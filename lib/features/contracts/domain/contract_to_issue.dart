/// The co-owner the buyer designated, who is named in the contract (US-28).
class ContractCoOwner {
  final String fullName;
  final String documentType;
  final String documentNumber;

  const ContractCoOwner({required this.fullName, required this.documentType, required this.documentNumber});
}

/// The document and name the buyer registered before separating (US-19, Scenario 3), which the generated contract
/// names them by.
class ContractBuyer {
  final String fullName;
  final String documentType;
  final String documentNumber;

  const ContractBuyer({required this.fullName, required this.documentType, required this.documentNumber});
}

/// A web reservation whose payment was verified and that has no contract yet: the back office can issue it
/// now (US-21).
class ContractToIssue {
  /// Identifies the reservation in every contract operation.
  final String transactionId;
  final String projectName;
  final String lotCode;

  /// The buyer's account, who will read and sign the contract; null when it no longer exists.
  final String? buyerEmail;

  /// The down payment that was verified, in [currency].
  final double initialAmount;
  final String currency;

  /// When the back office approved the payment; the queue lists the oldest first.
  final DateTime verifiedAt;
  final ContractCoOwner? coOwner;

  /// Null when the buyer never registered their data; the contract then names them by their account.
  final ContractBuyer? buyer;

  const ContractToIssue({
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
}

/// One page of the contract queue.
class ContractQueuePage {
  final List<ContractToIssue> items;

  /// Every reservation in the queue, on every page.
  final int totalCount;
  final int page;
  final int limit;

  const ContractQueuePage({required this.items, required this.totalCount, required this.page, required this.limit});

  bool get hasPrevious => page > 1;

  bool get hasNext => page * limit < totalCount;
}
