import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/network/api_constants.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/contracts/domain/contract_draft.dart';
import 'package:inmonode/features/contracts/domain/contract_rejection.dart';
import 'package:inmonode/features/contracts/infrastructure/contract_issuing_repository_impl.dart';
import 'package:inmonode/features/contracts/infrastructure/remote/contracts_api.dart';

http.Response answer(Object? body, [int status = 200]) {
  return http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});
}

/// `DocumentRequestResource`, as the Web Services answer it.
Map<String, Object?> documentRequest({String status = 'READY'}) {
  return {
    'requestId': '7b0f4c1e-1111-4a5b-9c2d-0123456789ab',
    'kind': 'CONTRACT',
    'reference': '0c9d7a52-2222-4b5c-8d3e-0123456789ab',
    'status': status,
    'requestedAt': '2026-11-27T22:15:00Z',
    'completedAt': status == 'READY' ? '2026-11-27T22:15:04Z' : null,
    'sizeBytes': status == 'READY' ? 48213 : null,
    'downloadUrl': status == 'READY' ? 'https://files.test/contract.pdf' : null,
    'downloadUrlExpiresAt': status == 'READY' ? '2026-11-27T22:25:04Z' : null,
    'failureCode': null,
    'statusUrl': '/api/v1/document-requests/7b0f4c1e-1111-4a5b-9c2d-0123456789ab',
  };
}

void main() {
  final base = Uri.parse(ApiConstants.baseUrl);

  ContractIssuingRepositoryImpl repository(Future<http.Response> Function(http.Request request) handler) {
    return ContractIssuingRepositoryImpl(api: ContractsApi(client: MockClient(handler)));
  }

  test('reads a page of the queue with its buyer, lot and co-owner', () async {
    late Uri asked;
    final contracts = repository((request) async {
      asked = request.url;
      return answer({
        'items': [
          {
            'reservationId': 12,
            'transactionId': '0c9d7a52-2222-4b5c-8d3e-0123456789ab',
            'buyerId': 4,
            'buyerEmail': 'comprador@example.test',
            'projectId': 1,
            'projectName': 'Villa del Sol',
            'lotId': 2,
            'lotCode': 'A-02',
            'initialAmount': 6200.00,
            'currency': 'PEN',
            'verifiedAt': '2026-11-27T22:15:00Z',
            'coOwner': {'fullName': 'Ana Torres', 'documentType': 'DNI', 'documentNumber': '45678912'},
            'buyer': {'documentType': 'DNI', 'documentNumber': '70123456', 'fullName': 'Luis Quispe', 'phone': '987654321'},
          },
        ],
        'totalCount': 21,
        'page': 2,
        'limit': 20,
      });
    });

    final page = await contracts.getContractsToIssue(page: 2, limit: 20);

    expect(asked.path, '${base.path}/contracts/to-issue');
    expect(asked.queryParameters, {'page': '2', 'limit': '20'});
    final contract = page.items.single;
    expect(contract.transactionId, '0c9d7a52-2222-4b5c-8d3e-0123456789ab');
    expect(contract.lotCode, 'A-02');
    expect(contract.initialAmount, 6200);
    expect(contract.verifiedAt, DateTime.utc(2026, 11, 27, 22, 15));
    expect(contract.coOwner?.documentNumber, '45678912');
    // The data the buyer registered before separating, which the generated contract names them by (US-19).
    expect(contract.buyer?.fullName, 'Luis Quispe');
    expect(contract.buyer?.documentType, 'DNI');
    expect(contract.buyer?.documentNumber, '70123456');
    expect(page.hasPrevious, isTrue);
    expect(page.hasNext, isFalse);
  });

  test('asks for the PDF and reads it again by its id under the base URL', () async {
    final asked = <String>[];
    final contracts = repository((request) async {
      asked.add('${request.method} ${request.url.path}');
      return request.method == 'POST' ? answer(documentRequest(status: 'PROCESSING'), 202) : answer(documentRequest());
    });

    final requested = await contracts.requestDraft('0c9d7a52-2222-4b5c-8d3e-0123456789ab');
    final ready = await contracts.getDraft(requested.requestId);

    expect(requested.isProcessing, isTrue);
    expect(ready.isReady, isTrue);
    expect(ready.sizeBytes, 48213);
    // The statusUrl is given from the server root; reading it under the base URL must not repeat /api/v1.
    expect(asked, [
      'POST ${base.path}/reservations/0c9d7a52-2222-4b5c-8d3e-0123456789ab/contract/document-requests',
      'GET ${base.path}/document-requests/7b0f4c1e-1111-4a5b-9c2d-0123456789ab',
    ]);
  });

  test('issues the contract with the request as its document and the size of the PDF', () async {
    late http.Request sent;
    final contracts = repository((request) async {
      sent = request;
      return answer({'contractId': 3}, 201);
    });
    const draft = ContractDraft(
      requestId: '7b0f4c1e-1111-4a5b-9c2d-0123456789ab',
      status: ContractDraftStatus.ready,
      sizeBytes: 48213,
    );

    await contracts.issue('0c9d7a52-2222-4b5c-8d3e-0123456789ab', draft);

    expect(sent.method, 'POST');
    expect(sent.url.path, '${base.path}/reservations/0c9d7a52-2222-4b5c-8d3e-0123456789ab/contract');
    expect(jsonDecode(sent.body), {'documentId': '7b0f4c1e-1111-4a5b-9c2d-0123456789ab', 'sizeBytes': 48213});
  });

  test('turns the refusals the back office can act on into rejections', () async {
    Future<Object?> refusal(String code, int status) async {
      final contracts = repository((request) async => answer({'code': code, 'message': 'x'}, status));
      try {
        await contracts.requestDraft('tx-1');
        return null;
      } catch (e) {
        return e;
      }
    }

    expect(await refusal('CONTRACT_CONFLICT', 409), isA<ContractAlreadyIssued>());
    expect(await refusal('BUSINESS_RULE_VIOLATION', 422), isA<ReservationNotIssuable>());
    expect(await refusal('RESERVATION_NOT_FOUND', 404), isA<ReservationNotFound>());
    expect(await refusal('CONTRACT_FILE_NOT_UPLOADED', 400), isA<ContractFileMissing>());
    expect(await refusal('DOCUMENT_REQUEST_NOT_FOUND', 404), isA<ContractDraftNotFound>());
    expect(await refusal('INTERNAL_ERROR', 500), isA<ApiException>());
  });
}
