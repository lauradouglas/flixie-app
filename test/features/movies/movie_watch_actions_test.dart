import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_watch_actions.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../patrol_test/support/store_screenshot_fixture.dart';
import '../../support/api_fixture.dart';

class _Viewer extends StoreScreenshotAuth {
  _Viewer({this.watches});
  final List<WatchedMovie>? watches;
  @override
  User get dbUser =>
      super.dbUser.copyWith(movieWatchlist: const [], watchedMovies: watches);
}

class _MovieFixture extends StoreScreenshotFixture {
  _MovieFixture(this.history);
  final List<Map<String, dynamic>> history;

  @override
  Object? response(http.Request request) {
    if (request.url.path.endsWith('/movie/157336/watches')) return history;
    if (request.method == 'POST' &&
        request.url.path == '/watch-requests/log-watch') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final saved = {
        ...body,
        'id': 'watch-${history.length}',
        'removed': false,
        'createdAt': '2026-12-12T1${history.length}:00:00Z'
      };
      history.add(saved);
      return saved;
    }
    if (request.url.path.endsWith('/movie/watched/157336')) return history.last;
    return super.response(request);
  }
}

Map<String, dynamic> _watch(String id, {String? date, int? rating}) => {
      'id': id,
      'userId': 'store-viewer',
      'movieId': 157336,
      'watchedAt': date,
      'rating': rating,
      'removed': false,
    };

Future<void> _movie(WidgetTester tester, List<Map<String, dynamic>> history,
    {Completer<void>? pending, List<WatchedMovie>? watches}) async {
  SharedPreferences.setMockInitialValues({});
  AccountGuidanceStore.resetSession();
  final cache = MovieCacheService()..clearCache();
  addTearDown(cache.clearCache);
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final fixture = _MovieFixture(history);
  if (pending == null) {
    useApiFixture(fixture.client);
  } else {
    useApiFixture(MockClient((request) async {
      if (request.url.path.endsWith('/movie/157336/watches') ||
          request.url.path.contains('/lists/containing/')) {
        await pending.future;
      }
      return http.Response(jsonEncode(fixture.response(request)), 200);
    }));
  }
  final auth = _Viewer(watches: watches);
  final router = storeScreenshotRouter()..go('/movies/157336');
  addTearDown(auth.dispose);
  addTearDown(router.dispose);
  await tester.pumpWidget(storeScreenshotApp(auth, router));
  if (pending == null) {
    await tester.pumpAndSettle();
  } else {
    await pumpUntilDecoded(tester, find.byType(MovieWatchActions));
    await tester.pump(const Duration(milliseconds: 400));
  }
  expect(fixture.unexpectedRequests, isEmpty);
  expect(find.byType(MovieWatchActions), findsOneWidget);
}

Future<void> _finish(WidgetTester tester) async {
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 16));
}

Finder _actionText(String text) => find.descendant(
    of: find.byType(MovieWatchActions), matching: find.text(text));

