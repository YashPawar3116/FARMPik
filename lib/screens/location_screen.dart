import 'package:flutter/material.dart';

import '../widgets/page_background.dart';

class LocationScreen extends StatelessWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context) => PageBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: const Center(child: Text('Set farm location')),
    ),
  );
}
