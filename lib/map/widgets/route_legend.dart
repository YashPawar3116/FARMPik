import 'package:flutter/material.dart';

import '../../config/map_config.dart';
import '../../models/route_model.dart';

class RouteLegend extends StatelessWidget {
  const RouteLegend({
    super.key,
    required this.routes,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<RouteModel> routes;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xF9FFFCF5),
    borderRadius: BorderRadius.circular(16),
    elevation: 2,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Wrap(
        spacing: 5,
        runSpacing: 4,
        children: [
          for (var index = 0; index < routes.length; index++)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelected(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _routeColor(index),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      index == 0 ? 'Best' : 'Alt $index',
                      style: TextStyle(
                        color: const Color(0xFF202522),
                        fontSize: 11,
                        fontWeight: selectedIndex == index
                            ? FontWeight.w800
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

Color routeColor(int index) => _routeColor(index);

Color _routeColor(int index) {
  final value = MapConfig.routeColors[index % MapConfig.routeColors.length];
  return Color(int.parse(value.substring(1), radix: 16) | 0xFF000000);
}
