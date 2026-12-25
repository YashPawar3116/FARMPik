import 'package:flutter_test/flutter_test.dart';
import 'package:farm_pik/screens/service_workspace.dart';
import 'package:farm_pik/utils/language.dart';

void main() {
  test('service entry preserves Marathi and buyer-demand tab', () {
    farmMarathi.value = true;
    final url = const ServiceWorkspace(module: 'marketplace', tab: 'demands').uri;
    expect(url.scheme, 'https');
    expect(url.queryParameters['module'], 'marketplace');
    expect(url.queryParameters['tab'], 'demands');
    expect(url.queryParameters['lang'], 'mr');
    farmMarathi.value = false;
  });
  test('Sakhi opens as an assistant inside the service workspace', () {
    final url = const ServiceWorkspace(module: 'assistant').uri;
    expect(url.queryParameters['module'], 'assistant');
    expect(url.queryParameters['embed'], '1');
  });
}
