import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/movies/models/title_video.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/controllers/show_detail_controller.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/show.dart';
import '../../movie_detail_loading_test.dart' show DelayedMovies, GuestAuth;
import 'show_detail_controller_test.dart' show ShowData, ShowAuth, flush;

final interview = TitleVideo(
    id: '40A0xGEPfcU',
    title: 'A cast interview',
    channelTitle: 'Fixture publisher',
    category: TitleVideoCategory.interview,
    publishedAt: DateTime(2026),
    durationSeconds: 600,
    spoilers: false);

class ExtrasMovies extends DelayedMovies {
  final extraReads = <int, Completer<List<TitleVideo>>>{};
  @override
  Future<List<TitleVideo>> getExtras(int id, String region) =>
      extraReads.putIfAbsent(id, () => Completer()).future;
}

class ExtrasShows extends ShowData {
  final extraReads = <int, Completer<List<TitleVideo>>>{};
  @override
  Future<List<TitleVideo>> extras(int id, String region) =>
      extraReads.putIfAbsent(id, () => Completer()).future;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
      'opening a film reveals core first, accepts extras later and clears them on an empty next film',
      () async {
    final auth = GuestAuth(), service = ExtrasMovies();
    service.providers.complete([]);
    service.reviews.complete([]);
    final data = MovieDetailController(auth: auth, service: service);
    addTearDown(data.dispose);
    addTearDown(auth.dispose);
    final first = data.load('348');
    await flush();
    expect(service.extraReads, isEmpty);
    service.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await flush();
    expect(data.isLoading, false);
    expect(data.extras, isEmpty);
    expect(service.extraReads, isEmpty);
    final firstOverview = data.ensureOverview();
    service.extraReads[348]!.complete([interview]);
    await Future.wait([first, firstOverview]);
    expect(data.extras.single.id, interview.id);
    final next = data.load('1368337');
    await flush();
    expect(data.extras, isEmpty);
    service.core[1368337]!
        .complete(const Movie(id: 1368337, title: 'The Odyssey'));
    await flush();
    final nextOverview = data.ensureOverview();
    service.extraReads[1368337]!.complete([]);
    await Future.wait([next, nextOverview]);
    expect(data.extras, isEmpty);
  });
  test(
      'a delayed film response cannot put the previous film videos on a replacement page',
      () async {
    final auth = GuestAuth(), service = ExtrasMovies();
    service.providers.complete([]);
    service.reviews.complete([]);
    final data = MovieDetailController(auth: auth, service: service);
    addTearDown(data.dispose);
    addTearDown(auth.dispose);
    final first = data.load('348');
    await flush();
    service.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await flush();
    final firstOverview = data.ensureOverview();
    final next = data.load('1368337');
    await flush();
    service.core[1368337]!
        .complete(const Movie(id: 1368337, title: 'The Odyssey'));
    await flush();
    final nextOverview = data.ensureOverview();
    service.extraReads[348]!.complete([interview]);
    await Future.wait([first, firstOverview]);
    expect(data.extras, isEmpty);
    service.extraReads[1368337]!.complete([]);
    await Future.wait([next, nextOverview]);
    expect(data.extras, isEmpty);
  });
  test(
      'show summary reveals without waiting for extras and a replacement show rejects stale videos',
      () async {
    final auth = ShowAuth(), service = ExtrasShows();
    final data = ShowDetailController(auth: auth, service: service);
    addTearDown(data.dispose);
    addTearDown(auth.dispose);
    final first = data.load('95396');
    await flush();
    service.summaries[95396]!
        .complete(const TvShow(id: 95396, name: 'Severance'));
    service.full['95396:viewer']!
        .complete(const TvShow(id: 95396, name: 'Severance'));
    await flush();
    expect(data.isLoading, false);
    expect(data.extras, isEmpty);
    expect(service.extraReads, isEmpty);
    final firstOverview = data.ensureOverview();
    final next = data.load('42009');
    await flush();
    service.summaries[42009]!.complete(const TvShow(id: 42009, name: 'Dark'));
    service.full['42009:viewer']!
        .complete(const TvShow(id: 42009, name: 'Dark'));
    await flush();
    final nextOverview = data.ensureOverview();
    service.extraReads[95396]!.complete([interview]);
    await Future.wait([first, firstOverview]);
    expect(data.extras, isEmpty);
    service.extraReads[42009]!.complete([]);
    await Future.wait([next, nextOverview]);
    expect(data.show!.name, 'Dark');
    expect(data.extras, isEmpty);
    expect(data.detailErrors, isEmpty);
  });
}
