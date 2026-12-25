import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/constants.dart';
import '../utils/language.dart';

final farmNavigator = GlobalKey<NavigatorState>();
final farmRoute = ValueNotifier<String>('intro');

class FarmRouteObserver extends NavigatorObserver {
  void _update(Route<dynamic>? route) {
    // Defer until the Navigator finishes building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      farmRoute.value = route?.settings.name == '/' ? 'intro' : route?.settings.name ?? 'native';
    });
  }
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(previousRoute);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _update(newRoute);
}

Future<void> openWorkspace(BuildContext context, String module, {String? tab}) =>
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'workspace'),
      builder: (_) => ServiceWorkspace(module: module, tab: tab),
    ));

class ServiceWorkspace extends StatelessWidget {
  const ServiceWorkspace({super.key, required this.module, this.tab});
  final String module;
  final String? tab;

  Uri get uri => Uri.parse(AppConstants.backendBaseUrl).replace(
    path: '/', queryParameters: {
      'module': module, 'lang': farmMarathi.value ? 'mr' : 'en',
      'embed': '1', if (tab != null) 'tab': tab!,
    },
  );

  @override
  Widget build(BuildContext context) {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Scaffold(
      backgroundColor: const Color(0xFFFDFAF3),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075A43),
        foregroundColor: Colors.white,
        title: Text(module == 'assistant' ? tr('Sakhi','सखी') : 'FARMPik'),
        actions: [
          IconButton(
            tooltip: tr('Open in browser','ब्राउझरमध्ये उघडा'),
            icon: const Icon(Icons.open_in_browser_rounded),
            onPressed: () async {
              final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Unable to open the service','सेवा उघडता आली नाही'))));
              }
            },
          ),
        ],
      ),
      body: SafeArea(top: false, child: isAndroid
        ? AndroidView(
            viewType: 'farmpik/workspace',
            creationParams: {'url': uri.toString()},
            creationParamsCodec: const StandardMessageCodec(),
          )
        : Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.agriculture_rounded, size: 56, color: Color(0xFF075A43)),
              const SizedBox(height: 16),
              Text(tr('Open FARMPik services in your browser.','ब्राउझरमध्ये FARMPik सेवा उघडा.'), textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF073D31))),
              const SizedBox(height: 14),
              FilledButton(onPressed: () => launchUrl(uri, mode: LaunchMode.externalApplication),
                child: Text(tr('Continue','पुढे जा'))),
            ]),
          ))),
      ),
    );
  }
}
