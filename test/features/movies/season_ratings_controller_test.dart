import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/movies/data/season_rating_service.dart';
import 'package:flixie_app/features/movies/models/season_rating.dart';
import 'package:flixie_app/features/movies/presentation/controllers/season_ratings_controller.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_previews.dart';
import 'show_detail_controller_test.dart' show ShowAuth;
import 'package:flixie_app/features/authentication/models/signup_journey.dart';

class SeasonData extends SeasonRatingService {
  SeasonRatings snapshot = seasonRatingsPreviewData;
  Completer<SeasonRatings>? loadGate;
  Completer<double>? saveGate;
  int loads = 0;
  bool offline = false;
  final writes = <(int, int, double?)>[];
  @override
  Future<SeasonRatings> load(int showId, {String? viewer}) async {
    loads++;
    if (offline) throw StateError('offline');
    if (loadGate != null) return loadGate!.future;
    return snapshot;
  }

  @override
  Future<double> save(int showId, int seasonNumber, double rating,
      {required String viewer}) async {
    writes.add((showId, seasonNumber, rating));
    final saved = await (saveGate?.future ?? Future.value(rating));
    snapshot = snapshot.withRating(seasonNumber, saved);
    return saved;
  }

  @override
  Future<void> remove(int showId, int seasonNumber,
      {required String viewer}) async {
    writes.add((showId, seasonNumber, null));
    snapshot = snapshot.withRating(seasonNumber, null);
  }
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('season rating signup resumes at the chosen show and season', () {
    expect(SignupJourney.supports('rate-season', '/shows/15621'), isTrue);
    expect(SignupJourney.supports('rate-season', '/movies/15621'), isFalse);
    const journey = SignupJourney(
        userId: 'fixture',
        action: 'rate-season',
        path: '/shows/15621',
        seasonNumber: 3);
    expect(journey.handoff, isTrue);
    expect(journey.seasonNumber, 3);
  });
  late ShowAuth auth;
  late SeasonData service;
  late SeasonRatingsController controller;
  setUp(() {
    auth = ShowAuth();
    service = SeasonData();
    controller =
        SeasonRatingsController(auth: auth, showId: 15621, service: service);
  });
  tearDown(() {
    controller.dispose();
    auth.dispose();
  });
  test(
      'loads lazily, saves a half-point season score and removes it independently',
      () async {
    expect(service.loads, 0);
    await controller.load();
    await controller.save(3, 6.5);
    await flush();
    expect(controller.data!.seasons.last.userRating, 6.5);
    expect(controller.data!.seasons.first.userRating, 8.5);
    expect(controller.data!.seasons.last.community.average, 6.2);
    expect(service.writes, [(15621, 3, 6.5)]);
    expect(auth.updates, 0);
    await controller.save(3, null);
    await flush();
    expect(controller.data!.seasons.last.userRating, isNull);
  });
  test('refresh failure after a successful save retains the saved score',
      () async {
    await controller.load();
    service.offline = true;
    await controller.save(3, 7);
    await flush();
    expect(controller.data!.seasons.last.userRating, 7);
    expect(controller.failed, isTrue);
    expect(controller.saving, isFalse);
  });
  test(
      'account change clears scores synchronously and rejects a late save result',
      () async {
    await controller.load();
    service.saveGate = Completer<double>();
    final saving = controller.save(3, 7);
    final rejected = expectLater(saving, throwsStateError);
    service.loadGate = Completer<SeasonRatings>();
    auth.select('another-viewer');
    expect(controller.data, isNull);
    service.saveGate!.complete(7);
    await rejected;
    expect(controller.data, isNull);
    expect(auth.changes, 0);
    service.loadGate!.complete(const SeasonRatings(showId: 15621, seasons: []));
    await flush();
    expect(controller.data!.seasons, isEmpty);
  });
  test('old reads cannot overwrite a saved rating', () async {
    await controller.load();
    final old = Completer<SeasonRatings>();
    service.loadGate = old;
    final reading = controller.load();
    service.loadGate = null;
    await controller.save(3, 9);
    await flush();
    old.complete(seasonRatingsPreviewData);
    await reading;
    expect(controller.data!.seasons.last.userRating, 9);
  });
  test('logout clears private scores immediately and guests cannot save',
      () async {
    await controller.load();
    service.loadGate = Completer<SeasonRatings>();
    auth.select(null);
    expect(controller.data, isNull);
    await expectLater(controller.save(3, 7), throwsStateError);
    expect(service.writes, isEmpty);
    service.loadGate!.complete(const SeasonRatings(showId: 15621, seasons: []));
    await flush();
  });
  test('show navigation rejects old reads', () async {
    final old = Completer<SeasonRatings>();
    service.loadGate = old;
    final reading = controller.load();
    service.loadGate = null;
    service.snapshot = const SeasonRatings(showId: 101, seasons: []);
    controller.setShow(101);
    await flush();
    old.complete(seasonRatingsPreviewData);
    await reading;
    expect(controller.data!.showId, 101);
  });
  test(
      'missing average stays null rather than becoming zero and seasons sort numerically',
      () {
    final parsed = SeasonRatings.fromJson({
      'showId': 101,
      'seasons': [
        {
          'seasonId': 2,
          'seasonNumber': 2,
          'name': 'Season 2',
          'canRate': false,
          'community': {'average': null, 'count': 1}
        },
        {
          'seasonId': 1,
          'seasonNumber': 1,
          'name': 'Season 1',
          'canRate': true,
          'community': {'average': 8.5, 'count': 3}
        },
      ]
    });
    expect(parsed.seasons.map((s) => s.seasonNumber), [1, 2]);
    expect(parsed.seasons.last.community.average, isNull);
    expect(parsed.seasons.last.friends.count, 0);
  });
}
