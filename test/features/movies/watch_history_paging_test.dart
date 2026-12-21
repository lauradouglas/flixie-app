import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/controllers/watch_history_controller.dart';
import 'package:flixie_app/features/movies/presentation/pages/watch_history_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_history_card.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../support/api_fixture.dart';
import '../../support/watch_history_navigation_fixture.dart' show historyFilm;

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  User get dbUser => User.fromJson({'id': 'viewer', 'username': 'Casey'});

  @override
  int activityVersion = 0;

  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }

  @override
  void invalidateCachedReviews() => notifyListeners();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _films = '/users/viewer/movies/watched';
const _detail = '/users/viewer/movie/348/watches';
const _save = '/watch-requests/log-watch';

Map<String, dynamic> _film(int id, String title) => {
      ...historyFilm(id, title, 'viewer'),
      'watchCount': 1,
      'reviewed': false,
    };

http.Response _ok(Object body) => http.Response(jsonEncode(body), 200);
http.Response _page(List<Object> items, {String? next}) =>
    _ok({'total': 400, 'items': items, 'nextCursor': next});

Future<_Auth> _open(
    WidgetTester tester, Future<http.Response> Function(http.Request) handler,
    {bool embedded = false}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  useApiFixture(MockClient(handler));
  final auth = _Auth();
  addTearDown(auth.dispose);
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: embedded
              ? const Scaffold(body: WatchHistoryScreen(embedded: true))
              : const WatchHistoryScreen())));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _action(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip('Actions for Alien'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  test(
      'a backdated save survives a pending refresh and stays ordered across the next page',
      () async {
    final controller = WatchHistoryController('viewer');
    addTearDown(controller.dispose);
    final first = _page([_film(348, 'Alien')], next: 'older');
    final pending = Completer<http.Response>();
    var reads = 0;
    useApiFixture(MockClient((request) async {
      reads++;
      if (reads == 1) return first;
      if (reads == 2) return pending.future;
      return _page([
        {..._film(2, 'Spider-Man'), 'watchedAt': '2025-01-01'},
        {..._film(348, 'Alien'), 'watchedAt': '2020-01-01'},
      ]);
    }));
    await controller.refresh();
    final refreshing = controller.refresh();
    controller.patch(348, reviewed: true, watches: [
      MovieWatchEntry.fromJson(
          {..._film(348, 'Alien'), 'watchedAt': '2020-01-01'})
    ]);
    pending.complete(_page([_film(348, 'Alien')], next: 'older'));
    await refreshing;
    expect(controller.items.single.reviewed, isTrue);
    expect(controller.items.single.watchedAt, '2020-01-01');
    await controller.loadMore();
    expect(controller.items.map((item) => item.title), ['Spider-Man', 'Alien']);
    expect(controller.items.last.reviewed, isTrue);
    expect(reads, 3);
  });

  testWidgets(
      'the Watched tab sorts shows across pages and loads more on scroll',
      (tester) async {
    final calls = <Uri>[];
    Map<String, dynamic> show(int id) => {
          'userId': 'viewer',
          'showId': id,
          'createdAt': '2026-01-01',
          'show': {'id': id, 'title': 'Series $id'}
        };
    await _open(tester, (request) async {
      if (request.url.path == _films) return _page([_film(348, 'Alien')]);
      calls.add(request.url);
      if (request.url.queryParameters.containsKey('cursor')) {
        return _page([show(50)]);
      }
      return _page(List.generate(40, (i) => show(i + 10)), next: 'more-shows');
    }, embedded: true);
    expect(calls, isEmpty);
    await tester.tap(find.text('Shows'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('watch-history-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title A–Z'));
    await tester.pumpAndSettle();
    expect(calls.map((uri) => uri.queryParameters['sort']),
        ['dateDesc', 'titleAsc']);
    await tester.scrollUntilVisible(find.text('Series 50'), 600,
        scrollable: find
            .descendant(
                of: find.byType(ListView), matching: find.byType(Scrollable))
            .first,
        maxScrolls: 20);
    await tester.pumpAndSettle();
    expect(find.text('Series 50'), findsOneWidget);
    expect(calls, hasLength(3));
    expect(calls.last.path, '/users/viewer/shows/watched');
    expect(calls.last.queryParameters['sort'], 'titleAsc');
    expect(calls.last.queryParameters['cursor'], 'more-shows');
  });

  testWidgets(
      '400 films load one page at a time and a failed continuation retries the same cursor',
      (tester) async {
    final calls = <Uri>[];
    await _open(tester, (request) async {
      calls.add(request.url);
      if (calls.length == 1) {
        return _page(List.generate(40, (i) => _film(i + 1, 'Film $i')),
            next: 'page-two');
      }
      if (calls.length == 2) return http.Response('{}', 400);
      return _page([_film(40, 'Repeated title'), _film(41, 'Obsession')]);
    });
    expect(calls.single.path, _films);
    expect(calls.single.queryParameters,
        {'page': 'true', 'limit': '40', 'sort': 'dateDesc'});
    expect(find.text('400 films watched'), findsOneWidget);
    final grid = find
        .descendant(
            of: find.byType(GridView), matching: find.byType(Scrollable))
        .first;
    final position = tester.state<ScrollableState>(grid).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Film 39'), findsOneWidget);
    expect(find.text('Couldn’t load more titles.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.text('Obsession'), findsOneWidget);
    expect(find.text('Repeated title'), findsNothing);
    expect(calls.map((u) => u.path), [_films, _films, _films]);
    expect(calls.map((u) => u.queryParameters['cursor']),
        [null, 'page-two', 'page-two']);
  });

  testWidgets(
      'search reaches unloaded films, ignores older responses and loads shows on demand',
      (tester) async {
    final calls = <Uri>[];
    final slow = Completer<http.Response>();
    await _open(tester, (request) async {
      calls.add(request.url);
      if (request.url.path.endsWith('/shows/watched')) {
        return _page([
          {
            'showId': 1,
            'userId': 'viewer',
            'show': {'id': 1, 'title': 'Spider-Man Unlimited'}
          }
        ]);
      }
      switch (request.url.queryParameters['q']) {
        case 'Alien':
          return slow.future;
        case 'Spider':
          return _page([_film(50, 'Spider-Man')]);
        default:
          return _page([_film(1, 'The Odyssey')], next: 'more');
      }
    });
    for (final term in ['Alien', 'Sp', 'Spider']) {
      await tester.enterText(find.byType(TextField), term);
      await tester.pump(Duration(milliseconds: term == 'Sp' ? 50 : 300));
    }
    slow.complete(_page([_film(348, 'Alien')]));
    await tester.pumpAndSettle();
    expect(find.text('Spider-Man'), findsOneWidget);
    expect(find.text('Alien'), findsNothing);
    expect(calls.map((u) => u.queryParameters['q']), [null, 'Alien', 'Spider']);
    expect(
        calls.every((url) =>
            url.path == _films && !url.queryParameters.containsKey('cursor')),
        isTrue);
    await tester.tap(find.text('Shows'));
    await tester.pumpAndSettle();
    expect(calls.last.path, '/users/viewer/shows/watched');
    expect(calls.last.queryParameters['q'], 'Spider');
    expect(find.text('Spider-Man Unlimited'), findsOneWidget);
    await tester.tap(find.text('Films'));
    await tester.pumpAndSettle();
    expect(find.text('Spider-Man'), findsOneWidget);
    expect(calls, hasLength(4));
  });

  testWidgets(
      'logging a rewatch updates the count and reuses the film read for reflection',
      (tester) async {
    final calls = <String>[];
    final entry = {..._film(348, 'Alien'), 'watchedAt': '2020-01-01T00:00:00Z'};
    Map<String, dynamic>? saved;
    final auth = await _open(tester, (request) async {
      calls.add(request.url.path);
      switch (request.url.path) {
        case _films:
          return _page([_film(3, 'The Odyssey'), entry]);
        case _detail:
          return _ok([entry, if (saved != null) saved]);
        case _save:
          saved = {
            ...jsonDecode(request.body) as Map<String, dynamic>,
            'id': 'new-watch'
          };
          return _ok(saved!);
        default:
          return http.Response('{}', 404);
      }
    });
    await _action(tester, 'Log another watch');
    await tester.tap(find.text('Save watch'));
    await tester.pumpAndSettle();
    expect(find.text('Skip reflection'), findsOneWidget);
    await tester.tap(find.text('Skip reflection'));
    await tester.pumpAndSettle();
    expect(saved?['movieId'], 348);
    expect(auth.activityVersion, 1);
    expect(calls, [_films, _detail, _save, _detail]);
    final updated = tester
        .widgetList<WatchHistoryCard>(find.byType(WatchHistoryCard))
        .singleWhere((card) => card.title == 'Alien');
    expect(updated.watchCount, 2);
    expect(find.text('The Odyssey'), findsOneWidget);
  });

  testWidgets(
      'editing one watch preserves its notes and reloads just that film',
      (tester) async {
    final calls = <String>[];
    final entry = {..._film(348, 'Alien'), 'notes': 'Private fixture note'};
    Map<String, dynamic>? saved;
    final auth = await _open(tester, (request) async {
      calls.add(request.url.path);
      switch (request.url.path) {
        case _films:
          return _page([_film(348, 'Alien'), _film(3, 'The Odyssey')]);
        case _detail:
          return _ok([saved ?? entry]);
        case _save:
          saved = {
            ...entry,
            ...jsonDecode(request.body) as Map<String, dynamic>
          };
          return _ok(saved!);
        default:
          return http.Response('{}', 404);
      }
    });
    expect(calls, [_films]);
    await _action(tester, 'Edit latest entry');
    expect(find.text('Private fixture note'), findsOneWidget);
    final score = find.bySemanticsLabel('Rate 8 out of 10');
    await tester.ensureVisible(score);
    await tester.tap(score);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved?['watchEntryId'], 'watched-348');
    expect(saved?['notes'], 'Private fixture note');
    expect(auth.activityVersion, 1);
    expect(calls, [_films, _detail, _save, _detail]);
    expect(
        tester
            .widget<WatchHistoryCard>(find.byType(WatchHistoryCard).first)
            .rating,
        8);
    expect(find.text('The Odyssey'), findsOneWidget);
  });

  testWidgets(
      'posting a review updates its card without reloading and external activity still refreshes',
      (tester) async {
    final calls = <String>[];
    final auth = await _open(tester, (request) async {
      calls.add(request.url.path);
      if (request.url.path == _films) return _page([_film(348, 'Alien')]);
      // The review header resolves missing artwork only for the chosen film.
      if (request.url.path == '/movies/id/348') {
        return _ok({'id': 348, 'title': 'Alien'});
      }
      final review =
          Map<String, dynamic>.from(jsonDecode(request.body)['review']);
      return _ok({...review, 'id': 'fixture-review', 'movieId': 348});
    });
    await _action(tester, 'Write a review');
    expect(calls, [_films, '/movies/id/348']);
    calls.clear();
    for (final (hint, text) in [
      ('Still thinking about that ending', 'Alien still holds up'),
      ('What made this one memorable?', 'A memorable film night with a friend.')
    ]) {
      final field = find.widgetWithText(TextFormField, hint);
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Post review'));
    await tester.pumpAndSettle();
    expect(calls, ['/users/add/MOVIE/review']);
    expect(
        tester.widget<WatchHistoryCard>(find.byType(WatchHistoryCard)).reviewed,
        isTrue);
    expect(auth.activityVersion, 1);
    auth.markActivityChanged();
    await tester.pumpAndSettle();
    expect(calls, ['/users/add/MOVIE/review', _films]);
  });
}
