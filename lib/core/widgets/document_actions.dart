import 'package:file_saver/file_saver.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

/// Downloads the PDF at [path] and saves it as `[baseName].pdf`. Answers false when the user closes the
/// save dialog.
///
/// The browser downloads it. Android shows the system "Save to" dialog: file_selector has no save dialog
/// there, and that dialog needs no storage permission.
Future<bool> savePdf(BuyerApi api, String path, String baseName) async {
  final bytes = await api.pdf(path);
  if (kIsWeb) {
    final name = '$baseName.pdf';
    await XFile.fromData(
      bytes,
      mimeType: 'application/pdf',
      name: name,
    ).saveTo(name);
    return true;
  }
  final location = await FileSaver.instance.saveAs(
    name: baseName,
    bytes: bytes,
    fileExtension: 'pdf',
    mimeType: MimeType.pdf,
  );
  return location != null;
}

/// Opens a document link of the Web Services in the browser or the device's viewer.
Future<bool> openDocument(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https') {
    throw const FormatException('Enlace de documento inválido.');
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw const FormatException('No se pudo abrir el documento.');
  }
  return true;
}

String actionError(Object error) => error is ApiException
    ? error.message
    : error is FormatException
    ? error.message
    : 'No se pudo completar la operación. Inténtalo nuevamente.';

/// Shows a short message at the bottom of the page.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// A button that runs [action] once at a time and says how it went.
///
/// [action] answers whether it was done: false when the user closed a dialog or a file picker, so
/// [doneMessage] only confirms a real change. Errors are shown instead.
class AsyncAction extends StatefulWidget {
  final String label;
  final Future<bool> Function() action;
  final String? doneMessage;
  const AsyncAction({
    super.key,
    required this.label,
    required this.action,
    this.doneMessage,
  });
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
              final done = await widget.action();
              final message = widget.doneMessage;
              if (done && message != null && context.mounted) {
                showMessage(context, message);
              }
            } catch (e) {
              if (context.mounted) showMessage(context, actionError(e));
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
    child: Text(busy ? 'Procesando…' : widget.label),
  );
}
