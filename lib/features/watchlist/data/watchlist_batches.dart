import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/watch_provider.dart';

const watchlistBatchSize = 25;

typedef ProviderTitle = ({String mediaType, int id});

/// Only confirmed results appear in the map. An empty list is a successful
/// lookup, whereas a missing or null result must remain retryable.
Future<Map<ProviderTitle, List<WatchProvider>>> readProviderBatch(
    String region, List<ProviderTitle> titles) async {
  final data = await ApiClient.post('/media/watch-providers/batch',
      logRequestBody: false,
      body: {
        'region': region,
        'titles': [
          for (final title in titles)
            {'mediaType': title.mediaType, 'id': title.id},
        ],
      });
  if (data is! Map || data['region'] != region || data['items'] is! List) {
    throw const FormatException('Invalid watch provider batch');
  }
  final results = <ProviderTitle, List<WatchProvider>>{};
  final requested = titles.toSet();
  for (final item in data['items'] as List) {
    if (item
        case {
          'mediaType': String type,
          'id': int id,
          'providers': Map groups
        }) {
      final title = (mediaType: type, id: id);
      if (!requested.contains(title)) continue;
      if (groups['stream'] is! List ||
          groups['rent'] is! List ||
          groups['buy'] is! List) {
        continue;
      }
      try {
        results[title] = parseWatchProviderOffers(groups);
      } on FormatException {
        // Malformed offers for one title cannot erase the rest of the page.
      } on TypeError {
        // Unexpected fields on a provider are not evidence of availability.
      }
    }
  }
  return results;
}

typedef ClearedFilms = ({Set<int> removed, Set<int> skipped});

/// Never update membership from an incomplete or contradictory receipt.
Future<ClearedFilms> clearWatchedBatch(List<int> movieIds) async {
  final data = await ApiClient.post('/users/me/watchlist/clear-watched',
      logRequestBody: false, body: {'movieIds': movieIds});
  if (data
      case {'removedMovieIds': List removed, 'skippedMovieIds': List skipped}) {
    final remaining = movieIds.toSet();
    if ([...removed, ...skipped]
            .every((id) => id is int && remaining.remove(id)) &&
        remaining.isEmpty) {
      return (
        removed: removed.cast<int>().toSet(),
        skipped: skipped.cast<int>().toSet()
      );
    }
  }
  throw const FormatException('Invalid watched-film removal receipt');
}
