import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/map_config.dart';
import '../models/route_instruction.dart';
import '../models/route_model.dart';
import 'route_service.dart';

class RoutingConfigurationException implements Exception {
  const RoutingConfigurationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class NoRouteException implements Exception {
  const NoRouteException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ValhallaRoutingService implements RouteService {
  ValhallaRoutingService({http.Client? client, String? endpoint})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? MapConfig.valhallaApiUrl;

  final http.Client _client;
  final String _endpoint;

  @override
  Future<List<RouteModel>> calculateRoutes({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    final uri = _routeUri();
    late final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'locations': [
                {'lat': originLatitude, 'lon': originLongitude, 'type': 'break'},
                {
                  'lat': destinationLatitude,
                  'lon': destinationLongitude,
                  'type': 'break',
                },
              ],
              'costing': 'auto',
              'directions_options': {'units': 'kilometers'},
              'alternates': 2,
            }),
          )
          .timeout(const Duration(seconds: 45));
    } on TimeoutException {
      throw StateError('The routing service took too long to respond.');
    } on http.ClientException {
      throw StateError(
        'The routing service is unavailable. Check your Valhalla deployment.',
      );
    }

    if (response.statusCode != 200) {
      throw StateError(
        'Valhalla route request failed (HTTP ${response.statusCode}).',
      );
    }

    final decoded = _decodeObject(response.body);
    final trips = <Map<String, dynamic>>[];
    final primary = decoded['trip'];
    if (primary is Map<String, dynamic>) trips.add(primary);
    final alternates = decoded['alternates'];
    if (alternates is List) {
      for (final alternate in alternates) {
        if (alternate is! Map<String, dynamic>) continue;
        final trip = alternate['trip'];
        if (trip is Map<String, dynamic>) trips.add(trip);
      }
    }
    if (trips.isEmpty) {
      throw const NoRouteException(
        'Valhalla did not find a drivable route between these locations.',
      );
    }

    final routes = <RouteModel>[];
    for (final trip in trips.take(3)) {
      routes.add(_parseTrip(trip, 'Route ${routes.length + 1}'));
    }
    return routes;
  }

  Uri _routeUri() {
    final configured = _endpoint.trim();
    if (configured.isEmpty) {
      throw const RoutingConfigurationException(
        'Routing is not configured. Set VALHALLA_API_URL to your self-hosted Valhalla /route endpoint.',
      );
    }
    final parsed = Uri.tryParse(configured);
    if (parsed == null ||
        !parsed.hasAuthority ||
        (parsed.scheme != 'https' && parsed.scheme != 'http')) {
      throw const RoutingConfigurationException(
        'VALHALLA_API_URL must be an absolute HTTP or HTTPS URL.',
      );
    }
    final basePath = parsed.path.replaceFirst(RegExp(r'/+$'), '');
    if (basePath.endsWith('/route')) return parsed.replace(path: basePath);
    return parsed.replace(path: '$basePath/route');
  }

  Map<String, dynamic> _decodeObject(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('Valhalla returned an invalid response.');
  }

  RouteModel _parseTrip(Map<String, dynamic> trip, String label) {
    final rawLegs = trip['legs'];
    if (rawLegs is! List || rawLegs.isEmpty) {
      throw const FormatException('Valhalla returned a route without legs.');
    }
    final geometry = <RouteCoordinate>[];
    final instructions = <RouteInstruction>[];
    var legDistance = 0.0;
    var legDurationSeconds = 0.0;
    for (final rawLeg in rawLegs) {
      if (rawLeg is! Map<String, dynamic>) {
        throw const FormatException('Valhalla returned an invalid route leg.');
      }
      final shape = rawLeg['shape'];
      if (shape is! String || shape.isEmpty) {
        throw const FormatException('Valhalla returned a route without geometry.');
      }
      final legGeometry = decodePolyline6(shape);
      if (geometry.isNotEmpty &&
          legGeometry.isNotEmpty &&
          geometry.last.latitude == legGeometry.first.latitude &&
          geometry.last.longitude == legGeometry.first.longitude) {
        geometry.addAll(legGeometry.skip(1));
      } else {
        geometry.addAll(legGeometry);
      }

      final summary = rawLeg['summary'];
      if (summary is Map<String, dynamic>) {
        legDistance += _number(summary['length']);
        legDurationSeconds += _number(summary['time']);
      }
      final maneuvers = rawLeg['maneuvers'];
      if (maneuvers is List) {
        for (final rawManeuver in maneuvers) {
          if (rawManeuver is! Map<String, dynamic>) continue;
          final text = rawManeuver['instruction'];
          if (text is! String || text.trim().isEmpty) continue;
          instructions.add(
            RouteInstruction(
              text: text,
              distanceKilometers: _number(rawManeuver['length']),
              durationMinutes: _number(rawManeuver['time']) / 60,
              maneuverType: rawManeuver['type'] is int
                  ? rawManeuver['type'] as int
                  : null,
            ),
          );
        }
      }
    }

    final summary = trip['summary'];
    final summaryMap = summary is Map<String, dynamic> ? summary : null;
    final distance = summaryMap == null
        ? legDistance
        : _number(summaryMap['length']);
    final durationSeconds = summaryMap == null
        ? legDurationSeconds
        : _number(summaryMap['time']);
    if (geometry.length < 2 || distance <= 0 || durationSeconds <= 0) {
      throw const FormatException('Valhalla returned incomplete route data.');
    }
    return RouteModel(
      label: label,
      distanceKilometers: distance,
      durationMinutes: durationSeconds / 60,
      geometry: List.unmodifiable(geometry),
      instructions: List.unmodifiable(instructions),
    );
  }

  double _number(Object? value) {
    if (value is! num || !value.isFinite || value < 0) return 0;
    return value.toDouble();
  }

  void close() => _client.close();

  static List<RouteCoordinate> decodePolyline6(String encoded) {
    var index = 0;
    var latitude = 0;
    var longitude = 0;
    final points = <RouteCoordinate>[];

    int decodeComponent() {
      var result = 0;
      var shift = 0;
      var chunk = 0;
      do {
        if (index >= encoded.length || shift > 30) {
          throw const FormatException('Valhalla returned invalid polyline6 geometry.');
        }
        chunk = encoded.codeUnitAt(index++) - 63;
        if (chunk < 0 || chunk > 63) {
          throw const FormatException('Valhalla returned invalid polyline6 geometry.');
        }
        result |= (chunk & 0x1f) << shift;
        shift += 5;
      } while (chunk >= 0x20);
      return result.isOdd ? -(result >> 1) : result >> 1;
    }

    while (index < encoded.length) {
      latitude += decodeComponent();
      longitude += decodeComponent();
      points.add(
        RouteCoordinate(
          latitude: latitude / 1000000,
          longitude: longitude / 1000000,
        ),
      );
    }
    if (points.length < 2) {
      throw const FormatException('Valhalla returned invalid polyline6 geometry.');
    }
    return List.unmodifiable(points);
  }
}
