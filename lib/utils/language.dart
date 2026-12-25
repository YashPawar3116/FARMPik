import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Shared language choice for native screens and Android service workspace.
final farmMarathi = ValueNotifier<bool>(false);
const _channel = MethodChannel('farmpik/language');
String tr(String english, String marathi) => farmMarathi.value ? marathi : english;

Future<void> initializeFarmLanguage() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    farmMarathi.value = (await _channel.invokeMethod<String>('get')) == 'mr';
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'changed') farmMarathi.value = call.arguments == 'mr';
    });
    farmMarathi.addListener(() {
      _channel.invokeMethod<void>('set', farmMarathi.value ? 'mr' : 'en').catchError((_) {});
    });
  } on PlatformException { /* default English */ }
  on MissingPluginException { /* desktop/test fallback */ }
}
