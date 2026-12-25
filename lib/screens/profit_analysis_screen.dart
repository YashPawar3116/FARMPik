import 'package:flutter/material.dart';

import '../widgets/page_background.dart';

class ProfitAnalysisScreen extends StatelessWidget {
  const ProfitAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context) => PageBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: const Center(child: Text('Profit analysis')),
    ),
  );
}
