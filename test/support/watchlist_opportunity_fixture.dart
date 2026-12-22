import 'dart:convert';
import 'package:http/http.dart' as http;

/// Quiet, completely checked baselines for tests focused on other watchlist behavior.
http.Response? watchlistOpportunityFixtureResponse(http.Request request,
    {String region = 'GB'}) {
  if (request.url.path != '/users/me/watchlist-opportunities') return null;
  if (request.method != 'POST') {
    throw StateError('Expected POST for opportunity fixtures.');
  }
  final ids = (jsonDecode(request.body)['movieIds'] as List).cast<int>();
  if (ids.isEmpty || ids.length > 25) {
    throw StateError('Expected a bounded fixture batch.');
  }
  return http.Response(
      jsonEncode({
        'region': region,
        'servicesConfigured': true,
        'items': [
          for (final id in ids)
            {
              'movieId': id,
              'onServices': false,
              'providers': [],
              'recentProviders': [],
              'cinemaDate': null,
              'cinemaChecked': true
            },
        ]
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'});
}
