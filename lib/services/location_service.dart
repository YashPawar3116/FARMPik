import 'package:geolocator/geolocator.dart';

class FarmLocation {
  const FarmLocation({
    required this.latitude,
    required this.longitude,
    this.source = FarmLocationSource.manual,
  });

  final double latitude;
  final double longitude;
  final FarmLocationSource source;
}

enum FarmLocationSource { sample, manual, gps }

abstract interface class LocationService {
  Future<FarmLocation> getCurrentLocation();
  Stream<FarmLocation> getPositionStream();
}

class GeolocatorFarmLocationService implements LocationService {
  @override
  Future<FarmLocation> getCurrentLocation() async {
    await _ensurePermission();

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return FarmLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      source: FarmLocationSource.gps,
    );
  }

  @override
  Stream<FarmLocation> getPositionStream() async* {
    await _ensurePermission();
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 20,
      ),
    ).map(
      (position) => FarmLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        source: FarmLocationSource.gps,
      ),
    );
  }

  Future<void> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Turn on device location services and retry.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission was denied. Allow it and retry.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission is blocked. Enable it in app settings and retry.',
      );
    }
  }
}
