import 'dart:convert';

import 'package:farm_pik/controllers/route_map_controller.dart';
import 'package:farm_pik/models/market_location.dart';
import 'package:farm_pik/models/route_model.dart';
import 'package:farm_pik/models/vehicle.dart';
import 'package:farm_pik/services/route_service.dart';
import 'package:farm_pik/services/routing_service.dart';
import 'package:farm_pik/services/vehicle_cost_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const _encodedRoute = '_{jib@_hmzkC_pR_pR';

void main() {
  group('ValhallaRoutingService', () {
    test(
      'requests driving alternatives and parses route geometry/details',
      () async {
        final client = _FakeClient(
          jsonEncode({
            'trip': _trip(distance: 10, time: 1200),
            'alternates': [
              {'trip': _trip(distance: 12, time: 1500)},
            ],
          }),
        );
        final service = ValhallaRoutingService(
          client: client,
          endpoint: 'https://valhalla.example.test',
        );

        final routes = await service.calculateRoutes(
          originLatitude: 18.52,
          originLongitude: 73.85,
          destinationLatitude: 18.53,
          destinationLongitude: 73.86,
        );

        final request = jsonDecode(client.requestBody!) as Map<String, dynamic>;
        expect(client.requestedUri!.path, '/route');
        expect(request['costing'], 'auto');
        expect(request['alternates'], 2);
        expect(request['locations'], [
          {'lat': 18.52, 'lon': 73.85, 'type': 'break'},
          {'lat': 18.53, 'lon': 73.86, 'type': 'break'},
        ]);
        expect(routes, hasLength(2));
        expect(routes.first.distanceKilometers, 10);
        expect(routes.first.durationMinutes, 20);
        expect(routes.first.geometry.first.latitude, closeTo(18.52, 0.000001));
        expect(routes.first.geometry.last.longitude, closeTo(73.86, 0.000001));
        expect(routes.first.instructions.single.text, 'Continue on the road');
        expect(routes.last.distanceKilometers, 12);
        service.close();
      },
    );

    test('normalizes a configured route URL with a trailing slash', () async {
      final client = _FakeClient(
        jsonEncode({'trip': _trip(distance: 10, time: 1200)}),
      );
      final service = ValhallaRoutingService(
        client: client,
        endpoint: 'https://valhalla.example.test/route/',
      );

      await service.calculateRoutes(
        originLatitude: 18.52,
        originLongitude: 73.85,
        destinationLatitude: 18.53,
        destinationLongitude: 73.86,
      );

      expect(client.requestedUri!.path, '/route');
      service.close();
    });

    test('decodes polyline6 and rejects incomplete geometry', () {
      final points = ValhallaRoutingService.decodePolyline6(_encodedRoute);

      expect(points, hasLength(2));
      expect(points.first.latitude, closeTo(18.52, 0.000001));
      expect(points.first.longitude, closeTo(73.85, 0.000001));
      expect(points.last.latitude, closeTo(18.53, 0.000001));
      expect(points.last.longitude, closeTo(73.86, 0.000001));
      expect(
        () => ValhallaRoutingService.decodePolyline6(''),
        throwsFormatException,
      );
    });

    test('reports unconfigured routing rather than returning a fake route', () {
      final service = ValhallaRoutingService(endpoint: '');

      expect(
        () => service.calculateRoutes(
          originLatitude: 18.52,
          originLongitude: 73.85,
          destinationLatitude: 18.53,
          destinationLongitude: 73.86,
        ),
        throwsA(isA<RoutingConfigurationException>()),
      );
      service.close();
    });

    test('uses the selected vehicle mileage and fuel type', () {
      const costs = VehicleCostService();
      const route = RouteModel(
        distanceKilometers: 10,
        durationMinutes: 20,
        geometry: [
          RouteCoordinate(latitude: 18.52, longitude: 73.85),
          RouteCoordinate(latitude: 18.53, longitude: 73.86),
        ],
        instructions: [],
      );
      const dieselVehicle = Vehicle(
        type: 'Pickup',
        mileageKmPerLitre: 5,
        fuelType: 'diesel',
      );

      final estimate = costs.estimateFuelCost(route, dieselVehicle);
      expect(estimate?.litres, 2);
      expect(estimate?.cost, 190);
      expect(
        costs.estimateFuelCost(
          route,
          const Vehicle(type: 'Pickup', fuelType: 'unknown'),
        ),
        isNull,
      );
    });
  });

  test('selecting an alternative updates the route controller state', () async {
    const first = RouteModel(
      distanceKilometers: 10,
      durationMinutes: 20,
      geometry: [
        RouteCoordinate(latitude: 18.52, longitude: 73.85),
        RouteCoordinate(latitude: 18.53, longitude: 73.86),
      ],
      instructions: [],
    );
    const second = RouteModel(
      distanceKilometers: 12,
      durationMinutes: 25,
      geometry: [
        RouteCoordinate(latitude: 18.52, longitude: 73.85),
        RouteCoordinate(latitude: 18.54, longitude: 73.87),
      ],
      instructions: [],
    );
    final service = _FixedRouteService([first, second]);
    final controller = RouteMapController(routingService: service);
    addTearDown(controller.dispose);

    await controller.loadRoutes(
      originLatitude: 18.52,
      originLongitude: 73.85,
      destination: const MarketLocation(
        name: 'Manchar',
        latitude: 19.0,
        longitude: 73.94,
      ),
    );
    controller.selectRoute(1);

    expect(controller.selectedRoute, same(second));
    expect(controller.selectedRouteIndex, 1);
    expect(service.callCount, 1);
  });
}

Map<String, dynamic> _trip({required double distance, required int time}) => {
  'summary': {'length': distance, 'time': time},
  'legs': [
    {
      'shape': _encodedRoute,
      'summary': {'length': distance, 'time': time},
      'maneuvers': [
        {
          'instruction': 'Continue on the road',
          'length': distance,
          'time': time,
          'type': 1,
        },
      ],
    },
  ],
};

class _FakeClient extends http.BaseClient {
  _FakeClient(this.responseBody);

  final String responseBody;
  Uri? requestedUri;
  String? requestBody;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestedUri = request.url;
    requestBody = (request as http.Request).body;
    return http.StreamedResponse(Stream.value(utf8.encode(responseBody)), 200);
  }
}

class _FixedRouteService implements RouteService {
  _FixedRouteService(this.routes);

  final List<RouteModel> routes;
  int callCount = 0;

  @override
  Future<List<RouteModel>> calculateRoutes({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  }) async {
    callCount++;
    return routes;
  }
}
