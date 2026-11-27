import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

void main() {
  test(
    'separation submits the selected quotation and preserves conflict errors',
    () async {
      final api = BuyerApi(
        MockClient((request) async {
          expect(request.url.path, endsWith('/lots/9/separation-requests'));
          expect(jsonDecode(request.body), {'quotationId': 12});
          return http.Response(
            jsonEncode({
              'code': 'LOT_CONFLICT',
              'message': 'Lote no disponible',
            }),
            409,
          );
        }),
      );
      await expectLater(
        api.post('lots/9/separation-requests', {'quotationId': 12}),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
      );
    },
  );
  test(
    'PDF download refuses a JSON response rather than saving it as a document',
    () async {
      final api = BuyerApi(
        MockClient(
          (_) async => http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      await expectLater(
        api.pdf('quotations/12/download'),
        throwsFormatException,
      );
    },
  );
  test('acknowledgment supports an empty successful response', () async {
    final api = BuyerApi(MockClient((_) async => http.Response('', 204)));
    expect(await api.post('contracts/12/acknowledgment'), isNull);
  });
}
