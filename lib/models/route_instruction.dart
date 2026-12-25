class RouteInstruction {
  const RouteInstruction({
    required this.text,
    required this.distanceKilometers,
    required this.durationMinutes,
    this.maneuverType,
  });

  final String text;
  final double distanceKilometers;
  final double durationMinutes;
  final int? maneuverType;
}