void main() {
  for (final watched in [true, false]) {
    testWidgets('can log before history and lists load (known watch: $watched)',
        (tester) async {
      final pending = Completer<void>();
      await _movie(tester, [if (watched) _watch('first', rating: 7)],
          pending: pending,
          watches: [
            WatchedMovie(
                id: 'first',
                userId: 'store-viewer',
                movieId: 157336,
                removed: !watched)
          ]);
      expect(find.byIcon(Icons.playlist_add_rounded).hitTestable(),
          findsOneWidget);
      final log = _actionText(watched ? 'Log again' : 'Log watch');
      await tester.tap(log);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final sheet = find.byType(RewatchLogSheet);
      final editor = tester.widget<RewatchLogSheet>(sheet);
      expect(editor.isRewatch, watched);
      expect(editor.initial, isNull);
      Navigator.of(tester.element(sheet)).pop();
      pending.complete();
      await tester.pumpAndSettle();
      expect(_actionText(watched ? '7/10' : 'Rate & log'), findsOneWidget);
      await _finish(tester);
    });
  }

  testWidgets(
      'saving a rated first watch switches Rate & log to Log again and preserves the original rating',
      (tester) async {
    final history = <Map<String, dynamic>>[];
    await _movie(tester, history);
    expect(_actionText('Log again'), findsNothing);
    expect(find.text('Not watched yet'), findsNothing);
    final log = find.widgetWithText(FilledButton, 'Rate & log');
    final watchlist = find.widgetWithText(OutlinedButton, 'Watchlist');
    expect(tester.getCenter(log).dy, tester.getCenter(watchlist).dy);
    expect(tester.getBottomLeft(log).dy,
        lessThan(tester.getTopLeft(find.text('Plan')).dy));
    expect(tester.getBottomLeft(find.text('Plan')).dy,
        lessThan(tester.getTopLeft(find.text('Where to watch')).dy));
    expect(find.text('View purchase option').hitTestable(), findsOneWidget);
    await tester.tap(log);
    await tester.pumpAndSettle();
    final editor = tester.widget<RewatchLogSheet>(find.byType(RewatchLogSheet));
    expect(editor.initial, isNull);
    expect(editor.isRewatch, isFalse);
    final rating = find.widgetWithText(TextButton, '9');
    await tester.ensureVisible(rating);
    await tester.tap(rating);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save watch'));
    await tester.tap(find.text('Save watch'));
    await tester.pumpAndSettle();
    expect(history.single['rating'], 9);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(_actionText('9/10'), findsOneWidget);
    expect(_actionText('Rate & log'), findsNothing);
    await tester.tap(_actionText('Log again'));
    await tester.pumpAndSettle();
    final rewatch =
        tester.widget<RewatchLogSheet>(find.byType(RewatchLogSheet));
    expect(rewatch.isRewatch, isTrue);
    expect(rewatch.initial, isNull);
    expect(rewatch.previousWatch?.rating, 9);
    await tester.ensureVisible(find.text('Save watch'));
    await tester.tap(find.text('Save watch'));
    await tester.pumpAndSettle();
    expect(history, hasLength(2));
    expect(history.last['watchEntryId'], isNull);
    expect(history.first['rating'], 9);
    expect(history.last['rating'], isNull);
    expect(_actionText('Watched twice'), findsOneWidget);
    expect(_actionText('Rate latest'), findsOneWidget);
    await _finish(tester);
  });

  testWidgets(
      'Log again creates a new entry and Add rating edits an existing undated watch',
      (tester) async {
    await _movie(tester, [_watch('unrated')]);
    expect(_actionText('Watched once'), findsOneWidget);
    expect(_actionText('Watch date not saved'), findsOneWidget);
    expect(_actionText('Rate & log'), findsNothing);
    await tester.tap(_actionText('Add rating'));
    await tester.pumpAndSettle();
    final sheet = find.byType(RewatchLogSheet);
    expect(tester.widget<RewatchLogSheet>(sheet).initial?.id, 'unrated');
    Navigator.of(tester.element(sheet)).pop();
    await tester.pumpAndSettle();
    await tester.tap(_actionText('Log again'));
    await tester.pumpAndSettle();
    final editor = tester.widget<RewatchLogSheet>(sheet);
    expect(editor.isRewatch, isTrue);
    expect(editor.initial, isNull);
    expect(editor.previousWatch?.id, 'unrated');
    await _finish(tester);
  });

  testWidgets(
      'same-day watches use the most recently logged entry even when it is unrated',
      (tester) async {
    await _movie(tester, [
      {
        ..._watch('first', date: '2026-12-12', rating: 7),
        'createdAt': '2026-12-12T12:00:00Z'
      },
      {
        ..._watch('last', date: '2026-12-12'),
        'createdAt': '2026-12-12T22:00:00Z'
      },
    ]);
    expect(_actionText('Previous rating'), findsOneWidget);
    expect(_actionText('7/10'), findsOneWidget);
    expect(_actionText('Log again'), findsOneWidget);
    await tester.tap(_actionText('Rate latest'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<RewatchLogSheet>(find.byType(RewatchLogSheet))
            .initial
            ?.id,
        'last');
    await _finish(tester);
  });

  testWidgets(
      'rewatch actions reflow at large text and keep tablet history accessible',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _movie(tester, [_watch('one', date: '2025-03-10', rating: 8)]);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    final log = find.widgetWithText(FilledButton, 'Log again');
    final watchlist = find.widgetWithText(OutlinedButton, 'Watchlist');
    expect(tester.getBottomLeft(log).dy,
        lessThan(tester.getTopLeft(watchlist).dy));
    await tester.ensureVisible(log);
    await tester.pumpAndSettle();
    expect(log.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(1194, 834);
    await tester.pumpAndSettle();
    expect(tester.getCenter(log).dy, tester.getCenter(watchlist).dy);
    await tester.ensureVisible(_actionText('Watched once'));
    await tester.pumpAndSettle();
    await tester.tap(_actionText('Watched once'));
    await tester.pumpAndSettle();
    expect(find.text('Watch History').hitTestable(), findsOneWidget);
    await _finish(tester);
  });

  testWidgets(
      'rewatch summary shows previous and current ratings and opens history',
      (tester) async {
    await _movie(tester, [
      _watch('older', date: '2025-03-10', rating: 8),
      _watch('newer', date: '2026-12-12', rating: 9),
    ]);
    expect(_actionText('Last watched 12 Dec 2026'), findsOneWidget);
    expect(_actionText('8/10'), findsOneWidget);
    expect(_actionText('9/10'), findsOneWidget);
    expect(_actionText('Log again').hitTestable(), findsOneWidget);
    await tester.tap(_actionText('Watched twice'));
    await tester.pumpAndSettle();
    expect(find.text('Watch History').hitTestable(), findsOneWidget);
    await _finish(tester);
  });
}
