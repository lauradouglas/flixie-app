import 'dart:async';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/home/data/continue_watching_store.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_controller.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'home_controller_test.dart'
    show SessionAuth, Data, Plans, viewer, flush, alien, odyssey;
import 'continue_watching_summary_test.dart' show quickShow;

class ProgressData extends Data {
  Future<List<ContinueWatchingShow>> Function(String)? request;
  Future<List<ContinueWatchingShow>> Function(String)? fullRequest;
  @override
  Future<List<ContinueWatchingShow>> continueWatching(String id,
      {int limit = 10}) {
    if (limit == 1) calls.add('continue:$id');
    return (limit == 10 ? fullRequest?.call(id) : null) ??
        request?.call(id) ??
        Future.value([quickShow]);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SessionAuth auth;
  late ProgressData data;
  late ContinueWatchingStore store;
  late HomeController home;
  late WatchRequestCache plans;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    HomeController.clearSessionSnapshotForTesting();
    auth = SessionAuth();
    data = ProgressData();
    store = ContinueWatchingStore();
    plans = WatchRequestCache();
    home = HomeController(
        auth: auth,
        watchPlans: Plans(plans),
        service: data,
        continueStore: store);
  });
  tearDown(() {
    home.dispose();
    auth.dispose();
    plans.dispose();
  });

  test('fresh first card and trending render before held full progress/details',
      () async {
    final full = Completer<List<ContinueWatchingShow>>();
    final details = Completer<List<MovieShort>>();
    data.fullRequest = (_) => full.future;
    data.trendingRequest = (_) async => [alien, odyssey];
    data.detailsRequest = (_) => details.future;
    await home.load();
    await flush();
    expect(home.trending.value.data.map((movie) => movie.id), [13, 14]);
    expect(home.trending.value.loading, false);
    expect(home.continueWatching.value.data.single.isCached, false);
    expect(home.continueWatching.value.data.single.quickProgress, isNotNull);
    expect(home.continueWatching.value.loading, true,
        reason: 'one preview card does not claim the complete list is loaded');
    expect(await store.read('first'), isNull,
        reason: 'partial lists must not replace complete saved progress');
    details.complete([odyssey, alien]);
    await flush();
    expect(home.trending.value.data.map((movie) => movie.id), [13, 14],
        reason: 'late enrichment must not move the current carousel card');
    full.complete([quickShow]);
    await flush();
    expect(home.continueWatching.value.loading, false);
    expect((await store.read('first'))!.single.showId, quickShow.showId);
  });

  test('a failed full list keeps a fresh first card usable', () async {
    data.fullRequest =
        (_) => Future.error(StateError('fictional metadata outage'));
    await home.load();
    await flush();
    expect(home.continueWatching.value.data.single.isCached, false);
    expect(home.continueWatching.value.error, isNotNull);
    expect(home.continueWatching.value.loading, false);
    expect(await store.read('first'), isNull);
  });

  test('progress starts before reveal/library and does not wait for diary',
      () async {
    final reveal = Completer<void>(), library = Completer<bool>();
    auth.libraryRequest = () => library.future;
    home.dispose();
    home = HomeController(
        auth: auth,
        watchPlans: Plans(plans),
        service: data,
        continueStore: store,
        firstHomeReveal: reveal.future);
    await home.load();
    await flush();
    expect(data.calls.first, 'continue:first');
    expect(home.continueWatching.value.data.single.showId, 15621);
    expect(home.continueWatching.value.loading, false);
    expect(home.latestDiary.value.loading, true);
    expect(auth.libraryReads, 0);
    reveal.complete();
    library.complete(false);
    await flush();
    expect(home.continueWatching.value.data.single.isCached, false);
  });

  test(
      'saved summary appears during a held read and stays read-only on failure',
      () async {
    await store.write('first', [quickShow], isCurrent: () => true);
    final pending = Completer<List<ContinueWatchingShow>>();
    data.request = (_) => pending.future;
    await home.load();
    await flush();
    expect(home.continueWatching.value.data.single.isCached, true);
    expect(home.continueWatching.value.loading, true);
    pending.completeError(StateError('fictional offline'));
    await flush();
    expect(home.continueWatching.value.data.single.isCached, true);
    expect(home.continueWatching.value.loading, false);
    expect(home.continueWatching.value.error, isNotNull);
  });

  for (final denied in [false, true]) {
    test(
        '${denied ? 'denied' : 'fresh empty'} response defeats a late cache read',
        () async {
      await store.write('first', [quickShow], isCurrent: () => true);
      data.request = (_) => denied
          ? Future.error(
              const ApiException(statusCode: 403, message: 'fictional denied'))
          : Future.value([]);
      await home.load();
      await flush();
      await flush();
      expect(home.continueWatching.value.data, isEmpty);
      if (denied) {
        expect(await store.read('first'), isNull);
      } else {
        expect(await store.read('first'), isEmpty);
      }
    });
  }

  test('logging invalidates disk immediately and rejects the pre-log reply',
      () async {
    home.start();
    await flush();
    expect((await store.read('first'))!.single.showId, 15621);
    final old = Completer<List<ContinueWatchingShow>>();
    data.request = (_) => old.future;
    final oldRead = home.refreshContinueWatching();
    data.request = (_) async => [];
    auth.activity(refreshed: true);
    await flush();
    expect(home.continueWatching.value.data, isEmpty);
    old.complete([quickShow]);
    await oldRead;
    expect(home.continueWatching.value.data, isEmpty);
    expect(await store.read('first'), isEmpty);
    // Undo revalidates from the server, rather than resurrecting the disk copy.
    data.request = (_) async => [quickShow];
    auth.activity(refreshed: true);
    await flush();
    expect(home.continueWatching.value.data.single.isCached, false);
  });

  test('dismissal beats pending replies and persists the removal', () async {
    await home.load();
    await flush();
    final old = Completer<List<ContinueWatchingShow>>();
    data.request = (_) => old.future;
    final reading = home.refreshContinueWatching();
    home.removeContinueWatching(15621);
    home.confirmContinueWatchingRemoval(15621);
    old.complete([quickShow]);
    await reading;
    expect(home.continueWatching.value.data, isEmpty);
    expect(await store.read('first'), isEmpty);
    // Failed removal restores exactly the removed card, then revalidates later.
    home.restoreContinueWatching(quickShow, 0);
    expect(home.continueWatching.value.data.single.showId, 15621);
  });

  test('switch/logout clears private copies and discards old account replies',
      () async {
    home.start();
    await flush();
    final old = Completer<List<ContinueWatchingShow>>();
    data.request = (id) => id == 'first' ? old.future : Future.value([]);
    final reading = home.refreshContinueWatching();
    auth.select(viewer('second'));
    await flush();
    old.complete([quickShow]);
    await reading;
    expect(home.continueWatching.value.data, isEmpty);
    expect(await store.read('first'), isNull);
    auth.select(null);
    await flush();
    expect(await store.read('second'), isNull);
  });
}
