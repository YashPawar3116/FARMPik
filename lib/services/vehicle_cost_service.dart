import '../models/route_model.dart';
import '../models/vehicle.dart';

class FuelCostEstimate {
  const FuelCostEstimate({
    required this.litres,
    required this.cost,
    required this.pricePerLitre,
  });

  final double litres;
  final double cost;
  final double pricePerLitre;
}

class VehicleCostService {
  const VehicleCostService({
    this.fuelPricesPerLitre = const {'diesel': 95, 'cng': 75},
  });

  final Map<String, double> fuelPricesPerLitre;

  FuelCostEstimate? estimateFuelCost(RouteModel route, Vehicle vehicle) {
    final mileage = vehicle.mileageKmPerLitre;
    final fuelType = vehicle.fuelType?.toLowerCase();
    if (mileage == null ||
        !mileage.isFinite ||
        mileage <= 0 ||
        fuelType == null) {
      return null;
    }
    final price = fuelPricesPerLitre[fuelType];
    if (price == null || !price.isFinite || price < 0) return null;
    final litres = route.distanceKilometers / mileage;
    return FuelCostEstimate(
      litres: litres,
      cost: litres * price,
      pricePerLitre: price,
    );
  }
}
