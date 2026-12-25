import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../config/map_config.dart';
import '../../models/route_model.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import 'market_route_palette.dart';

class MarketRoutesMapWidget extends StatefulWidget {
  const MarketRoutesMapWidget({
    super.key,
    required this.origin,
    required this.markets,
    required this.selectedIndex,
    required this.onMarketSelected,
  });

  final FarmLocation origin;
  final List<MarketQuote> markets;
  final int selectedIndex;
  final ValueChanged<int> onMarketSelected;

  @override
  State<MarketRoutesMapWidget> createState() => _MarketRoutesMapWidgetState();
}

class _MarketRoutesMapWidgetState extends State<MarketRoutesMapWidget> {
  MapLibreMapController? _mapController;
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
  void didUpdateWidget(covariant MarketRoutesMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markets != widget.markets ||
        oldWidget.selectedIndex != widget.selectedIndex) {
      unawaited(_drawRoutes(fitSelected: true));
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
        _mapError = 'Map tiles did not load. Check your connection and retry.';
      });
    });
  }

  void _retryMap() {
    _mapController?.onLineTapped.remove(_onLineTapped);
    setState(() {
      _mapController = null;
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

  void _onLineTapped(Line line) {
    final index = line.data?['marketIndex'];
    if (index is int) widget.onMarketSelected(index);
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
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(widget.origin.latitude, widget.origin.longitude),
          circleRadius: 9,
          circleColor: '#174F3A',
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 3,
        ),
      );
      for (var index = 0; index < widget.markets.length; index++) {
        final location = widget.markets[index].location;
        if (location == null) continue;
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(location.latitude, location.longitude),
            circleRadius: 7,
            circleColor: MarketRoutePalette.mapColorFor(widget.markets, index),
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: 2,
          ),
        );
      }
      await _drawRoutes(fitSelected: false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _mapError = 'Could not display market routes: $error');
    }
  }

  Future<void> _drawRoutes({required bool fitSelected}) async {
    final controller = _mapController;
    if (!_styleLoaded || controller == null) return;
    try {
      await controller.clearLines();
      final validIndices = [
        for (var index = 0; index < widget.markets.length; index++)
          if (widget.markets[index].routePath.length >= 2) index,
      ];
      validIndices.sort((a, b) {
        if (a == widget.selectedIndex) return 1;
        if (b == widget.selectedIndex) return -1;
        return a.compareTo(b);
      });
      for (final index in validIndices) {
        final market = widget.markets[index];
        await controller.addLine(
          LineOptions(
            geometry: market.routePath
                .map((point) => LatLng(point.latitude, point.longitude))
                .toList(growable: false),
            lineColor: MarketRoutePalette.mapColorFor(widget.markets, index),
            lineWidth: index == widget.selectedIndex ? 6 : 3.5,
            lineOpacity: index == widget.selectedIndex ? 0.96 : 0.76,
            lineJoin: 'round',
          ),
          {'marketIndex': index},
        );
      }
      await _fitCoordinates(fitSelected: fitSelected);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _mapError = 'Could not draw the returned road routes: $error',
      );
    }
  }

  Future<void> _fitCoordinates({required bool fitSelected}) async {
    final controller = _mapController;
    if (controller == null) return;
    final selectedPath = widget.selectedIndex < widget.markets.length
        ? widget.markets[widget.selectedIndex].routePath
        : const <RouteCoordinate>[];
    final points = fitSelected && selectedPath.length >= 2
        ? selectedPath
        : [
            for (final market in widget.markets)
              if (market.routePath.length >= 2) ...market.routePath,
            if (widget.markets.every((market) => market.routePath.length < 2))
              RouteCoordinate(
                latitude: widget.origin.latitude,
                longitude: widget.origin.longitude,
              ),
            if (widget.markets.every((market) => market.routePath.length < 2))
              for (final market in widget.markets)
                if (market.location != null)
                  RouteCoordinate(
                    latitude: market.location!.latitude,
                    longitude: market.location!.longitude,
                  ),
          ];
    if (points.isEmpty) return;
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
        left: 28,
        top: 45,
        right: 68,
        bottom: 36,
      ),
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Stack(
      children: [
        MapLibreMap(
          key: ValueKey(_mapInstance),
          styleString: MapConfig.styleUrl,
          initialCameraPosition: CameraPosition(
            target: LatLng(widget.origin.latitude, widget.origin.longitude),
            zoom: 8,
          ),
          onMapCreated: _onMapCreated,
          onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
          rotateGesturesEnabled: true,
          scrollGesturesEnabled: true,
          zoomGesturesEnabled: true,
          tiltGesturesEnabled: false,
          attributionEnabled: true,
          attributionButtonPosition: AttributionButtonPosition.topRight,
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: () =>
                      _mapController?.animateCamera(CameraUpdate.zoomIn()),
                  tooltip: 'Zoom in',
                  icon: const Icon(Icons.add_rounded),
                  color: const Color(0xFF174F3A),
                ),
                IconButton(
                  onPressed: () =>
                      _mapController?.animateCamera(CameraUpdate.zoomOut()),
                  tooltip: 'Zoom out',
                  icon: const Icon(Icons.remove_rounded),
                  color: const Color(0xFF174F3A),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 10,
          bottom: 10,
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
            left: 16,
            right: 16,
            top: 58,
            child: Material(
              color: const Color(0xFFFFF3E7),
              elevation: 3,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.map_outlined, color: Color(0xFF9A5E2E)),
                    const SizedBox(width: 8),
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
          const Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: Color(0x66FFFFFF),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0A704C),
                  ),
                ),
              ),
            ),
          ),
        if (_styleLoaded &&
            widget.markets.every((market) => market.routePath.length < 2))
          Positioned(
            left: 16,
            right: 64,
            top: 12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xEFFFFFFF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                  'Road geometry is not available in the live API response yet.',
                  style: TextStyle(
                    color: Color(0xFF6D482C),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
