import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:inmonode/core/formatting/formats.dart';
import 'package:inmonode/core/network/storage_upload.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/core/widgets/reading_list.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';
import 'package:inmonode/features/separations/presentation/buyer_labels.dart';

/// A photo or a PDF of the voucher. iOS filters its file picker by type identifier, and file_selector
/// refuses a group without them there; Android and the web filter by extension.
const voucherFileTypes = XTypeGroup(
  label: 'Comprobante',
  extensions: ['jpg', 'jpeg', 'png', 'pdf'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'com.adobe.pdf'],
);

/// The buyer attaches the voucher of the down payment (US-46). Goes back with true once it was sent.
class VoucherUploadPage extends StatefulWidget {
  final BuyerApi api;
  final String transactionId;
  final String currency;

  /// The down payment the voucher must cover, shown as a reminder.
  final Object? initialAmount;
  const VoucherUploadPage({
    super.key,
    required this.api,
    required this.transactionId,
    required this.currency,
    this.initialAmount,
  });
  @override
  State<VoucherUploadPage> createState() => _VoucherUploadPageState();
}

class _VoucherUploadPageState extends State<VoucherUploadPage> {
  static const int _maxBytes = 5242880;

  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final operation = TextEditingController();
  final date = TextEditingController();
  final voucherId = const Uuid().v4();
  DateTime? operationDate;
  XFile? file;
  @override
  void dispose() {
    amount.dispose();
    operation.dispose();
    date.dispose();
    super.dispose();
  }

  /// Uploads the file, registers its data and goes back with true.
  Future<bool> upload() async {
    if (!form.currentState!.validate()) return false;
    final selected = file;
    if (selected == null) {
      throw const FormatException('Selecciona el comprobante.');
    }
    final bytes = await selected.readAsBytes();
    if (bytes.isEmpty || bytes.length > _maxBytes) {
      throw const FormatException('El archivo debe tener entre 1 byte y 5 MB.');
    }
    final type = selected.name.toLowerCase().endsWith('.png')
        ? 'image/png'
        : selected.name.toLowerCase().endsWith('.pdf')
        ? 'application/pdf'
        : 'image/jpeg';
    final metadata = {
      'voucherId': voucherId,
      'reservationId': widget.transactionId,
      'contentType': type,
      'sizeBytes': bytes.length,
    };
    final signed = await widget.api.post(
      'vouchers/upload-url',
      metadata,
    ) as Map<String, dynamic>;
    await putToStorage(signed, bytes);
    final day = operationDate!;
    await widget.api.post('vouchers', {
      ...metadata,
      'amount': Formats.parseAmount(amount.text),
      'currency': widget.currency,
      'operationDate':
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
      'operationCode': operation.text.trim(),
      // The buyer types the data: there is no OCR reading to correct, as in the field app.
      'manuallyCorrected': false,
    });
    if (mounted) Navigator.pop(context, true);
    return true;
  }

  Future<void> chooseDate() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
      initialDate: operationDate ?? now,
    );
    if (chosen == null) return;
    setState(() {
      operationDate = chosen;
      date.text = Formats.date(chosen);
    });
  }

  Future<void> chooseFile() async {
    final selected = await openFile(acceptedTypeGroups: [voucherFileTypes]);
    if (selected != null && mounted) setState(() => file = selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Adjuntar comprobante')),
    body: Form(
      key: form,
      child: ReadingList(
        children: [
          if (widget.initialAmount != null)
            Text(
              'Inicial a cubrir: ${BuyerLabels.money(widget.initialAmount, widget.currency)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          const SizedBox(height: 8),
          TextFormField(
            controller: amount,
            decoration: InputDecoration(
              labelText: 'Monto pagado (${widget.currency})',
              hintText: 'Por ejemplo, 4,500.00',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              final number = Formats.parseAmount(v ?? '');
              return number == null || number <= 0
                  ? 'Ingresa el monto, con hasta dos decimales.'
                  : null;
            },
          ),
          TextFormField(
            controller: operation,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Código de operación'),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Ingresa el código de operación.'
                : null,
          ),
          TextFormField(
            controller: date,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Fecha de operación',
              suffixIcon: Icon(Icons.calendar_today),
            ),
            onTap: chooseDate,
            validator: (_) =>
                operationDate == null ? 'Selecciona la fecha.' : null,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: chooseFile,
              icon: const Icon(Icons.attach_file),
              label: Text(
                file?.name ?? 'Seleccionar JPG, PNG o PDF (hasta 5 MB)',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: AsyncAction(label: 'Enviar a verificación', action: upload),
          ),
        ],
      ),
    ),
  );
}
