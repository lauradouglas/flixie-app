import 'package:flixie_app/core/api/api_client.dart';
import '../models/watchlist_opportunity.dart';

class WatchlistOpportunityBatch {
  const WatchlistOpportunityBatch(
      this.items, this.region, this.servicesConfigured);
  final List<WatchlistOpportunity> items;
  final String region;
  final bool servicesConfigured;
}

class WatchlistOpportunityService {
  const WatchlistOpportunityService();
  Future<WatchlistOpportunityBatch> load(List<int> ids) async {
    final data = await ApiClient.post('/users/me/watchlist-opportunities',
        logRequestBody: false, body: {'movieIds': ids});
    return WatchlistOpportunityBatch(
        (data['items'] as List)
            .map((row) =>
                WatchlistOpportunity.fromJson(Map<String, dynamic>.from(row)))
            .toList(),
        data['region'] as String,
        data['servicesConfigured'] as bool);
  }
}
