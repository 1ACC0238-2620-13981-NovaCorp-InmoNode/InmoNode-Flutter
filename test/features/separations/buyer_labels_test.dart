import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';

void main() {
  test('names the states of a separation, a voucher and a payment in Spanish', () {
    expect(BuyerLabels.reservationStatus('BLOCKED'), 'Lote separado: adjunta tu comprobante');
    expect(BuyerLabels.reservationStatus('PENDING_VERIFICATION'), 'Comprobante en verificación');
    expect(BuyerLabels.evidenceStatus('REJECTED'), 'Rechazado');
    expect(BuyerLabels.installmentStatus('OVERDUE'), 'Vencida');
    expect(BuyerLabels.paymentStatus('SUCCEEDED'), 'Pago acreditado');
    expect(BuyerLabels.contractAvailability('IN_PREPARATION'), 'Contrato en elaboración');
    expect(BuyerLabels.signatureStatus('SIGNATURE_REQUESTED'), 'Pendiente de tu firma electrónica');
  });

  test('shows a state it does not know as it came, and no signature before issuance', () {
    expect(BuyerLabels.reservationStatus('ON_HOLD'), 'ON_HOLD');
    expect(BuyerLabels.contractAvailability(null), 'Contrato aún no disponible');
    expect(BuyerLabels.signatureStatus(null), isNull);
  });

  test('writes amounts of the Web Services in their currency', () {
    expect(BuyerLabels.money(62230.44, 'PEN'), 'S/ 62,230.44');
    expect(BuyerLabels.money('4500', 'USD'), 'USD 4,500.00');
    expect(BuyerLabels.money(null, 'PEN'), '—');
  });

  test('writes dates as dd/MM/yyyy and instants in the device time zone', () {
    expect(BuyerLabels.date('2026-12-27'), '27/12/2026');
    expect(BuyerLabels.dateTime(DateTime(2026, 11, 27, 17, 19).toIso8601String()), '27/11/2026 17:19');
    expect(BuyerLabels.date(null), '—');
    expect(BuyerLabels.percent(16.25), '16.3 %');
  });
}
