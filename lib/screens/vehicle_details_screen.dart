import 'package:flutter/material.dart';

import '../widgets/page_background.dart';

class VehicleDetailsScreen extends StatelessWidget {
  const VehicleDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) => PageBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: const Center(child: Text('Vehicle details')),
    ),
  );
}
