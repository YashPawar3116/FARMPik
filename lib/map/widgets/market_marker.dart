import 'dart:ui' show Offset;

import 'package:maplibre_gl/maplibre_gl.dart';

import '../../models/market_location.dart';

class MarketMarker {
  const MarketMarker._();

  static CircleOptions circle(MarketLocation market) => CircleOptions(
    geometry: LatLng(market.latitude, market.longitude),
    circleRadius: 11,
    circleColor: '#E66E35',
    circleStrokeColor: '#FFFFFF',
    circleStrokeWidth: 3,
  );

  static SymbolOptions label(MarketLocation market) => SymbolOptions(
    geometry: LatLng(market.latitude, market.longitude),
    textField: market.name,
    textSize: 12,
    textOffset: const Offset(0, 1.6),
    textColor: '#7A351D',
    textHaloColor: '#FFFFFF',
    textHaloWidth: 1.5,
  );
}
