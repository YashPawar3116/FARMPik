import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:farm_pik/services/api_service.dart';
import 'package:farm_pik/utils/constants.dart';

void main() {
  test('defaults every build to the deployed market API', () {
    expect(AppConstants.backendBaseUrl, 'https://farmpik.onrender.com');
  });

  test('health check calls GET /health and validates the response', () async {
    final service = ProfitLossApiService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/health');
        return http.Response('{"status":"ok"}', 200);
      }),
    );
    addTearDown(service.close);

    await service.checkHealth();
  });

  test('location validation sends the backend request shape', () async {
    final service = ProfitLossApiService(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/markets/location-check');
        expect(jsonDecode(request.body), {
          'latitude': 18.5204,
          'longitude': 73.8567,
        });
        return http.Response('{"nearest_apmc":"Pune","distance_km":3.79}', 200);
      }),
    );
    addTearDown(service.close);

    await service.validateFarmLocation(latitude: 18.5204, longitude: 73.8567);
  });

  test(
    'market comparison sends the backend schema and parses live fields',
    () async {
      final service = ProfitLossApiService(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/markets/compare');
          expect(jsonDecode(request.body), {
            'crop': 'onion',
            'quantity_quintals': 55.0,
            'latitude': 18.5204,
            'longitude': 73.8567,
            'vehicle_type': 'tractor',
            'ownership': 'own',
            'mileage_kmpl': 5.0,
            'fuel_type': 'diesel',
          });
          return http.Response(
            jsonEncode({
              'markets': [
                {
                  'apmc_name': 'Manchar',
                  'apmc_code': '011',
                  'district': 'Pune',
                  'latitude': 19.0012,
                  'longitude': 73.9374,
                  'address': 'Manchar, Maharashtra',
                  'distance_km': 64.11,
                  'route_duration_min': 56.8,
                  'price_per_quintal_rs': 4370.0,
                  'transport_cost_avg_rs': 2436.0,
                  'transport_cost_min_rs': 2200.0,
                  'transport_cost_max_rs': 2600.0,
                  'net_profit_avg_rs': 237914.0,
                  'net_profit_min_rs': 237000.0,
                  'net_profit_max_rs': 238500.0,
                  'route_path': [
                    [18.5204, 73.8567],
                    [18.75, 73.9],
                    [19.0012, 73.9374],
                  ],
                  'price_history': [
                    {'date': '08/11/2026', 'modal_price': 4370.0},
                  ],
                },
              ],
              'fetched_at': '2026-11-14T06:59:14.366682+00:00',
            }),
            200,
          );
        }),
      );
      addTearDown(service.close);

      final result = await _compare(service);

      expect(result.markets, hasLength(1));
      expect(result.markets.single.name, 'Manchar');
      expect(result.markets.single.pricePerQuintal, 4370);
      expect(result.markets.single.netProfit, 237914);
      expect(result.markets.single.transportCostMin, 2200);
      expect(result.markets.single.transportCostMax, 2600);
      expect(result.markets.single.netProfitMin, 237000);
      expect(result.markets.single.netProfitMax, 238500);
      expect(result.markets.single.routePath, hasLength(3));
      expect(result.markets.single.routePath[1].latitude, 18.75);
      expect(result.markets.single.routePath[1].longitude, 73.9);
      expect(result.markets.single.priceHistory.single.label, '08/11/2026');
      expect(result.markets.single.location?.apmcId, '011');
      expect(result.markets.single.location?.latitude, 19.0012);
      expect(result.markets.single.location?.longitude, 73.9374);
      expect(result.markets.single.location?.address, 'Manchar, Maharashtra');
      expect(result.fetchedAt, '2026-11-14T06:59:14.366682+00:00');
    },
  );

  test('empty market response is surfaced as a no-results state', () async {
    final service = ProfitLossApiService(
      client: MockClient(
        (_) async => http.Response(
          '{"markets":[],"fetched_at":"2026-11-14T00:00:00Z"}',
          200,
        ),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      _compare(service),
      throwsA(isA<NoMarketResultsException>()),
    );
  });

  test('backend no-price response is surfaced as a no-results state', () async {
    final service = ProfitLossApiService(
      client: MockClient(
        (_) async => http.Response(
          '{"detail":"No live price data was returned for this selection."}',
          422,
        ),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      _compare(service),
      throwsA(isA<NoMarketResultsException>()),
    );
  });

  test('DNS failures explain the actual connectivity problem', () async {
    final service = ProfitLossApiService(
      client: MockClient(
        (_) async => throw http.ClientException(
          "Failed host lookup: 'farmpik.onrender.com'",
        ),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      _compare(service),
      throwsA(
        predicate<Object>(
          (error) =>
              error.toString().contains('DNS') &&
              error.toString().contains('farmpik.onrender.com'),
        ),
      ),
    );
  });
}

Future<MarketSearchResult> _compare(ProfitLossApiService service) =>
    service.findBestMarkets(
      crop: 'onion',
      quantity: 55,
      vehicle: 'tractor',
      ownership: 'own',
      latitude: 18.5204,
      longitude: 73.8567,
      mileage: 5,
      fuelType: 'diesel',
    );
