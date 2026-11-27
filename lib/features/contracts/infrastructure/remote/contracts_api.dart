import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:inmonode/core/network/api_constants.dart';
import 'package:inmonode/core/network/api_response.dart';
import 'package:inmonode/features/contracts/infrastructure/remote/contract_dtos.dart';

/// Contracts of the finance back office, for `FINANCE_ADMIN` only. It needs the `AuthorizedClient`, which
/// sends the session's access token.
class ContractsApi {
  final http.Client client;

  ContractsApi({required this.client});

  Future<ContractQueuePageDto> getContractsToIssue({required int page, required int limit}) async {
    final queue = await _get('contracts/to-issue?page=$page&limit=$limit');
    return ContractQueuePageDto.fromJson(queue as Map<String, dynamic>);
  }

  /// Answers 202 with the request in process.
  Future<DocumentRequestDto> requestContractDocument(String transactionId) async {
    final request = await _post('reservations/$transactionId/contract/document-requests');
    return DocumentRequestDto.fromJson(request as Map<String, dynamic>);
  }

  /// The request's `statusUrl` is this resource, given from the server root (`/api/v1/document-requests/{id}`);
  /// it is read by its id under [ApiConstants.baseUrl], which already ends in `/api/v1`.
  Future<DocumentRequestDto> getDocumentRequest(String requestId) async {
    return DocumentRequestDto.fromJson(await _get('document-requests/$requestId') as Map<String, dynamic>);
  }

  /// Issues the contract with the PDF the Web Services generated: its document is the request itself.
  Future<void> issueContract(String transactionId, {required String documentId, required int sizeBytes}) async {
    await _post('reservations/$transactionId/contract', {'documentId': documentId, 'sizeBytes': sizeBytes});
  }

  Uri _uri(String path) => Uri.parse('${ApiConstants.baseUrl}/$path');

  Future<dynamic> _get(String path) => _answer(client.get(_uri(path)));

  Future<dynamic> _post(String path, [Map<String, dynamic>? body]) {
    return _answer(
      client.post(_uri(path), headers: ApiConstants.jsonHeaders, body: body == null ? null : jsonEncode(body)),
    );
  }

  Future<dynamic> _answer(Future<http.Response> request) async {
    final response = await guardRequest(request);
    if (!response.isSuccessful) throw response.error;
    return response.bodyBytes.isEmpty ? null : response.json;
  }
}
