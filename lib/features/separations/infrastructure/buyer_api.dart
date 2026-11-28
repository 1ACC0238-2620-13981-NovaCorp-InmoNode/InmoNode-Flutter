import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:inmonode/core/network/api_constants.dart';
import 'package:inmonode/core/network/api_response.dart';

/// Authenticated buyer operations. The backend remains the authority for ownership and balances.
class BuyerApi {
  final http.Client client;
  BuyerApi(this.client);

  Future<dynamic> get(String path) async {
    final response = await guardRequest(
      client.get(Uri.parse('${ApiConstants.baseUrl}/$path')),
    );
    if (!response.isSuccessful) throw response.error;
    return response.json;
  }

  Future<dynamic> post(
    String path, [
    Map<String, dynamic>? body,
    Map<String, String> headers = const {},
  ]) async {
    final response = await guardRequest(
      client.post(
        Uri.parse('${ApiConstants.baseUrl}/$path'),
        headers: {'Content-Type': 'application/json', ...headers},
        body: body == null ? null : jsonEncode(body),
      ),
    );
    if (!response.isSuccessful) throw response.error;
    return response.bodyBytes.isEmpty ? null : response.json;
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final response = await guardRequest(
      client.put(
        Uri.parse('${ApiConstants.baseUrl}/$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ),
    );
    if (!response.isSuccessful) throw response.error;
    return response.bodyBytes.isEmpty ? null : response.json;
  }

  Future<Uint8List> pdf(String path) async {
    final response = await guardRequest(
      client.get(Uri.parse('${ApiConstants.baseUrl}/$path')),
    );
    if (!response.isSuccessful) throw response.error;
    if (!response.headers['content-type'].toString().contains(
      'application/pdf',
    )) {
      throw const FormatException('El documento todavía no está disponible.');
    }
    return response.bodyBytes;
  }
}
