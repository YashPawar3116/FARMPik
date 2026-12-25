import 'package:flutter/material.dart';

import '../../services/api_service.dart';

class MarketRoutePalette {
  const MarketRoutePalette._();

  static const _colors = [
    Color(0xFF168653),
    Color(0xFF2878D0),
    Color(0xFFE98A27),
    Color(0xFFD94C4C),
    Color(0xFF8354B8),
    Color(0xFF1497A5),
    Color(0xFFD04C91),
    Color(0xFF8A6B32),
    Color(0xFF638A32),
    Color(0xFF4F647D),
    Color(0xFFAB5B35),
    Color(0xFF58652B),
  ];

  static const _mapColors = [
    '#168653',
    '#2878D0',
    '#E98A27',
    '#D94C4C',
    '#8354B8',
    '#1497A5',
    '#D04C91',
    '#8A6B32',
    '#638A32',
    '#4F647D',
    '#AB5B35',
    '#58652B',
  ];

  static int colorIndex(List<MarketQuote> markets, int marketIndex) {
    if (marketIndex <= 0) return 0;
    final nearestIndex = markets.isEmpty
        ? -1
        : markets.indexed.reduce((nearest, current) {
            return current.$2.distanceKm < nearest.$2.distanceKm
                ? current
                : nearest;
          }).$1;
    if (marketIndex == nearestIndex) return 1;
    var colorIndex = 2;
    for (var index = 1; index < markets.length; index++) {
      if (index == nearestIndex) continue;
      if (index == marketIndex) return colorIndex;
      colorIndex++;
    }
    return marketIndex % _colors.length;
  }

  static Color colorFor(List<MarketQuote> markets, int marketIndex) =>
      _colors[colorIndex(markets, marketIndex) % _colors.length];

  static String mapColorFor(List<MarketQuote> markets, int marketIndex) =>
      _mapColors[colorIndex(markets, marketIndex) % _mapColors.length];
}
