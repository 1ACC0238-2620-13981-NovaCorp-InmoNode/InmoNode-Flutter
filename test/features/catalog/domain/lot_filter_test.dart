import 'package:flutter_test/flutter_test.dart';
import 'package:inmonode/features/catalog/domain/lot.dart';
import 'package:inmonode/features/catalog/domain/lot_filter.dart';

Lot lot(String code, double area, double price, [LotStatus status = LotStatus.available]) =>
    Lot(id: code.hashCode, code: code, area: area, price: price, currency: 'PEN', status: status);

void main() {
  final lots = [lot('A-01', 110, 40000), lot('A-02', 120, 45000), lot('A-03', 150, 52000), lot('A-04', 160, 62000)];

  test('an area range keeps the lots between its bounds, both included (US-16, Scenario 1)', () {
    const filter = LotFilter(minArea: 120, maxArea: 150);

    expect(filter.apply(lots).map((lot) => lot.code), ['A-02', 'A-03']);
    expect(filter.isActive, isTrue);
  });

  test('every bound narrows the same list', () {
    const filter = LotFilter(minArea: 120, maxPrice: 50000, status: LotStatus.available);

    expect(filter.apply([...lots, lot('A-05', 130, 46000, LotStatus.sold)]).map((lot) => lot.code), ['A-02']);
  });

  test('a range that matches no lot leaves nothing to show (US-16, Scenario 2)', () {
    expect(const LotFilter(minArea: 300).apply(lots), isEmpty);
  });

  test('a backwards range is told apart, since no lot could ever meet it', () {
    const filter = LotFilter(minArea: 150, maxArea: 120);

    expect(filter.hasInvertedArea, isTrue);
    expect(filter.apply(lots), isEmpty);
    expect(const LotFilter(minArea: 120, maxArea: 120).hasInvertedArea, isFalse);
  });

  test('without bounds every lot is shown and the plan is not greyed', () {
    const filter = LotFilter();

    expect(filter.isActive, isFalse);
    expect(filter.apply(lots), hasLength(4));
  });
}
