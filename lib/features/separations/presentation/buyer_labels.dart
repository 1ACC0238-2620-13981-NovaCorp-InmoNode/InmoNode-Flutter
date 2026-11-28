import 'package:inmonode/core/formatting/formats.dart';

/// Spanish texts for the states and values of separations, vouchers, contracts, account statements and
/// payments, as the Web Services send them in JSON. An unknown state is shown as it came.
class BuyerLabels {
  static String reservationStatus(Object? status) => switch (status) {
    'PENDING_SYNC' => 'Pendiente de sincronización',
    'BLOCKED' => 'Lote separado: adjunta tu comprobante',
    'PENDING_VERIFICATION' => 'Comprobante en verificación',
    'VERIFIED' => 'Pago verificado',
    'REJECTED' => 'Comprobante rechazado',
    'EXPIRED' => 'Separación vencida',
    'CANCELLED_BY_CONFLICT' => 'Cancelada: otra operación tomó el lote',
    _ => '$status',
  };

  static String evidenceStatus(Object? status) => switch (status) {
    'PENDING' => 'En verificación',
    'APPROVED' => 'Aprobado',
    'REJECTED' => 'Rechazado',
    _ => '$status',
  };

  static String contractAvailability(Object? availability) =>
      switch (availability) {
        'ISSUED' => 'Contrato emitido',
        'IN_PREPARATION' => 'Contrato en elaboración',
        _ => 'Contrato aún no disponible',
      };

  /// The electronic signature of an issued contract; null before it is issued.
  static String? signatureStatus(Object? status) => switch (status) {
    'ISSUED' => 'Preparando la firma electrónica',
    'SIGNATURE_REQUESTED' => 'Pendiente de tu firma electrónica',
    'SIGNED' => 'Contrato firmado',
    'SIGNATURE_DECLINED' =>
      'Firma rechazada: comunícate con atención al cliente',
    null => null,
    _ => '$status',
  };

  static String installmentStatus(Object? status) => switch (status) {
    'PENDING' => 'Pendiente',
    'PAID' => 'Pagada',
    'OVERDUE' => 'Vencida',
    _ => '$status',
  };

  static String paymentStatus(Object? status) => switch (status) {
    'OPEN' => 'Esperando la confirmación del pago',
    'SUCCEEDED' => 'Pago acreditado',
    'UNAPPLIED' => 'Cobrado sin aplicar: finanzas lo reembolsará',
    'CANCELED' => 'Pago cancelado',
    'EXPIRED' => 'Pago vencido: vuelve a intentarlo',
    _ => '$status',
  };

  /// An amount of the Web Services (a JSON number) in its currency: `S/ 5,200.00`.
  static String money(Object? amount, Object? currency) {
    final value = amount is num ? amount : num.tryParse('$amount');
    if (value == null) return '—';
    return Formats.money(
      value,
      currency: currency is String ? currency : 'PEN',
    );
  }

  /// A calendar date of the Web Services (`2026-11-27`): `27/11/2026`.
  static String date(Object? value) {
    final date = value is String ? DateTime.tryParse(value) : null;
    return date == null ? '—' : Formats.date(date);
  }

  /// An instant of the Web Services (`2026-11-27T22:19:49Z`) in the device's time zone.
  static String dateTime(Object? value) {
    final moment = value is String ? DateTime.tryParse(value) : null;
    return moment == null ? '—' : Formats.dateTime(moment);
  }

  static String percent(Object? value) {
    final number = value is num ? value : num.tryParse('$value');
    return number == null ? '—' : Formats.percent(number);
  }
}
