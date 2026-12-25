import 'dart:ui' show Offset;

import 'package:maplibre_gl/maplibre_gl.dart';

class FarmMarker {
  const FarmMarker._();

  static CircleOptions circle(LatLng point) => CircleOptions(
    geometry: point,
    circleRadius: 10,
    circleColor: '#0A704C',
    circleStrokeColor: '#FFFFFF',
    circleStrokeWidth: 3,
  );

  static SymbolOptions label(LatLng point) => SymbolOptions(
    geometry: point,
    textField: 'Farm',
    textSize: 12,
    textOffset: const Offset(0, 1.5),
    textColor: '#073D31',
    textHaloColor: '#FFFFFF',
    textHaloWidth: 1.5,
  );
}
