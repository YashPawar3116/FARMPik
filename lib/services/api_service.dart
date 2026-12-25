import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/market_location.dart';
import '../models/route_model.dart';
import '../utils/constants.dart';

class MarketQuote {
  const MarketQuote({
    required this.name,
    required this.distanceKm,
    required this.durationMin,
    required this.pricePerQuintal,
    required this.transportCost,
    required this.netProfit,
    required this.district,
    required this.priceHistory,
    this.transportCostMin,
    this.transportCostMax,
    this.netProfitMin,
    this.netProfitMax,
    this.routePath = const [],
    this.routeStops = const [],
    this.apmcCode,
    this.latitude,
    this.longitude,
    this.address,
  });

  final String name;
  final String district;
  final double distanceKm;
  final double? durationMin;
  final double pricePerQuintal;
  final double transportCost;
  final double netProfit;
  final double? transportCostMin;
  final double? transportCostMax;
  final double? netProfitMin;
  final double? netProfitMax;
  final List<PricePoint> priceHistory;
  final List<RouteCoordinate> routePath;
  final List<String> routeStops;
  final String? apmcCode;
  final double? latitude;
  final double? longitude;
  final String? address;

  MarketLocation? get location {
    final lat = latitude;
    final lon = longitude;
    if (lat == null || lon == null || !lat.isFinite || !lon.isFinite) {
      return null;
    }
    return MarketLocation(
      name: name,
      apmcId: apmcCode,
      latitude: lat,
      longitude: lon,
      address: address,
      district: district.isEmpty ? null : district,
    );
  }

  factory MarketQuote.fromJson(Map<String, dynamic> json) => MarketQuote(
    name: json['apmc_name'] as String,
    district: (json['district'] ?? '') as String,
    distanceKm: (json['distance_km'] as num).toDouble(),
    durationMin: (json['route_duration_min'] as num?)?.toDouble(),
    pricePerQuintal: (json['price_per_quintal_rs'] as num).toDouble(),
    transportCost: (json['transport_cost_avg_rs'] as num).toDouble(),
    netProfit: (json['net_profit_avg_rs'] as num).toDouble(),
    transportCostMin: (json['transport_cost_min_rs'] as num?)?.toDouble(),
    transportCostMax: (json['transport_cost_max_rs'] as num?)?.toDouble(),
    netProfitMin: (json['net_profit_min_rs'] as num?)?.toDouble(),
    netProfitMax: (json['net_profit_max_rs'] as num?)?.toDouble(),
    routePath: _routePathFromJson(json['route_path']),
    routeStops: ((json['route_stops'] as List<dynamic>?) ?? const [])
        .whereType<String>()
        .where((stop) => stop.trim().isNotEmpty)
        .toList(growable: false),
    apmcCode: json['apmc_code']?.toString(),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    address: json['address']?.toString(),
    priceHistory: ((json['price_history'] as List<dynamic>?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(PricePoint.fromJson)
        .toList(growable: false),
  );
}

List<RouteCoordinate> _routePathFromJson(Object? value) {
  if (value is! List) return const [];
  final coordinates = <RouteCoordinate>[];
  for (final item in value) {
    if (item is! List || item.length < 2) continue;
    final latitude = item[0];
    final longitude = item[1];
    if (latitude is! num || longitude is! num) continue;
    final lat = latitude.toDouble();
    final lon = longitude.toDouble();
    if (!lat.isFinite ||
        !lon.isFinite ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      continue;
    }
    coordinates.add(RouteCoordinate(latitude: lat, longitude: lon));
  }
  return List.unmodifiable(coordinates);
}

class PricePoint {
  const PricePoint({required this.label, required this.price});

  final String label;
  final double price;

  factory PricePoint.fromJson(Map<String, dynamic> json) => PricePoint(
    label: (json['date'] ?? '').toString(),
    price: (json['modal_price'] as num).toDouble(),
  );
}

class MarketSearchResult {
  const MarketSearchResult({required this.markets, required this.fetchedAt});
  final List<MarketQuote> markets;
  final String fetchedAt;
}

class NoMarketResultsException implements Exception {
  const NoMarketResultsException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Client for the FARMPik FastAPI service. It never fabricates market rates.
class ProfitLossApiService {
  ProfitLossApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Future<void> checkHealth() async {
    _ensureBackendConfigured();
    late http.Response response;
    try {
      response = await _client
          .get(Uri.parse('${AppConstants.backendBaseUrl}/health'))
          .timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw StateError('The market service took too long to respond.');
    } on http.ClientException catch (error) {
      throw StateError(_connectionError(error));
    }

    if (response.statusCode != 200) {
      throw StateError(
        _errorDetail(response, 'Market service health check failed.'),
      );
    }
    final body = _decodeObject(response.body);
    if (body['status'] != 'ok') {
      throw StateError('Market service health check failed.');
    }
  }

  Future<void> validateFarmLocation({
    required double latitude,
    required double longitude,
  }) async {
    _ensureBackendConfigured();
    late http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(
              '${AppConstants.backendBaseUrl}/api/v1/markets/location-check',
            ),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'latitude': latitude, 'longitude': longitude}),
          )
          .timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw StateError('Could not verify the device location.');
    } on http.ClientException catch (error) {
      throw StateError(_connectionError(error));
    }

