import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/data/diary_entry_service.dart';
import 'package:flixie_app/features/return_reminders/presentation/film_check_in_screen.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../movies/show_detail_controller_test.dart' show ShowAuth;

class CheckInData extends DiaryEntryService {
  final searches = <String>[];
  final writes = <LogMovieWatchRequest>[];
  @override
  Future<List<MovieShort>> search(String query) async {
    searches.add(query);
    return [
      const MovieShort(id: 348, name: 'Alien', releaseDate: '1979-05-25')
    ];
  }

  @override
  Future<List<Friendship>> friends(String userId) async => [];
  @override
  Future<MovieWatchEntry> log(
      String userId, LogMovieWatchRequest request) async {
    writes.add(request);
    return MovieWatchEntry(
        id: 'example',
        userId: userId,
        movieId: request.movieId,
        watchedAt: request.watchedAt,
        removed: false,
        watchlistCleared: true);
  }
}

void main() {
  for (final savedOnly in [false, true]) {
    testWidgets(
        'tap, cancel, and explicitly log from the ${savedOnly ? "watchlist" : "general"} check-in',
        (tester) async {
      final auth = ShowAuth(), data = CheckInData();
      auth.account = auth.account!.copyWith(movieWatchlist: const [
        WatchlistMovie(
            id: 'saved',
            userId: 'viewer',
            movieId: 329865,
            movie: WatchlistMovieDetails(
                id: 329865, title: 'Arrival', releaseDate: '2016-11-11')),
      ]);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) =>
                FilmCheckInScreen(savedOnly: savedOnly, service: data)),
        GoRoute(
            path: '/profile/diary',
            builder: (_, __) =>
                const Scaffold(body: Text('Diary destination'))),
        GoRoute(
            path: '/watchlist',
            builder: (_, __) =>
                const Scaffold(body: Text('Watchlist destination'))),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth, child: MaterialApp.router(routerConfig: router)));
      await tester.pumpAndSettle();
      expect(find.text('Arrival'), findsOneWidget);
      final film = savedOnly ? 'Arrival' : 'Alien';
      await tester.enterText(find.byType(TextField), 'Alien');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      if (savedOnly) {
        expect(find.text('No saved films match that title.'), findsOneWidget);
        expect(data.searches, isEmpty);
        await tester.enterText(find.byType(TextField), 'Arr');
        await tester.pump();
      } else {
        expect(data.searches, ['Alien']);
      }
      await tester.tap(find.widgetWithText(ListTile, film));
      await tester.pumpAndSettle();
      expect(find.text('Log your watch'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(data.writes, isEmpty);
      await tester.tap(find.widgetWithText(ListTile, film));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save watch'));
      await tester.pumpAndSettle();
      final log = data.writes.single;
      expect(log.toJson()['fromFilmCheckIn'], true);
      expect(log.movieId, savedOnly ? 329865 : 348);
      expect(log.rating, isNull);
      expect(find.text('Added to your diary'), findsOneWidget);
      expect(find.text('$film is off your watchlist.'),
          savedOnly ? findsOneWidget : findsNothing);
      await tester.tap(find.text('View in diary'));
      await tester.pumpAndSettle();
      expect(find.text('Diary destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
