import 'package:file_saver/file_saver.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/link.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:inmonode/core/network/api_constants.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

/// Downloads the PDF at [path] and saves it as `[baseName].pdf`. Answers false when the user closes the
/// save dialog.
///
/// The browser downloads it. Android shows the system "Save to" dialog (file_selector has no save dialog
/// there, and that dialog needs no storage permission), and iOS the "Save to Files" one.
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

/// Hosts of a backend run on the developer's machine: its file repository answers plain http.
const _localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

/// The link of a document of the Web Services, if it is safe to open: https, or http only on a local
/// development host (the Docker Compose file repository; 10.0.2.2 is that machine seen from the Android
/// emulator, and the iOS simulator reaches it as localhost).
Uri? documentUri(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.scheme == 'https') return uri;
  if (uri.scheme == 'http' && _localHosts.contains(uri.host)) return uri;
  return null;
}

/// Opens a file of the Web Services' file repository: a contract, a voucher or a photo of a document.
///
/// Android and iOS open it in the device's viewer. A browser blocks a tab that a page opens by itself unless
/// the user allowed its pop-ups, so on the Web the file is downloaded instead, like the PDFs of [savePdf].
/// [name] is the downloaded file's name, without its extension; the link's own name by default.
Future<bool> openDocument(String value, {String? name}) async {
  final uri = documentUri(value);
  if (uri == null) {
    throw const FormatException('Enlace de documento inválido.');
  }
  if (kIsWeb) {
    final file = await fetchDocument(uri, name: name);
    await XFile.fromData(
      file.bytes,
      mimeType: file.mimeType,
      name: file.name,
    ).saveTo(file.name);
    return true;
  }
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw const FormatException('No se pudo abrir el documento.');
  }
  return true;
}

/// Reads the file at [uri], named [name] with the extension of the link's own name.
///
/// The links of the file repository are signed for a few minutes, and an expired one is refused.
Future<({String name, Uint8List bytes, String? mimeType})> fetchDocument(
  Uri uri, {
  String? name,
  http.Client? client,
}) async {
  final http.Response response;
  try {
    response = await (client ?? http.Client())
        .get(uri)
        .timeout(ApiConstants.timeout);
  } catch (_) {
    throw const FormatException(
      'No se pudo descargar el documento. Inténtalo nuevamente.',
    );
  }
  if (response.statusCode == 403) {
    throw const FormatException(
      'El enlace del documento venció. Actualiza la página e inténtalo nuevamente.',
    );
  }
  if (response.statusCode != 200) {
    throw const FormatException(
      'No se pudo descargar el documento. Inténtalo nuevamente.',
    );
  }
  return (
    name: documentName(uri, name),
    bytes: response.bodyBytes,
    mimeType: response.headers['content-type'],
  );
}

/// [name] with the extension of the link's file, or the link's file name when there is no [name].
String documentName(Uri uri, String? name) {
  final file = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
  final dot = file.lastIndexOf('.');
  final extension = dot > 0 ? file.substring(dot) : '';
  if (name != null) return '$name$extension';
  return file.isEmpty ? 'documento' : file;
}

/// A button that opens a page of another site, such as the electronic signature provider's.
///
/// On the Web it is a real link: the browser opens it in a new tab even when it blocks the tabs a page opens
/// by itself. Nothing is shown for a link that is not safe to open.
class ExternalLinkButton extends StatelessWidget {
  final String label;
  final String url;
  const ExternalLinkButton({super.key, required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    final uri = documentUri(url);
    if (uri == null) return const SizedBox.shrink();
    return Link(
      uri: uri,
      target: LinkTarget.blank,
      builder: (context, followLink) =>
          OutlinedButton(onPressed: followLink, child: Text(label)),
    );
  }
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
/// [doneMessage] only confirms a real change. Errors are shown instead. The [primary] action of a group is
/// filled; the others are outlined.
class AsyncAction extends StatefulWidget {
  final String label;
  final Future<bool> Function() action;
  final String? doneMessage;
  final bool primary;
  const AsyncAction({
    super.key,
    required this.label,
    required this.action,
    this.doneMessage,
    this.primary = false,
  });
  @override
  State<AsyncAction> createState() => _AsyncActionState();
}

class _AsyncActionState extends State<AsyncAction> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final child = Text(busy ? 'Procesando…' : widget.label);
    final onPressed = busy ? null : run;
    return widget.primary
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);
  }

  Future<void> run() async {
    setState(() => busy = true);
    try {
      final done = await widget.action();
      final message = widget.doneMessage;
      if (done && message != null && mounted) {
        showMessage(context, message);
      }
    } catch (e) {
      if (mounted) showMessage(context, actionError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
