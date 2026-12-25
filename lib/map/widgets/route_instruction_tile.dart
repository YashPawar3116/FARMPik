import 'package:flutter/material.dart';

import '../../models/route_instruction.dart';

class RouteInstructionTile extends StatelessWidget {
  const RouteInstructionTile({super.key, required this.instruction});

  final RouteInstruction instruction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.turn_right_rounded,
          size: 20,
          color: Color(0xFF0A704C),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                instruction.text,
                style: const TextStyle(
                  color: Color(0xFF202522),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (instruction.distanceKilometers > 0) ...[
                const SizedBox(height: 3),
                Text(
                  '${instruction.distanceKilometers.toStringAsFixed(1)} km'
                  '${instruction.durationMinutes > 0 ? '  ·  ${instruction.durationMinutes.round()} min' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF626967),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
