import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/search_history_store.dart';
import 'package:flixie_app/features/movies/presentation/pages/search_screen.dart';
import 'package:flixie_app/features/movies/presentation/widgets/search/search_artwork.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/models/user.dart';
import '../../../support/api_fixture.dart';
import '../../../support/watchlist_auth.dart';

class _Viewer extends ChangeNotifier implements AuthProvider {
  _Viewer({bool guest = false}) {
    if (!guest) dbUser = TestAuth().dbUser.copyWith(completedSetup: false);
  }
  @override
  User? dbUser;
  @override
  int get unreadNotificationCount => 0;
  @override
  int activityVersion = 0;
  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName == #updateUserList) {
      dbUser = dbUser!.copyWith(
          movieWatchlist: call.namedArguments[#movieWatchlist],
          showWatchlist: call.namedArguments[#showWatchlist]);
      notifyListeners();
      return null;
    }
    return super.noSuchMethod(call);
  }
}

http.Response _response(Object body, {int status = 200}) =>
    http.Response(jsonEncode(body), status,
        headers: {'content-type': 'application/json'});
http.Response _results(List<Map<String, Object>> rows,
        {int page = 1, int pages = 1}) =>
    _response({
      'page': page,
      'totalPages': pages,
      'totalResults': rows.length,
      'results': rows
    });
const _alien = {
  'id': 348,
  'title': 'Alien',
  'media_type': 'movie',
  'release_date': '1979-05-25',
  'vote_average': 8.2
};
const _show = {
  'id': 348,
  'name': 'Alien Earth',
  'media_type': 'tv',
  'first_air_date': '2025-08-12'
};
const _nolan = {
  'id': 525,
  'name': 'Christopher Nolan',
  'media_type': 'person',
  'known_for_department': 'Directing',
  'known_for': [
    {
      'media_type': 'movie',
      'id': 157336,
      'overview': 'A pilot explores the stars.'
    },
    {'media_type': 'tv', 'id': 157336, 'overview': 'Wrong medium.'}
  ]
};
const _film = {
  'id': 157336,
  'type': 'movie',
  'title': 'Interstellar',
  'job': 'Director',
  'department': 'Directing',
  'voteAverage': 8.5,
  'voteCount': 4200,
  'popularity': 101,
  'releaseDate': '2014-11-07'
};
http.Response _credits() => _response({
      'allCredits': [],
      'knownForCredits': [],
      'crewCredits': [
        _film,
        _film,
        {..._film, 'job': 'Producer', 'id': 40, 'title': 'Produced only'}
      ]
    });

Future<_Viewer> _open(WidgetTester tester, MockClientHandler respond,
    {bool guest = false}) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  SharedPreferences.setMockInitialValues({
    SearchHistoryStore.key: <String>['Obsession'],
    'guest_watchlist_explained_v1': true
  });
  final auth = _Viewer(guest: guest);
  addTearDown(auth.dispose);
  useApiFixture(MockClient(respond));
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child:
          MaterialApp(theme: AppTheme.darkTheme, home: const SearchScreen())));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _submit(WidgetTester tester, String term) async {
  await tester.enterText(find.byType(TextField), term);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'legacy searches survive, successful matches gain artwork metadata and deletion is reversible',
      (tester) async {
    var calls = 0;
    await _open(tester, (r) async {
      calls++;
      return _results([_alien]);
    });
    expect(find.text('Obsession'), findsOneWidget);
    expect(calls, 0);
    await _submit(tester, 'Alien');
    await _tap(tester, find.byTooltip('Clear search'));
    expect(find.text('Film · 1979'), findsOneWidget);
    expect(find.byType(SearchArtwork), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(SearchHistoryStore.key), ['Alien', 'Obsession']);
    await _tap(tester, find.byTooltip('Remove Alien from recent searches'));
    expect(find.text('Film · 1979'), findsNothing);
    await _tap(tester, find.text('Undo'));
    expect(find.text('Film · 1979'), findsOneWidget);
    final history = SearchHistoryStore();
    await history.read();
    expect(history.details['Alien']?.description, 'Film · 1979');
    await _tap(tester, find.text('Clear all'));
    expect(prefs.containsKey(SearchHistoryStore.detailsKey), isFalse);
    await _tap(tester, find.text('Undo'));
    expect(find.text('Obsession'), findsOneWidget);
    expect(calls, 1);
  });
  testWidgets(
      'an exact person match shows directed titles once and keeps other matches',
      (tester) async {
    await _open(
        tester,
        (r) async => r.url.path == '/people/525/credits'
            ? _credits()
            : _results([_nolan, _alien]));
    await _submit(tester, 'Nolan');
    expect(find.text('View profile'), findsOneWidget);
    expect(find.text('Directed by Nolan'), findsOneWidget);
    expect(find.text('Interstellar'), findsOneWidget);
    expect(find.text('8.5'), findsOneWidget);
    expect(find.text('A pilot explores the stars.'), findsOneWidget);
    expect(find.text('Wrong medium.'), findsNothing);
    expect(find.text('Produced only'), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
  });
  testWidgets(
      'late credits never replace the next query or affect ordinary search',
      (tester) async {
    final waiting = Completer<http.Response>();
    var requested = false;
    await _open(tester, (r) async {
      if (r.url.path.endsWith('/credits')) {
        requested = true;
        return waiting.future;
      }
      return _results(
          [r.url.queryParameters['value'] == 'Nolan' ? _nolan : _alien]);
    });
    await _submit(tester, 'Nolan');
    expect(requested, isTrue);
    await _submit(tester, 'Alien');
    waiting.complete(_credits());
    await tester.pumpAndSettle();
    expect(find.text('Interstellar'), findsNothing);
    expect(find.text('Alien', findRichText: true), findsWidgets);
  });
  testWidgets(
      'More opens studio films by company ID and keeps the query on dismissal',
      (tester) async {
    final paths = <String>[];
    await _open(tester, (r) async {
      paths.add(r.url.path);
      if (r.url.path == '/search/company') {
        return _results([
          {'id': 33, 'name': 'Fictional studio'}
        ]);
      }
      return _results([_alien]);
    });
    await _tap(tester, find.text('More'));
    expect(find.text('Collections'), findsOneWidget);
    await _tap(tester, find.text('Studios'));
    await _submit(tester, 'Fictional');
    await _tap(tester, find.text('Fictional studio'));
    expect(find.text('Film · 1979'), findsOneWidget);
    expect(paths, ['/search/company', '/search/company/33/movies']);
    await _tap(tester, find.byType(CloseButton));
    expect(find.text('Fictional studio'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Fictional');
  });
  testWidgets(
      'member saves and removes a film and show with overlapping IDs independently',
      (tester) async {
    final writes = <String>[];
    final auth = await _open(tester, (r) async {
      if (r.method == 'GET') return _results([_alien, _show]);
      writes.add('${r.method} ${r.url.path}');
      return _response({'id': 'row', 'movieId': 348, 'userId': 'viewer'});
    });
    await _submit(tester, 'Alien');
    for (final op in ['Add', 'Remove']) {
      final suffix = op == 'Add' ? 'to' : 'from';
      await _tap(tester, find.byTooltip('$op Alien $suffix Watchlist'));
      expect(auth.dbUser!.isMovieInWatchlist(348), op == 'Add');
      await _tap(tester, find.byTooltip('$op Alien Earth $suffix Watchlist'));
      expect(auth.dbUser!.showWatchlist!.length, op == 'Add' ? 1 : 0);
    }
    expect(auth.revisionFor(ActivityArea.watchlist), 4);
    expect(
        find.text('Couldn’t update your watchlist. Try again.'), findsNothing);
    expect(writes, [
      'POST /users/viewer/movie/watchlist/348',
      'POST /users/viewer/show/watchlist/348',
      'DELETE /users/viewer/movie/watchlist/348',
      'DELETE /users/viewer/show/watchlist/348'
    ]);
  });
  testWidgets('guest bookmarks are device only and update immediately',
      (tester) async {
    final calls = <String>[];
    await _open(tester, (r) async {
      calls.add(r.method);
      return _results([_show]);
    }, guest: true);
    await _submit(tester, 'Alien');
    await _tap(tester, find.byTooltip('Add Alien Earth to Watchlist'));
    expect(GuestWatchlistStore.instance.homeKeys, contains(-348));
    await _tap(tester, find.byTooltip('Remove Alien Earth from Watchlist'));
    expect(GuestWatchlistStore.instance.homeKeys, isEmpty);
    expect(calls, ['GET']);
  });
  testWidgets('a failed save leaves the bookmark unset and ready to retry',
      (tester) async {
    await _open(
        tester,
        (r) async => r.method == 'GET'
            ? _results([_show])
            : _response({'message': 'Failed'}, status: 400));
    await _submit(tester, 'Alien');
    await _tap(tester, find.byTooltip('Add Alien Earth to Watchlist'));
    expect(find.text('Couldn’t update your watchlist. Try again.'),
        findsOneWidget);
    expect(find.byTooltip('Add Alien Earth to Watchlist'), findsOneWidget);
  });
}
