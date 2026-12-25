import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/route_map_controller.dart';
import '../map/widgets/route_details_sheet.dart';
import '../map/widgets/route_map_widget.dart';
import '../models/market_location.dart';
import '../models/vehicle.dart';
import '../services/external_navigation_service.dart';
import '../services/location_service.dart';
import '../services/vehicle_cost_service.dart';
import '../widgets/page_background.dart';

class RouteMapScreen extends StatefulWidget {
  const RouteMapScreen({
    super.key,
    required this.origin,
    required this.market,
    required this.crop,
    required this.quantity,
    required this.vehicle,
  });

  final FarmLocation origin;
  final MarketLocation market;
  final String crop;
  final double quantity;
  final Vehicle vehicle;

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends State<RouteMapScreen> {
  late final RouteMapController _routeController = RouteMapController()
    ..addListener(_onRouteChanged);
  final _locationService = GeolocatorFarmLocationService();
  final _navigationService = ExternalNavigationService();
  final _costService = const VehicleCostService();
  StreamSubscription<FarmLocation>? _positionSubscription;
  FarmLocation? _gpsLocation;
  String? _gpsError;
  bool _tracking = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRoutes());
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _routeController
      ..removeListener(_onRouteChanged)
      ..dispose();
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRoutes() => _routeController.loadRoutes(
    originLatitude: widget.origin.latitude,
    originLongitude: widget.origin.longitude,
    destination: widget.market,
  );

  Future<void> _locate() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _gpsError = null;
    });
    try {
      final location = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _gpsLocation = location;
        _gpsError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _gpsError = _errorText(error));
      _showMessage(_gpsError!);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _toggleTracking() async {
    if (_tracking) {
      await _positionSubscription?.cancel();
      if (mounted) setState(() => _tracking = false);
      return;
    }
    try {
      await _positionSubscription?.cancel();
      final stream = _locationService.getPositionStream();
      _positionSubscription = stream.listen(
        (location) {
          if (mounted) {
            setState(() {
              _gpsLocation = location;
              _gpsError = null;
            });
          }
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _tracking = false;
            _gpsError = _errorText(error);
          });
          _showMessage(_gpsError!);
        },
      );
      if (mounted) setState(() => _tracking = true);
    } catch (error) {
      if (mounted) {
        setState(() => _gpsError = _errorText(error));
        _showMessage(_gpsError!);
      }
    }
  }

  Future<void> _openMaps() async {
    try {
      await _navigationService.openMarket(widget.market);
    } catch (error) {
      if (mounted) _showMessage(_errorText(error));
    }
  }

  String _errorText(Object error) =>
      error.toString().replaceFirst('Bad state: ', '');

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showMapSettings() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Map settings'),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Style: OpenFreeMap Liberty'),
          SizedBox(height: 8),
          Text('Rotate the map with a two-finger twist gesture.'),
          SizedBox(height: 8),
          Text('Map data © OpenStreetMap contributors and OpenMapTiles.'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  String get _originLabel => switch (widget.origin.source) {
    FarmLocationSource.sample => 'Sample Pune location (not live GPS)',
    FarmLocationSource.gps => 'GPS location',
    FarmLocationSource.manual => 'Selected farm coordinates',
  };

  @override
  Widget build(BuildContext context) => PageBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RouteMapWidget(
                      origin: widget.origin,
                      market: widget.market,
                      routes: _routeController.routes,
                      selectedRouteIndex: _routeController.selectedRouteIndex,
                      gpsLocation: _gpsLocation,
                      tracking: _tracking,
                      onRouteSelected: _routeController.selectRoute,
                      onLocate: _locate,
                      onToggleTracking: _toggleTracking,
                    ),
                  ),
                  DraggableScrollableSheet(
                    initialChildSize: 0.39,
                    minChildSize: 0.24,
                    maxChildSize: 0.82,
                    builder: (context, scrollController) => Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFFDFAF3),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(25),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x24000000),
                            blurRadius: 16,
                            offset: Offset(0, -4),
                          ),
                        ],
                      ),
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(17, 10, 17, 0),
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFD4D0C6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          if (_gpsError != null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _gpsError!,
                                      style: const TextStyle(
                                        color: Color(0xFF6D482C),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _locate,
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          if (_gpsLocation != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _tracking
                                    ? 'Live GPS tracking is on'
                                    : 'GPS fix received; tracking is off',
                                style: const TextStyle(
                                  color: Color(0xFF3578D4),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (_locating)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: LinearProgressIndicator(
                                color: Color(0xFF3578D4),
                              ),
                            ),
                          RouteDetailsSheet(
                            route: _routeController.selectedRoute,
                            market: widget.market,
                            crop: widget.crop,
                            quantity: widget.quantity,
                            vehicle: widget.vehicle,
                            costService: _costService,
                            errorMessage: _routeController.errorMessage,
                            isLoading: _routeController.isLoading,
                            onRetry: _loadRoutes,
                            onOpenMaps: _openMaps,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _header() => Container(
    padding: const EdgeInsets.fromLTRB(7, 4, 12, 10),
    color: const Color(0xFFFDFAF3),
    child: Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
          color: const Color(0xFF073D31),
          tooltip: 'Back',
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Route to ${widget.market.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF073D31),
                  fontFamily: 'serif',
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${widget.crop} · ${widget.quantity.toStringAsFixed(widget.quantity == widget.quantity.roundToDouble() ? 0 : 1)} Q · $_originLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF626967), fontSize: 11),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _showMapSettings,
          icon: const Icon(Icons.tune_rounded),
          color: const Color(0xFF073D31),
          tooltip: 'Map settings',
        ),
      ],
    ),
  );
}
