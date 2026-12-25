import '../models/market.dart';

/// Retrieves agricultural prices from the future backend integration.
abstract interface class MarketService {
  Future<List<Market>> getMarketsForCrop(String cropName);
}
