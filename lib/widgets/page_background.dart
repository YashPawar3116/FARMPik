import 'package:flutter/material.dart';

const pageBackgroundAsset = 'assets/images/background.png';

class PageBackground extends StatelessWidget {
  const PageBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(pageBackgroundAsset, fit: BoxFit.cover),
      child,
    ],
  );
}