    if (response.statusCode != 200) {
      throw StateError(_errorDetail(response, 'Location is not supported.'));
    }
    final body = _decodeObject(response.body);
    if (body['nearest_apmc'] is! String || body['distance_km'] is! num) {
      throw StateError('The market service returned an invalid response.');
    }
  }

  Future<MarketSearchResult> findBestMarkets({
    required String crop,
    required double quantity,
    required String vehicle,
    required String ownership,
    required double latitude,
    required double longitude,
    double? mileage,
    double? rentPerKm,
    String? fuelType,
  }) async {
    _ensureBackendConfigured();
    late http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('${AppConstants.backendBaseUrl}/api/v1/markets/compare'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'crop': crop,
              'quantity_quintals': quantity,
              'latitude': latitude,
              'longitude': longitude,
              'vehicle_type': vehicle,
              'ownership': ownership,
              'mileage_kmpl': ?mileage,
              'rent_per_km': ?rentPerKm,
              'fuel_type': ?fuelType,
            }),
          )
          .timeout(AppConstants.requestTimeout);
    } on TimeoutException {
      throw StateError(
        'The market service took too long to respond. Please try again.',
      );
    } on http.ClientException catch (error) {
      throw StateError(_connectionError(error));
    }
    if (response.statusCode != 200) {
      final detail = _errorDetail(
        response,
        'Could not load live market data. Please try again.',
      );
      if (response.statusCode == 422 && _isNoMarketDataDetail(detail)) {
        throw NoMarketResultsException(detail);
      }
      throw StateError(detail);
    }

    final body = _decodeObject(response.body);
    final rawMarkets = body['markets'];
    final fetchedAt = body['fetched_at'];
    if (rawMarkets is! List || fetchedAt is! String || fetchedAt.isEmpty) {
      throw StateError('The market service returned an invalid response.');
    }
    final markets = rawMarkets
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw StateError(
              'The market service returned an invalid response.',
            );
          }
          return MarketQuote.fromJson(item);
        })
        .toList(growable: false);
    if (markets.isEmpty) {
      throw const NoMarketResultsException(
        'No live markets were returned for this selection.',
      );
    }
    return MarketSearchResult(markets: markets, fetchedAt: fetchedAt);
  }

  void close() => _client.close();

  Map<String, dynamic> _decodeObject(String responseBody) {
    try {
      final body = jsonDecode(responseBody);
      if (body is Map<String, dynamic>) return body;
    } on FormatException {
      throw StateError('The market service returned an invalid response.');
    }
    throw StateError('The market service returned an invalid response.');
  }

  String _errorDetail(http.Response response, String fallback) {
    try {
      final body = _decodeObject(response.body);
      return (body['detail'] ?? fallback).toString();
    } on StateError {
      return fallback;
    }
  }

  String _connectionError(http.ClientException error) {
    final message = error.message.toLowerCase();
    if (message.contains('failed host lookup') ||
        message.contains('name or service not known') ||
        message.contains('no address associated with hostname')) {
      final host =
          Uri.tryParse(AppConstants.backendBaseUrl)?.host ??
          'the configured market service';
      return 'Could not resolve $host (DNS). Check your device network/DNS settings and retry.';
    }
    return 'Could not reach the configured market service. Check your internet connection and retry.';
  }

  bool _isNoMarketDataDetail(String detail) =>
      detail == 'No live price data was returned for this selection.' ||
      detail == 'No price data for nearby APMCs' ||
      detail.startsWith('No APMC markets were found within');

  void _ensureBackendConfigured() {
    if (AppConstants.backendBaseUrl.isEmpty) {
      throw StateError('This build has no market API URL configured.');
    }
  }
}
