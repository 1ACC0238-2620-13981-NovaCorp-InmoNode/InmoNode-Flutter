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

  /// Asks the buyer for the file; null when they close the picker.
  final Future<XFile?> Function() pickFile;
  const VoucherUploadPage({
    super.key,
    required this.api,
    required this.transactionId,
    required this.currency,
    this.initialAmount,
    this.pickFile = pickVoucherFile,
  });
  @override
  State<VoucherUploadPage> createState() => _VoucherUploadPageState();
}

Future<XFile?> pickVoucherFile() =>
    openFile(acceptedTypeGroups: [voucherFileTypes]);

/// Up to 5 MB (US-20, Scenario 2).
const int maxVoucherBytes = 5242880;

/// The content type of a voucher file by its extension, or null when it is not a JPG, a PNG or a PDF. Some
/// pickers let any file through, so the app checks it again.
String? voucherContentType(String fileName) {
  final name = fileName.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.pdf')) return 'application/pdf';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

/// Why [file] cannot be the voucher, or null when it can.
Future<String?> voucherFileProblem(XFile file) async {
  if (voucherContentType(file.name) == null) {
    return 'Formato no admitido: adjunta el comprobante en JPG, PNG o PDF.';
  }
  final size = await file.length();
  if (size == 0) return 'El archivo está vacío. Elige otro.';
  if (size > maxVoucherBytes) {
    return 'El archivo supera los 5 MB. Adjunta una foto o un PDF más liviano.';
  }
  return null;
}

class _VoucherUploadPageState extends State<VoucherUploadPage> {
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
    final problem = await voucherFileProblem(selected);
    if (problem != null) throw FormatException(problem);
    final bytes = await selected.readAsBytes();
    final type = voucherContentType(selected.name)!;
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

  /// A file that cannot be the voucher is not kept: the buyer hears why at once (US-20, Scenario 2).
  Future<void> chooseFile() async {
    final selected = await widget.pickFile();
    if (selected == null || !mounted) return;
    final problem = await voucherFileProblem(selected);
    if (!mounted) return;
    if (problem != null) {
      setState(() => file = null);
      showMessage(context, problem);
      return;
    }
    setState(() => file = selected);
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
