import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/taste/data/taste_swipe_service.dart';
import 'package:flixie_app/features/taste/models/discovery_film.dart';

const discoveryFilms = [
  DiscoveryFilm(
      movieId: 965150,
      title: 'Aftersun',
      year: 2022,
      genres: ['Drama'],
      posterPath: '/fixture-aftersun.jpg',
      overview:
          'Years later, a daughter revisits a summer holiday with her father.'),
  DiscoveryFilm(
      movieId: 329865,
      title: 'Arrival',
      year: 2016,
      genres: ['Science fiction'],
      posterPath: '/fixture-arrival.jpg',
      overview:
          'A linguist searches for meaning when mysterious spacecraft arrive on Earth.'),
  DiscoveryFilm(
      movieId: 419430,
      title: 'Get Out',
      year: 2017,
      genres: ['Thriller'],
      posterPath: '/fixture-get-out.jpg',
      overview:
          'A weekend with his girlfriend’s family takes a disturbing turn.'),
  DiscoveryFilm(
      movieId: 77,
      title: 'Memento',
      year: 2000,
      genres: ['Mystery'],
      posterPath: '/fixture-memento.jpg',
      overview:
          'A man uses notes and photographs to pursue a mystery he cannot remember.'),
  DiscoveryFilm(
      movieId: 38,
      title: 'Eternal Sunshine of the Spotless Mind',
      year: 2004,
      genres: ['Romance'],
      posterPath: '/fixture-eternal-sunshine.jpg',
      overview: 'A couple try to erase the memories of their relationship.'),
];

/// Fictional local API; production adapter builds all requests. No real account or Firebase.
class SwipeApiFixture {
  final requests = <http.Request>[];
  final choices = <int, String?>{}, revisions = <int, String>{};
  final _previous = <int, String?>{};
  int writes = 0;
  final watchInputs = <Map<String, dynamic>>[];
  final watchReceipts = <String, Map<String, dynamic>>{};
  bool failWatch = false, loseWatchResponse = false;
  Completer<void>? metadataGate;

  bool failNext = false;
  bool loseNextResponse = false;
  Completer<void>? gate;
  late final client = MockClient((request) async {
    requests.add(request);
    http.Response json(Object? data, [int status = 200]) =>
        http.Response(jsonEncode(data), status,
            headers: {'content-type': 'application/json'});
    if (request.method == 'GET' && request.url.path.startsWith('/movies/id/')) {
      await metadataGate?.future;
      final film = discoveryFilms.firstWhere(
          (f) => f.movieId == int.parse(request.url.pathSegments.last));
      return json({
        'id': film.movieId,
        'title': film.title,
        'releaseDate': '${film.year}-01-01',
        'status': 'Released'
      });
    }
    if (request.method == 'POST' &&
        request.url.path == '/watch-requests/log-watch') {
      final input = jsonDecode(request.body) as Map<String, dynamic>;
      watchInputs.add(input);
      if (failWatch) return json({'message': 'Fixture unavailable'}, 503);
      final receipt = watchReceipts.putIfAbsent(
          input['draftId'] as String,
          () => {
                ...input,
                'id': 'fixture-watch-${watchReceipts.length}',
                'removed': false,
              });
      if (loseWatchResponse) {
        loseWatchResponse = false;
        throw TimeoutException('Fixture lost the watch acknowledgement');
      }
      return json(receipt);
    }
    if (!request.url.path.startsWith('/users/fixture/taste-swipes')) {
      throw StateError('Unexpected fixture API: ${request.url.path}');
    }

    if (request.method == 'GET') {
      return json({
        'items': [
          for (final f in discoveryFilms)
            if (choices[f.movieId] == null)
              {
                'movieId': f.movieId,
                'title': f.title,
                'posterPath': f.posterPath,
                'overview': f.overview,
                'year': f.year,
                'genres': f.genres,
                'revision': revisions[f.movieId],
              }
        ]
      });
    }
    if (request.method != 'PUT') {
      throw StateError('Swipes must not write ratings, watches or favourites.');
    }
    await gate?.future;
    if (failNext) {
      failNext = false;
      return json({'message': 'Fixture unavailable'}, 503);
    }
    final input = jsonDecode(request.body) as Map<String, dynamic>;
    final segments = request.url.pathSegments;
    final id = int.parse(segments[3]);
    final operation = input['operationId'] as String;
    if (revisions[id] != operation) {
      if (input['expectedRevision'] != revisions[id]) {
        return json({'message': 'Stale preference'}, 409);
      }
      if (request.url.path.endsWith('/undo')) {
        choices[id] = _previous[id];
        _previous[id] = null;
      } else {
        _previous[id] = choices[id];
        choices[id] = input['choice'] as String;
      }
      revisions[id] = operation;
      writes++;
    }
    if (loseNextResponse) {
      loseNextResponse = false;
      throw TimeoutException('Fixture lost the acknowledgement');
    }
    return json(
        {'movieId': id, 'choice': choices[id], 'revision': revisions[id]});
  });
}

class SwipeMemoryService extends TasteSwipeService {
  final calls = <({
    String user,
    int film,
    DiscoveryReaction reaction,
    String operation,
    String? expected,
    bool undo
  })>[];
  Completer<DiscoveryReceipt>? gate;
  bool fail = false;
  final watches = <({String user, LogMovieWatchRequest request})>[];
  Completer<MovieWatchEntry>? watchGate;
  bool failWatch = false;
  @override
  Future<MovieWatchEntry> logWatch(
      String userId, LogMovieWatchRequest request) async {
    watches.add((user: userId, request: request));
    if (failWatch) throw StateError('Fixture unavailable');
    if (watchGate != null) return watchGate!.future;
    return MovieWatchEntry(
        id: 'fixture-watch',
        userId: userId,
        movieId: request.movieId,
        rating: request.rating,
        watchedAt: request.watchedAt,
        recommended: request.recommended,
        notes: request.notes,
        removed: false);
  }

  @override
  Future<List<DiscoveryFilm>> pool(String userId) async => discoveryFilms;
  @override
  Future<DiscoveryReceipt> react(
      String userId, int movieId, DiscoveryReaction reaction,
      {required String operationId,
      required String? expectedRevision,
      bool undo = false}) async {
    calls.add((
      user: userId,
      film: movieId,
      reaction: reaction,
      operation: operationId,
      expected: expectedRevision,
      undo: undo
    ));
    if (fail) throw StateError('Fixture unavailable');
    if (gate != null) return gate!.future;
    return DiscoveryReceipt(revision: operationId);
  }
}

/// Preload existing bundled poster artwork under the production image provider's key.
Future<void> cacheSwipeFixturePosters() async {
  for (var i = 0; i < discoveryFilms.length; i++) {
    final f = discoveryFilms[i];
    final asset =
        ['aftersun', 'arrival', 'get-out', 'memento', 'eternal-sunshine'][i];
    final bytes = await rootBundle.load('assets/editorial/posters/$asset.jpg');
    final image = await decodeImageFromList(bytes.buffer.asUint8List());
    final info = ImageInfo(image: image);
    PaintingBinding.instance.imageCache.putIfAbsent(
        CachedNetworkImageProvider(
            'https://image.tmdb.org/t/p/w500${f.posterPath}'),
        () => OneFrameImageStreamCompleter(Future.value(info)));
  }
}
