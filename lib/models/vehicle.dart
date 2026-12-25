class Vehicle {
  const Vehicle({
    required this.type,
    this.capacityQuintals,
    this.registrationNumber,
    this.mileageKmPerLitre,
    this.fuelType,
  });

  final String type;
  final double? capacityQuintals;
  final String? registrationNumber;
  final double? mileageKmPerLitre;
  final String? fuelType;
}
