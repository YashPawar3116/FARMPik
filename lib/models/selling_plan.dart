import 'crop.dart';
import 'market.dart';
import 'vehicle.dart';

class SellingPlan {
  const SellingPlan({
    required this.crop,
    required this.market,
    this.vehicle,
    this.quantityQuintals,
  });

  final Crop crop;
  final Market market;
  final Vehicle? vehicle;
  final double? quantityQuintals;
}
