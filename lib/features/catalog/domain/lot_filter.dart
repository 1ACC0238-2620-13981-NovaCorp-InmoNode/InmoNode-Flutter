import 'package:inmonode/features/catalog/domain/lot.dart';

/// What the buyer looks for among the lots of a project (US-16): a price cap, an area range and a state. A bound
/// left empty does not filter.
class LotFilter {
  final double? maxPrice;
  final double? minArea;
  final double? maxArea;
  final LotStatus? status;

  const LotFilter({this.maxPrice, this.minArea, this.maxArea, this.status});

  bool get isActive => maxPrice != null || minArea != null || maxArea != null || status != null;

  /// The area range reads backwards ("from 150 to 120 m²"), so no lot could meet it.
  bool get hasInvertedArea => minArea != null && maxArea != null && minArea! > maxArea!;

  bool matches(Lot lot) =>
      (maxPrice == null || lot.price <= maxPrice!) &&
      (minArea == null || lot.area >= minArea!) &&
      (maxArea == null || lot.area <= maxArea!) &&
      (status == null || lot.status == status);

  /// The lots that meet every bound, in their order.
  List<Lot> apply(List<Lot> lots) => [
    for (final lot in lots)
      if (matches(lot)) lot,
  ];
}
