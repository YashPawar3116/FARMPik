import 'package:flutter/material.dart';

import '../models/market.dart';
import '../utils/app_theme.dart';

class MarketCard extends StatelessWidget {
  const MarketCard({super.key, required this.market, this.onTap});

  final Market market;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppTheme.panel,
    child: ListTile(
      onTap: onTap,
      leading: const Icon(Icons.storefront, color: AppTheme.violet),
      title: Text(market.name),
      subtitle: Text(market.location),
      trailing: Text(market.priceLabel),
    ),
  );
}
