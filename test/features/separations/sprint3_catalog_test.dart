import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/infrastructure/remote/lot_dto.dart';
import 'package:inmonode/features/separations/infrastructure/recent_separations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('GeoJSON preserves irregular vertices for the cadastral map', () {
    final dto = LotDto.fromFeature({'id': 1, 'properties': {'code': 'A-1', 'area': 120, 'price': 45000, 'status': 'AVAILABLE'}, 'geometry': {'type': 'Polygon', 'coordinates': [[[0,0],[2,0],[1,3],[0,0]]]}});
    expect(dto.boundary, [[0.0,0.0],[2.0,0.0],[1.0,3.0],[0.0,0.0]]);
  });
  test('recent separations remain isolated between buyer accounts', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const buyer = RecentSeparations(1);
    const separation = RecentSeparation(transactionId: 'reservation-a', lotCode: 'A-02');
    await buyer.remember(separation);
    await buyer.remember(separation);
    final read = await buyer.read();
    expect(read.map((entry) => entry.transactionId), ['reservation-a']);
    expect(read.single.lotCode, 'A-02');
    expect(await const RecentSeparations(2).read(), isEmpty);
  });
  test('recent separations keep the entries saved before they had a lot code', () async {
    FlutterSecureStorage.setMockInitialValues({'buyer.1.separations': '["reservation-old"]'});
    const buyer = RecentSeparations(1);
    await buyer.remember(const RecentSeparation(transactionId: 'reservation-new', lotCode: 'B-01'));
    final read = await buyer.read();
    expect(read.map((entry) => entry.transactionId), ['reservation-new', 'reservation-old']);
    expect(read.last.lotCode, isNull);
  });
}
