class Market {
  const Market({
    required this.name,
    required this.location,
    this.pricePerQuintal,
  });

  final String name;
  final String location;
  final double? pricePerQuintal;

  String get priceLabel => pricePerQuintal == null
      ? 'Price unavailable'
      : '₹${pricePerQuintal!.toStringAsFixed(0)}/q';
}
