import 'package:flutter/material.dart';

class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onLocate,
    required this.onToggleTracking,
    required this.tracking,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onLocate;
  final VoidCallback onToggleTracking;
  final bool tracking;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _button(Icons.add_rounded, 'Zoom in', onZoomIn),
      const SizedBox(height: 7),
      _button(Icons.remove_rounded, 'Zoom out', onZoomOut),
      const SizedBox(height: 7),
      _button(Icons.my_location_rounded, 'Current location', onLocate),
      const SizedBox(height: 7),
      _button(
        tracking ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded,
        tracking ? 'Stop live tracking' : 'Start live tracking',
        onToggleTracking,
        selected: tracking,
      ),
    ],
  );

  Widget _button(
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    bool selected = false,
  }) => Material(
    color: selected ? const Color(0xFF0A704C) : Colors.white,
    elevation: 3,
    borderRadius: BorderRadius.circular(14),
    child: IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      color: selected ? Colors.white : const Color(0xFF173B30),
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
    ),
  );
}
