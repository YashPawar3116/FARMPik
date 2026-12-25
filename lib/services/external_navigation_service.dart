import 'package:url_launcher/url_launcher.dart';

import '../models/market_location.dart';

class ExternalNavigationService {
  Future<void> openMarket(MarketLocation market) async {
    final uri = Uri(
      scheme: 'geo',
      path: '${market.latitude},${market.longitude}',
      queryParameters: {
        'q': '${market.latitude},${market.longitude} (${market.name})',
      },
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('No supported navigation app could open this market.');
    }
  }
}
