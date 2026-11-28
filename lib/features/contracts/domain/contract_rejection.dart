/// Why the Web Services refused to generate or issue a contract (US-21 and US-45).
sealed class ContractRejection implements Exception {
  const ContractRejection();
}

/// The contract of the reservation was already issued, so it left the queue.
class ContractAlreadyIssued extends ContractRejection {
  const ContractAlreadyIssued();
}

/// The reservation cannot get its contract: its payment is no longer verified, or it was made in the field.
class ReservationNotIssuable extends ContractRejection {
  const ReservationNotIssuable();
}

/// The reservation no longer exists.
class ReservationNotFound extends ContractRejection {
  const ReservationNotFound();
}

/// The PDF is not in the file repository, or its size changed: it has to be generated again.
class ContractFileMissing extends ContractRejection {
  const ContractFileMissing();
}

/// The request for the PDF no longer exists: it has to be generated again.
class ContractDraftNotFound extends ContractRejection {
  const ContractDraftNotFound();
}
