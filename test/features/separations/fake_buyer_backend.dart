import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

http.Response json(Object? body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

/// An error resource of the Web Services, as `{code, message, details}`.
http.Response failure(int status, String code, String message, [String? details]) =>
    json({'code': code, 'message': message, 'details': details}, status);

/// The buyer's Web Services, answering each `METHOD path` (relative to `/api/v1`, query included when the route
/// names one) with what the test set. It records every request, so a test can check what the app sent.
class FakeBuyerBackend {
  final _routes = <String, FutureOr<http.Response> Function(http.Request request)>{};
  final requests = <http.Request>[];

  late final BuyerApi api = BuyerApi(MockClient(_handle));

  void on(String method, String path, Object? body, [int status = 200]) =>
      _routes['$method $path'] = (_) => json(body, status);

  void onRequest(String method, String path, FutureOr<http.Response> Function(http.Request request) handler) =>
      _routes['$method $path'] = handler;

  /// The JSON bodies the app sent to `METHOD path`, oldest first.
  List<dynamic> sent(String method, String path) => [
    for (final request in requests)
      if (request.method == method && _path(request) == path) request.body.isEmpty ? null : jsonDecode(request.body),
  ];

  static String _path(http.Request request) => request.url.path.replaceFirst(RegExp(r'^.*/api/v1/'), '');

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final path = _path(request);
    final query = request.url.query;
    final handler =
        _routes['${request.method} $path${query.isEmpty ? '' : '?$query'}'] ?? _routes['${request.method} $path'];
    if (handler == null) return failure(404, 'NOT_FOUND', 'No route for ${request.method} $path');
    return handler(request);
  }
}

/// The data the buyer registered on an earlier separation, as `GET /buyer-profile` answers them (US-19, Scenario 3).
const registeredBuyerProfile = {
  'documentType': 'DNI',
  'documentNumber': '45678912',
  'fullName': 'Ana Quispe',
  'phone': '987654321',
  'identityDocument': {
    'documentId': '0b7c8d9e-1f20-4a3b-8c4d-5e6f7a8b9c0d',
    'contentType': 'image/jpeg',
    'sizeBytes': 2048,
    'url': 'https://files.inmonode.test/buyer-profiles/7/0b7c8d9e.jpg?signature=test',
    'urlExpiresAt': '2026-11-28T16:10:00Z',
  },
};
