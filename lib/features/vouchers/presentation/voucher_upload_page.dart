import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import 'package:inmonode/core/network/api_response.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

class VoucherUploadPage extends StatefulWidget {
  final BuyerApi api;
  final String transactionId;
  final String currency;
  const VoucherUploadPage({
    super.key,
    required this.api,
    required this.transactionId,
    required this.currency,
  });
  @override
  State<VoucherUploadPage> createState() => _VoucherUploadPageState();
}

class _VoucherUploadPageState extends State<VoucherUploadPage> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController();
  final operation = TextEditingController();
  final date = TextEditingController();
  final voucherId = const Uuid().v4();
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
    if (bytes.isEmpty || bytes.length > 5242880) {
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
    // Use a plain client: storage URLs must never receive the user's bearer token.
    final client = http.Client();
    try {
      final response = await guardRequest(
        client.put(
          Uri.parse(signed['uploadUrl'] as String),
          headers: Map<String, String>.from(signed['headers'] as Map),
          body: bytes,
        ),
      );
      if (!response.isSuccessful) {
        throw const FormatException(
          'No se pudo cargar el archivo. Puedes reintentar.',
        );
      }
    } finally {
      client.close();
    }
    await widget.api.post('vouchers', {
      ...metadata,
      'amount': double.parse(amount.text),
      'currency': widget.currency,
      'operationDate': date.text,
      'operationCode': operation.text.trim(),
      'manuallyCorrected': true,
    });
    if (mounted) Navigator.pop(context, true);
    return true;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Adjuntar comprobante')),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Moneda: ${widget.currency}'),
          TextFormField(
            controller: amount,
            decoration: const InputDecoration(labelText: 'Monto pagado'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (v) {
              final number = double.tryParse(v ?? '');
              return number == null || !number.isFinite || number <= 0
                  ? 'Ingresa un monto positivo.'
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
            decoration: const InputDecoration(labelText: 'Fecha de operación'),
            onTap: () async {
              final now = DateTime.now();
              final chosen = await showDatePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: now,
                initialDate: now,
              );
              if (chosen != null) {
                date.text =
                    '${chosen.year}-${chosen.month.toString().padLeft(2, '0')}-${chosen.day.toString().padLeft(2, '0')}';
              }
            },
            validator: (v) =>
                v == null || v.isEmpty ? 'Selecciona la fecha.' : null,
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () async {
              final selected = await openFile(
                acceptedTypeGroups: [
                  const XTypeGroup(
                    label: 'Comprobante',
                    extensions: ['jpg', 'jpeg', 'png', 'pdf'],
                  ),
                ],
              );
              if (selected != null && mounted) setState(() => file = selected);
            },
            child: Text(
              file?.name ?? 'Seleccionar JPG, PNG o PDF (hasta 5 MB)',
            ),
          ),
          AsyncAction(label: 'Enviar a verificación', action: upload),
        ],
      ),
    ),
  );
}
