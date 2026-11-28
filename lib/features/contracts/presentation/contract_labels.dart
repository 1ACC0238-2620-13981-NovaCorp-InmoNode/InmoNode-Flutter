import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/domain/contract_to_issue.dart';

/// What finance reads about the contract queue.
abstract final class ContractLabels {
  static String queueCount(int count) => count == 1 ? '1 contrato por emitir' : '$count contratos por emitir';

  static String coOwner(ContractCoOwner coOwner) {
    return '${coOwner.fullName} (${coOwner.documentType} ${coOwner.documentNumber})';
  }

  /// The buyer as the contract names them: by the data they registered (US-19, Scenario 3), with their account.
  static String buyer(ContractToIssue contract) {
    final buyer = contract.buyer;
    final account = contract.buyerEmail;
    if (buyer == null) return account ?? 'cuenta eliminada';
    final named = '${buyer.fullName} (${buyer.documentType} ${buyer.documentNumber})';
    return account == null ? named : '$named · $account';
  }

  /// The size of a PDF, rounded up to whole kilobytes.
  static String size(int bytes) => '${(bytes / 1024).ceil()} KB';

  static String rejection(ContractRejection rejection) {
    return switch (rejection) {
      ContractAlreadyIssued() => 'El contrato de esta separación ya fue emitido. Actualiza la lista.',
      ReservationNotIssuable() =>
        'Esta separación ya no puede recibir su contrato: su pago no está verificado o se hizo en campo.',
      ReservationNotFound() => 'La separación ya no existe. Actualiza la lista.',
      ContractFileMissing() => 'El PDF ya no está en el almacenamiento. Vuelve a generarlo.',
      ContractDraftNotFound() => 'La solicitud del PDF ya no existe. Vuelve a generarlo.',
    };
  }

  static String draftFailure(String? failureCode) {
    final reason = switch (failureCode) {
      'DOCUMENT_GENERATION_TIMEOUT' => 'La generación del PDF tardó demasiado.',
      'DOCUMENT_GENERATION_EXPIRED' => 'La solicitud del PDF venció sin terminar.',
      _ => 'No se pudo generar el PDF.',
    };
    return '$reason Vuelve a generarlo.';
  }
}
