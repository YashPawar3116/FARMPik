class MarketLocation {
  const MarketLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.apmcId,
    this.address,
    this.district,
  });

  final String name;
  final String? apmcId;
  final double latitude;
  final double longitude;
  final String? address;
  final String? district;
}
