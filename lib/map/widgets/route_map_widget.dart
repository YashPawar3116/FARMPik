import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../config/map_config.dart';
import '../../models/route_model.dart';
import '../../services/location_service.dart';
import '../../models/market_location.dart';
import 'farm_marker.dart';
import 'map_controls.dart';
import 'market_marker.dart';
import 'route_legend.dart';

class RouteMapWidget extends StatefulWidget {
  const RouteMapWidget({
    super.key,
    required this.origin,
    required this.market,
    required this.routes,
    required this.selectedRouteIndex,
    required this.gpsLocation,
    required this.tracking,
    required this.onRouteSelected,
    required this.onLocate,
    required this.onToggleTracking,
  });

  final FarmLocation origin;
  final MarketLocation market;
  final List<RouteModel> routes;
  final int selectedRouteIndex;
  final FarmLocation? gpsLocation;
  final bool tracking;
  final ValueChanged<int> onRouteSelected;
  final VoidCallback onLocate;
  final VoidCallback onToggleTracking;

  @override
  State<RouteMapWidget> createState() => _RouteMapWidgetState();
}

class _RouteMapWidgetState extends State<RouteMapWidget> {
  MapLibreMapController? _mapController;
  Circle? _gpsMarker;
  Timer? _loadTimer;
  int _mapInstance = 0;
  bool _styleLoaded = false;
  String? _mapError;

  @override
  void initState() {
    super.initState();
    _startLoadTimer();
  }

