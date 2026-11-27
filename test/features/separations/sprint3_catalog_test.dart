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
    await buyer.remember('reservation-a');
    await buyer.remember('reservation-a');
    expect(await buyer.read(), ['reservation-a']);
    expect(await const RecentSeparations(2).read(), isEmpty);
  });
}
