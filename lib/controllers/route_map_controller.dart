import 'package:flutter/foundation.dart';

import '../models/market_location.dart';
import '../models/route_model.dart';
import '../services/route_service.dart';
import '../services/routing_service.dart';

class RouteMapController extends ChangeNotifier {
  RouteMapController({RouteService? routingService})
    : _routingService = routingService ?? ValhallaRoutingService();

  final RouteService _routingService;
  List<RouteModel> routes = const [];
  int selectedRouteIndex = 0;
  bool isLoading = false;
  String? errorMessage;
  bool _disposed = false;
  int _requestId = 0;

  RouteModel? get selectedRoute =>
      routes.isEmpty ? null : routes[selectedRouteIndex];

  Future<void> loadRoutes({
    required double originLatitude,
    required double originLongitude,
    required MarketLocation destination,
  }) async {
    final requestId = ++_requestId;
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      final result = await _routingService.calculateRoutes(
        originLatitude: originLatitude,
        originLongitude: originLongitude,
        destinationLatitude: destination.latitude,
        destinationLongitude: destination.longitude,
      );
      if (_disposed || requestId != _requestId) return;
      routes = List.unmodifiable(result);
      selectedRouteIndex = 0;
    } catch (error) {
      if (_disposed || requestId != _requestId) return;
      routes = const [];
      errorMessage = error.toString().replaceFirst('Bad state: ', '');
    } finally {
      if (!_disposed && requestId == _requestId) {
        isLoading = false;
        _notify();
      }
    }
  }

  void selectRoute(int index) {
    if (index < 0 || index >= routes.length || index == selectedRouteIndex) {
      return;
    }
    selectedRouteIndex = index;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_routingService case final ValhallaRoutingService valhalla) {
      valhalla.close();
    }
    super.dispose();
  }
}
