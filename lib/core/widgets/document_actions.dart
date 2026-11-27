import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

Future<void> savePdf(BuyerApi api, String path, String name) async {
  final bytes = await api.pdf(path);
  final file = XFile.fromData(bytes, mimeType: 'application/pdf', name: name);
  if (kIsWeb) {
    await file.saveTo(name);
  } else {
    final location = await getSaveLocation(suggestedName: name);
    if (location != null) await file.saveTo(location.path);
  }
}

Future<void> openDocument(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https') {
    throw const FormatException('Enlace de documento inválido.');
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw const FormatException('No se pudo abrir el documento.');
  }
}

String actionError(Object error) => error is ApiException
    ? error.message
    : error is FormatException
    ? error.message
    : 'No se pudo completar la operación. Inténtalo nuevamente.';

class AsyncAction extends StatefulWidget {
  final String label;
  final Future<void> Function() action;
  const AsyncAction({super.key, required this.label, required this.action});
  @override
  State<AsyncAction> createState() => _AsyncActionState();
}

class _AsyncActionState extends State<AsyncAction> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: busy
        ? null
        : () async {
            setState(() => busy = true);
            try {
              await widget.action();
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(actionError(e))));
              }
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
    child: Text(busy ? 'Procesando…' : widget.label),
  );
}
