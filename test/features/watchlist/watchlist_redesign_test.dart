import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_movie_row.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_selection.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_show_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/context_sheet_capture.dart';
import '../../support/library_posters.dart';
import '../../support/watchlist_controls.dart';
import '../../watchlist_screen_states_test.dart'
    show ScreenAuth, provider, handle;
import '../../watchlist_recommendation_batch_test.dart' show response, item;
import 'watch_soon_test.dart' show FakeSoon;

const films = [
  WatchlistMovieDetails(
      id: 1,
      posterPath: '/fixture-past-lives.jpg',
      title: 'Past Lives',
      releaseDate: '2023-01-21',
      runtime: 106,
      voteAverage: 7.7,
      genres: ['Romance']),
  WatchlistMovieDetails(
      id: 2,
      posterPath: '/fixture-alien.jpg',
      title: 'Alien',
      releaseDate: '1979-05-25',
      runtime: 117,
      voteAverage: 8.2,
      genres: ['Horror']),
  WatchlistMovieDetails(
      id: 3,
      posterPath: '/fixture-interstellar.jpg',
      title: 'Interstellar',
      releaseDate: '2014-11-07',
      runtime: 169,
      voteAverage: 8.5,
      genres: ['Sci-fi']),
  WatchlistMovieDetails(
      id: 4,
      posterPath: '/fixture-budapest.jpg',
      title: 'The Grand Budapest Hotel',
      releaseDate: '2014-02-06',
      runtime: 100,
      genres: ['Comedy']),
  WatchlistMovieDetails(
      id: 5, title: 'Tomorrow', releaseDate: '2099-01-01', runtime: 99),
  WatchlistMovieDetails(id: 6, title: 'Unknown release', runtime: 104),
];

class _Library extends ScreenAuth {
  @override
  User get dbUser => super.dbUser.copyWith(showWatchlist: [], movieWatchlist: [
        for (final movie in films)
          WatchlistMovie(
              id: '${movie.id}',
              userId: 'viewer',
              movieId: movie.id,
              movie: movie,
              createdAt: '2026-10-0${7 - movie.id}'),
      ]);
  @override
  Map<int, List<WatchProvider>> get cachedWatchProvidersByMovieId => {
        for (final movie in films)
          movie.id: [provider(movie.id == 4 ? 'rent' : 'flatrate')]
      };
}

void main() {
  setUpAll(loadSheetFonts);
  test('Pick one needs a valid release for both media types', () {
    final now = DateTime(2026, 1, 1);
    bool pick(String? date) => canPickTonight(
        WatchlistShowEntry(
            showId: 1,
            title: 'Show',
            removed: false,
            watched: false,
            firstAirDate: date),
        now: now);
    expect(pick('2026-01-01'), isTrue);
    expect(pick('2026-01-02'), isFalse);
    expect(pick('2025-02-29'), isFalse);
    expect(pick(null), isFalse);
  });
  for (final (size, scale) in [
    (const Size(402, 874), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(820, 1180), 1.0),
    (const Size(844, 390), 1.6)
  ]) {
    testWidgets('Watch soon, filters and Pick again at $size ×$scale',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(warmStartupWordmarks);
      await primeLibraryPosters(tester, const {
        'past-lives': 'welcome/past-lives.jpg',
        'alien': 'why-flixie-alien.jpg',
        'interstellar': 'guest-favourites/interstellar.jpg',
        'budapest': 'welcome/grand-budapest-hotel.jpg',
      });
      final auth = _Library();
      final soon = WatchSoonController(
          service: FakeSoon()
            ..rows = [films[2], films[3], films[1], films.first])
        ..syncUser('viewer', 0);
      addTearDown(auth.dispose);
      addTearDown(soon.dispose);
      await http.runWithClient(() async {
        await tester.pumpWidget(RepaintBoundary(
            key: const ValueKey('guide-capture'),
            child: MultiProvider(
                providers: [
                  ChangeNotifierProvider<AuthProvider>.value(value: auth),
                  ChangeNotifierProvider<WatchSoonController>.value(
                      value: soon),
                  ChangeNotifierProvider(
                      create: (_) => SavedForUsController()..sync('viewer')),
                  ChangeNotifierProvider(
                      create: (_) => CloseFriendsController()..sync(auth)),
                ],
                child: MaterialApp(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.darkTheme,
                    home: const WatchlistScreen(embedded: true)))));
        await tester.pumpAndSettle();
        expect(find.text('Watch soon'), findsOneWidget);
        expect(find.text('Saved for us'), findsOneWidget);
        expect(find.text('Watched'), findsOneWidget);
        await captureSheet(tester, 'watchlist-saved-${size.width.toInt()}');
        final search = find.byType(TextField);
        await tester.enterText(search, 'No match');
        await tester.pumpAndSettle();
        expect(find.text('No watchlist matches'), findsOneWidget);
        expect(tester.testTextInput.isVisible, isTrue);
        tester.testTextInput.enterText('');
        await tester.pumpAndSettle();
        expect(find.text('Watch soon'), findsOneWidget);
        await tapWatchlistControl(tester, find.text('See all 4'));
        expect(find.byTooltip('Remove Alien from Watch soon'), findsOneWidget);
        Navigator.of(tester.element(find.byType(BottomSheet))).pop();
        await tester.pumpAndSettle();
        await openWatchlistFilters(tester);
        await chooseWatchlistFilter(tester, 'On my services');
        await chooseWatchlistFilter(tester, 'Up to 2 hours');
        expect(find.text('Show 4 titles'), findsOneWidget);
        await captureSheet(tester, 'watchlist-filters-${size.width.toInt()}');
        await applyWatchlistFilters(tester);
        expect(find.text('Watch soon'), findsNothing);
        final rows = find.byType(WatchlistMovieRow);
        final rating = find.descendant(of: rows, matching: find.text('7.7'));
        final list = find
            .descendant(
                of: find.byKey(const ValueKey('watchlist-cards')),
                matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(rating, 110, scrollable: list);
        expect(rating, findsOneWidget);
        await tester.scrollUntilVisible(find.text('Pick one'), -110,
            scrollable: list);
        await tapWatchlistControl(tester, find.text('Pick one'));
        Finder pick(String name) => find.descendant(
            of: find.byType(BottomSheet), matching: find.text(name));
        expect(pick('Tonight’s pick'), findsOneWidget);
        await captureSheet(tester, 'watchlist-pick-${size.width.toInt()}');
        final first = pick('Alien').evaluate().isEmpty ? 'Past Lives' : 'Alien';
        expect(pick(first), findsOneWidget);
        await tapWatchlistControl(tester, pick('Pick again'));
        expect(pick(first == 'Alien' ? 'Past Lives' : 'Alien'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
          () => MockClient((request) async {
                if (request.url.path.endsWith('/friend-recommendations')) {
                  return response({
                    'items': [for (final film in films) item(film.id)]
                  });
                }
                if (request.url.path.endsWith('/watch-providers')) {
                  return handle(request);
                }
                if (request.url.path.endsWith('/recommendations')) {
                  return response({'items': []});
                }
                if (request.url.path.endsWith('/close-friends')) {
                  return response({'friends': []});
                }
                return response([]);
              }));
    });
  }
}
