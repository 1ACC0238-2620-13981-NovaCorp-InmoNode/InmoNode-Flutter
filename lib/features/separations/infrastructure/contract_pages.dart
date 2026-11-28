import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:inmonode/core/network/api_constants.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:pdfx/pdfx.dart';

/// One page of a contract, drawn as an image.
class ContractPage {
  final ImageProvider image;

  /// Width over height of the page.
  final double aspectRatio;

  const ContractPage({required this.image, required this.aspectRatio});
}

/// Draws the pages of a contract from its PDF link.
typedef ContractDrawer = Future<List<ContractPage>> Function(String url);

/// Downloads the contract PDF at [url] and draws each page, so the app can show it whole (US-22). The link is
/// a signed one of the file repository: it carries its own permission, so no session header is sent.
///
/// Android and iOS draw with their own PDF engine; the web, with the pdf.js that `web/index.html` loads.
Future<List<ContractPage>> drawContractPages(String url) async {
  final uri = documentUri(url);
  if (uri == null) throw const FormatException('Enlace de documento inválido.');
  final http.Response response;
  try {
    response = await http.get(uri).timeout(ApiConstants.timeout);
  } on Exception {
    throw const FormatException('No se pudo descargar el contrato. Revisa tu conexión e inténtalo de nuevo.');
  }
  if (response.statusCode != 200) {
    throw const FormatException('No se pudo descargar el contrato. Inténtalo de nuevo.');
  }
  final document = await PdfDocument.openData(response.bodyBytes);
  try {
    return [for (var number = 1; number <= document.pagesCount; number++) await _draw(document, number)];
  } finally {
    await document.close();
  }
}

Future<ContractPage> _draw(PdfDocument document, int number) async {
  final page = await document.getPage(number);
  try {
    // Twice the size of the page in points keeps the text sharp on dense screens.
    final image = await page.render(
      width: page.width * 2,
      height: page.height * 2,
      format: PdfPageImageFormat.png,
      backgroundColor: '#FFFFFF',
    );
    if (image == null) throw const FormatException('No se pudo mostrar el contrato.');
    return ContractPage(image: MemoryImage(image.bytes), aspectRatio: page.width / page.height);
  } finally {
    await page.close();
  }
}
