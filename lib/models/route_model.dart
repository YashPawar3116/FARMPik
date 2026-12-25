import 'route_instruction.dart';

class RouteCoordinate {
  const RouteCoordinate({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  List<double> toGeoJsonCoordinates() => [longitude, latitude];
}

class RouteModel {
  const RouteModel({
    required this.distanceKilometers,
    required this.durationMinutes,
    required this.geometry,
    required this.instructions,
    this.label,
  });

  final String? label;
  final double distanceKilometers;
  final double durationMinutes;
  final List<RouteCoordinate> geometry;
  final List<RouteInstruction> instructions;

  Map<String, Object> toGeoJson() => {
    'type': 'Feature',
    'properties': {'label': label},
    'geometry': {
      'type': 'LineString',
      'coordinates': geometry.map((point) => point.toGeoJsonCoordinates()).toList(),
    },
  };
}
