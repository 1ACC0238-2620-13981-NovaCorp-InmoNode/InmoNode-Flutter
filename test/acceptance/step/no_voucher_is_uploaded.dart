import 'package:flutter_test/flutter_test.dart';

import '../support/world.dart';

/// Usage: no voucher is uploaded
Future<void> noVoucherIsUploaded(WidgetTester tester) async {
  final buyer = World.current.buyer;
  expect(buyer.files, isEmpty);
  expect(buyer.separations.expand((separation) => separation.evidences), isEmpty);
}
