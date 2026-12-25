import 'package:flutter/material.dart';

import 'screens/intro_screen.dart';
import 'utils/app_theme.dart';
import 'screens/service_workspace.dart';
import 'widgets/sakhi_launcher.dart';
import 'utils/language.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeFarmLanguage();
  runApp(const FarmPikApp());
}

class FarmPikApp extends StatelessWidget {
  const FarmPikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FARMPik',
      theme: AppTheme.dark,
      navigatorKey: farmNavigator,
      navigatorObservers: [FarmRouteObserver()],
      home: const IntroScreen(),
      builder: (context, child) => Stack(children: [
        Positioned.fill(child: child ?? const SizedBox.shrink()),
        const SakhiLauncher(),
      ]),
    );
  }
}