  @override
  void didUpdateWidget(covariant RouteMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routes != widget.routes ||
        oldWidget.selectedRouteIndex != widget.selectedRouteIndex) {
      unawaited(_drawRoutes());
    }
    if (oldWidget.gpsLocation != widget.gpsLocation) {
      unawaited(_syncGpsMarker(focus: widget.gpsLocation != null));
    }
  }

  @override
  void dispose() {
    _loadTimer?.cancel();
    _mapController?.onLineTapped.remove(_onLineTapped);
    super.dispose();
  }

  void _startLoadTimer() {
    _loadTimer?.cancel();
    _loadTimer = Timer(MapConfig.routeLoadTimeout, () {
      if (!mounted || _styleLoaded) return;
      setState(() {
        _mapError =
            'The map style did not load. Check your connection and retry.';
      });
    });
  }

  void _retryMap() {
    _mapController?.onLineTapped.remove(_onLineTapped);
    setState(() {
      _mapController = null;
      _gpsMarker = null;
      _styleLoaded = false;
      _mapError = null;
      _mapInstance++;
    });
    _startLoadTimer();
  }

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
    controller.onLineTapped.add(_onLineTapped);
  }

  Future<void> _onStyleLoaded() async {
    _loadTimer?.cancel();
    final controller = _mapController;
    if (!mounted || controller == null) return;
    setState(() {
      _styleLoaded = true;
      _mapError = null;
    });
    try {
      final farmPoint = LatLng(widget.origin.latitude, widget.origin.longitude);
      await controller.addCircle(FarmMarker.circle(farmPoint));
      await controller.addSymbol(FarmMarker.label(farmPoint));
      await controller.addCircle(MarketMarker.circle(widget.market));
      await controller.addSymbol(MarketMarker.label(widget.market));
      await _drawRoutes();
      await _syncGpsMarker(focus: false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _mapError = 'Could not display the map data: $error');
    }
  }

  void _onLineTapped(Line line) {
    final index = line.data?['routeIndex'];
    if (index is int) widget.onRouteSelected(index);
  }

  Future<void> _drawRoutes() async {
    final controller = _mapController;
    if (!_styleLoaded || controller == null) return;
    try {
      await controller.clearLines();
      final indices = List<int>.generate(widget.routes.length, (index) => index)
        ..sort((a, b) {
          if (a == widget.selectedRouteIndex) return 1;
          if (b == widget.selectedRouteIndex) return -1;
          return a.compareTo(b);
        });
      for (final index in indices) {
        final route = widget.routes[index];
        await controller.addLine(
          LineOptions(
            geometry: route.geometry
                .map((point) => LatLng(point.latitude, point.longitude))
                .toList(growable: false),
            lineColor: MapConfig.routeColors[index % MapConfig.routeColors.length],
            lineWidth: index == widget.selectedRouteIndex ? 7 : 4,
            lineOpacity: index == widget.selectedRouteIndex ? 0.96 : 0.72,
            lineJoin: 'round',
          ),
          {'routeIndex': index},
        );
      }
      final selected = widget.selectedRouteIndex < widget.routes.length
          ? widget.routes[widget.selectedRouteIndex]
          : null;
      await _fitCoordinates(
        selected?.geometry ??
            [
              RouteCoordinate(
                latitude: widget.origin.latitude,
                longitude: widget.origin.longitude,
              ),
              RouteCoordinate(
                latitude: widget.market.latitude,
                longitude: widget.market.longitude,
              ),
            ],
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _mapError = 'Could not draw the road routes: $error');
    }
  }

  Future<void> _fitCoordinates(List<RouteCoordinate> points) async {
    final controller = _mapController;
    if (controller == null || points.isEmpty) return;
    var south = points.first.latitude;
    var north = south;
    var west = points.first.longitude;
    var east = west;
    for (final point in points.skip(1)) {
      south = math.min(south, point.latitude);
      north = math.max(north, point.latitude);
      west = math.min(west, point.longitude);
      east = math.max(east, point.longitude);
    }
    if (south == north) {
      south -= 0.01;
      north += 0.01;
    }
    if (west == east) {
      west -= 0.01;
      east += 0.01;
    }
    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(south, west),
          northeast: LatLng(north, east),
        ),
        left: 36,
        top: 60,
        right: 72,
        bottom: MediaQuery.sizeOf(context).height * 0.38,
      ),
      duration: const Duration(milliseconds: 650),
    );
  }

  Future<void> _syncGpsMarker({required bool focus}) async {
    final controller = _mapController;
    final location = widget.gpsLocation;
    if (!_styleLoaded || controller == null || location == null) return;
    final point = LatLng(location.latitude, location.longitude);
    try {
      final marker = _gpsMarker;
      if (marker == null) {
        _gpsMarker = await controller.addCircle(
          CircleOptions(
            geometry: point,
            circleRadius: 8,
            circleColor: '#3578D4',
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: 3,
          ),
        );
      } else {
        await controller.updateCircle(
          marker,
          CircleOptions(geometry: point),
        );
      }
      if (focus) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(point, 14),
          duration: const Duration(milliseconds: 500),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _mapError = 'Could not update the GPS marker: $error');
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      MapLibreMap(
        key: ValueKey(_mapInstance),
        styleString: MapConfig.styleUrl,
        initialCameraPosition: CameraPosition(
          target: LatLng(widget.origin.latitude, widget.origin.longitude),
          zoom: 8.5,
        ),
        onMapCreated: _onMapCreated,
        onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
        rotateGesturesEnabled: true,
        scrollGesturesEnabled: true,
        zoomGesturesEnabled: true,
        tiltGesturesEnabled: true,
        attributionEnabled: true,
        attributionButtonPosition: AttributionButtonPosition.topRight,
      ),
      Positioned(
        top: 52,
        right: 12,
        child: MapControls(
          onZoomIn: () => _mapController?.animateCamera(CameraUpdate.zoomIn()),
          onZoomOut: () =>
              _mapController?.animateCamera(CameraUpdate.zoomOut()),
          onLocate: widget.onLocate,
          onToggleTracking: widget.onToggleTracking,
          tracking: widget.tracking,
        ),
      ),
      if (widget.routes.isNotEmpty)
        Positioned(
          left: 12,
          top: 12,
          child: RouteLegend(
            routes: widget.routes,
            selectedIndex: widget.selectedRouteIndex,
            onSelected: widget.onRouteSelected,
          ),
        ),
      Positioned(
        left: 12,
        bottom: 12,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xEFFFFFFF),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Text(
              '© OpenStreetMap contributors · OpenMapTiles',
              style: TextStyle(color: Color(0xFF34413B), fontSize: 9),
            ),
          ),
        ),
      ),
      if (_mapError != null)
        Positioned(
          left: 20,
          right: 20,
          top: 74,
          child: Material(
            color: const Color(0xFFFFF3E7),
            elevation: 3,
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    Icons.map_outlined,
                    color: Color(0xFF9A5E2E),
                    size: 22,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      _mapError!,
                      style: const TextStyle(
                        color: Color(0xFF6D482C),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _retryMap,
                    tooltip: 'Retry map loading',
                    icon: const Icon(Icons.refresh_rounded),
                    color: const Color(0xFF0A704C),
                  ),
                ],
              ),
            ),
          ),
        ),
      if (!_styleLoaded && _mapError == null)
        const Positioned(
          left: 12,
          top: 12,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xEFFFFFFF),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Padding(
                padding: EdgeInsets.all(10),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0A704C),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
