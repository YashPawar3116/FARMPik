import '../models/route_model.dart';

abstract interface class RouteService {
  Future<List<RouteModel>> calculateRoutes({
    required double originLatitude,
    required double originLongitude,
    required double destinationLatitude,
    required double destinationLongitude,
  });
}
