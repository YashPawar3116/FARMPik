import 'package:flutter/material.dart';

import '../../models/market_location.dart';
import '../../models/route_model.dart';
import '../../models/vehicle.dart';
import '../../services/vehicle_cost_service.dart';
import 'route_instruction_tile.dart';

class RouteDetailsSheet extends StatelessWidget {
  const RouteDetailsSheet({
    super.key,
    required this.route,
    required this.market,
    required this.crop,
    required this.quantity,
    required this.vehicle,
    required this.costService,
    required this.errorMessage,
    required this.isLoading,
    required this.onRetry,
    required this.onOpenMaps,
  });

  final RouteModel? route;
  final MarketLocation market;
  final String crop;
  final double quantity;
  final Vehicle vehicle;
  final VehicleCostService costService;
  final String? errorMessage;
  final bool isLoading;
  final VoidCallback onRetry;
  final VoidCallback onOpenMaps;

  @override
  Widget build(BuildContext context) {
    final selectedRoute = route;
    final fuel = selectedRoute == null
        ? null
        : costService.estimateFuelCost(selectedRoute, vehicle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Route Details',
                style: TextStyle(
                  color: Color(0xFF073D31),
                  fontFamily: 'serif',
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onOpenMaps,
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: const Text('Open in Maps'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF0A704C),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ],
        ),
        Text(
          '$crop  ·  ${quantity.toStringAsFixed(quantity == quantity.roundToDouble() ? 0 : 1)} Q  ·  ${vehicle.type}',
          style: const TextStyle(color: Color(0xFF626967), fontSize: 12),
        ),
        const SizedBox(height: 14),
        if (selectedRoute != null)
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Distance',
                  '${selectedRoute.distanceKilometers.toStringAsFixed(1)} km',
                  Icons.route_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Estimated time',
                  '${selectedRoute.durationMinutes.round()} min',
                  Icons.schedule_rounded,
                ),
              ),
            ],
          ),
        if (selectedRoute != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Fuel cost',
                  fuel == null ? 'Not available' : '₹${fuel.cost.round()}',
                  Icons.local_gas_station_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Toll cost',
                  'Not available',
                  Icons.toll_rounded,
                ),
              ),
            ],
          ),
        ],
        if (selectedRoute == null && errorMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF0D7BF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFF6D482C),
                    fontSize: 12,
                  ),
                ),
                if (!isLoading) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Retry route calculation'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF0A704C),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (isLoading) ...[
          const SizedBox(height: 14),
          const LinearProgressIndicator(
            color: Color(0xFF0A704C),
            backgroundColor: Color(0xFFE6E8E2),
          ),
        ],
        const SizedBox(height: 15),
        const Text(
          'Destination market',
          style: TextStyle(
            color: Color(0xFF073D31),
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        _destinationCard(),
        if (selectedRoute != null) ...[
          const SizedBox(height: 17),
          const Text(
            'Turn-by-turn instructions',
            style: TextStyle(
              color: Color(0xFF073D31),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          if (selectedRoute.instructions.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No turn instructions were provided by Valhalla.',
                style: TextStyle(color: Color(0xFF626967), fontSize: 12),
              ),
            )
          else
            ...selectedRoute.instructions.map(
              (instruction) =>
                  RouteInstructionTile(instruction: instruction),
            ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _metric(String label, String value, IconData icon) => Container(
    constraints: const BoxConstraints(minHeight: 65),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F5EE),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF0A704C)),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF626967),
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF202522),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _destinationCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFE9E5D9)),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 19,
          backgroundColor: Color(0xFFFFEEE4),
          child: Icon(
            Icons.storefront_rounded,
            color: Color(0xFFE66E35),
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                market.name,
                style: const TextStyle(
                  color: Color(0xFF202522),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                [
                  if (market.apmcId != null) 'APMC ${market.apmcId}',
                  if (market.address?.isNotEmpty == true) market.address!,
                  if (market.district?.isNotEmpty == true) market.district!,
                  '${market.latitude.toStringAsFixed(5)}, ${market.longitude.toStringAsFixed(5)}',
                ].join(' · '),
                style: const TextStyle(
                  color: Color(0xFF626967),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
