import 'package:flixie_app/features/movies/models/title_video.dart';
import 'package:flixie_app/features/movies/presentation/widgets/guest_movie_conversion.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/guest/data/guest_diary_store.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_credits.dart';
import 'package:flixie_app/models/movie_images.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/similar_movie.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';

class FixtureRegionalInfo extends RegionalTitleInfoService {
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) async =>
      {'region': region, 'certifications': [], 'releases': []};
}

class GuestAuth extends ChangeNotifier implements AuthProvider {
  @override
  User? get dbUser => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class DelayedMovies extends MovieService {
  @override
  Future<List<TitleVideo>> getExtras(int id, String region) async {
    extraCalls++;
    return [];
  }

  int extraCalls = 0;
  final core = <int, Completer<Movie>>{};
  var reviews = Completer<List<Review>>();
  var providers = Completer<List<WatchProvider>>();
  int creditCalls = 0, reviewCalls = 0, imageCalls = 0;
  @override
  Future<Movie> getMovieById(int id, {String? userId}) =>
      (core[id] ??= Completer<Movie>()).future;
  @override
  Future<TitleReviewPage> getMovieReviews(int id, {String? userId}) {
    reviewCalls++;
    return reviews.future.then(TitleReviewPage.new);
  }

  @override
  Future<List<WatchProvider>> getMovieWatchProviders(int id, String region) =>
      providers.future;
  @override
  Future<List<SimilarMovie>> getMovieRecommendations(int id) async => [];
  @override
  Future<MovieCredits> getMovieCredits(int id, {bool preview = false}) async {
    creditCalls++;
    if (creditCalls == 1) throw Exception('fixture credits failure');
    return const MovieCredits(castMembers: [], crewMembers: []);
  }

  @override
  Future<MovieImages> getMovieImages(int id) async {
    imageCalls++;
    return const MovieImages();
  }
}

Widget app(GuestAuth auth, DelayedMovies movies, String id,
    {double textScale = 1, DetailSource source = DetailSource.unknown}) {
  final router = GoRouter(initialLocation: '/movies/$id', routes: [
    GoRoute(
        path: '/movies/:id',
        builder: (_, state) => MovieDetailScreen(
            movieId: state.pathParameters['id']!, source: source)),
    GoRoute(
        path: '/guest-diary',
        builder: (_, __) =>
            const Scaffold(body: Text('Guest diary destination'))),
  ]);
  addTearDown(router.dispose);
  return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        Provider<MovieService>.value(value: movies),
        Provider<RegionalTitleInfoService>(
            create: (_) => FixtureRegionalInfo()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!),
      ));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final source in [DetailSource.notification, DetailSource.watchlist]) {
    testWidgets('${source.value} movie entry handles cached empty availability',
        (tester) async {
      final auth = GuestAuth();
      final movies = DelayedMovies();
      final cache = MovieCacheService()..clearCache();
      addTearDown(auth.dispose);
      addTearDown(cache.clearCache);
      cache.cacheWatchProviders(1, 'GB', []);
      cache.cacheWatchProviders(2, 'GB', []);
      await tester.pumpWidget(app(auth, movies, '1', source: source));
      expect(cache.getWatchProviders(1, 'GB'),
          source == DetailSource.notification ? isNull : isEmpty);
      expect(cache.getWatchProviders(2, 'GB'), isEmpty,
          reason: 'Opening an alert must preserve unrelated title caches');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('narrow movie header reflows with large text and long title',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = GuestAuth();
    final movies = DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, movies, '1', textScale: 2));
    movies.core[1]!.complete(const Movie(
        id: 1,
        title:
            'A very long movie title that needs multiple lines to be readable',
        overview: 'A story.',
        runtime: 120));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'core renders while optional work is held; optional errors retry independently',
      (tester) async {
    final auth = GuestAuth();
    final movies = DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, movies, '1'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Useful movie'), findsNothing);
    expect(movies.reviewCalls, 0);
    expect(movies.imageCalls, 0);
    movies.core[1]!.complete(
        const Movie(id: 1, title: 'Useful movie', overview: 'Useful synopsis'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Useful movie'), findsWidgets);
    expect(movies.imageCalls, 0);
    expect(movies.extraCalls, 0);
    expect(find.text('Save for later'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Rate & log'), findsOneWidget);
    expect(find.text('Rate this film'), findsNothing);
    await tester.ensureVisible(find.text('Rate & log'));
    await tester.tap(find.text('Rate & log'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Guest diary destination'), findsOneWidget);
    final draft = (await GuestDiaryStore.instance.list(null)).single;
    expect(draft.movieId, 1);
    expect(draft.logWatch, isTrue);
    GoRouter.of(tester.element(find.text('Guest diary destination'))).pop();
    await tester.pumpAndSettle();
    for (final label in ['Favourite', 'List', 'Plan', 'Watched', 'Rate']) {
      expect(find.text(label), findsNothing);
    }
    expect(movies.reviewCalls, 0,
        reason: 'guest detail must not call authenticated review endpoints');
    await tester.ensureVisible(find.text('Overview').first);
    await tester.pump();
    expect(movies.imageCalls, 1);
    expect(movies.extraCalls, 1);
    expect(movies.reviews.isCompleted, false);
    expect(movies.providers.isCompleted, false);
    await tester.scrollUntilVisible(find.byType(GuestMovieWatchOptions), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Join free to see watch options'), findsOneWidget);
    // The core is useful at virtual t=100ms. Full loading is still pending.
    await tester.pump(const Duration(milliseconds: 4900));
    movies.providers.complete([]);
    movies.reviews.complete([]);
    await tester.pump();
    await tester.pump();
    await tester.scrollUntilVisible(
        find.text('Couldn’t load cast and crew'), 400,
        scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find
            .ancestor(
                of: find.text('Couldn’t load cast and crew'),
                matching: find.byType(Row))
            .first,
        matching: find.text('Retry')));
    await tester.pump();
    await tester.pump();
    expect(movies.creditCalls, 2);
    // The title can be disposed by the sliver while the credits are visible.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('Useful movie'), findsWidgets);
    expect(find.text('Save for later'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    for (final label in ['Favourite', 'List', 'Plan', 'Watched', 'Rate']) {
      expect(find.text(label), findsNothing);
    }
    expect(tester.takeException(), isNull);
    debugPrint(
        'Virtual fixture: useful content=100ms; optional work settled=5000ms (not frame performance).');
  });

  testWidgets(
      'refresh waits for optional completion and discards old review results',
      (tester) async {
    final auth = GuestAuth();
    final movies = DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, movies, '1'));
    movies.core[1]!.complete(const Movie(id: 1, title: 'First result'));
    await tester.pump();
    await tester.pump();
    final oldReviews = movies.reviews;
    movies.reviews = Completer<List<Review>>();
    movies.core[1] = Completer<Movie>();
    var complete = false;
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh()
        .then((_) => complete = true);
    movies.core[1]!.complete(const Movie(id: 1, title: 'Refreshed result'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Refreshed result'), findsWidgets);
    expect(complete, false);
    movies.providers.complete([]);
    movies.reviews.complete([]);
    await tester.pump();
    await refresh;
    oldReviews.complete([
      Review.fromJson(
          {'id': 'stale', 'title': 'Stale review', 'body': 'Stale body'})
    ]);
    await tester.pump();
    await tester.pump();
    // Open the Reviews tab after the stale response completes.
    await tester.scrollUntilVisible(find.text('Reviews').first, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Reviews').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reviews').first);
    await tester.pumpAndSettle();
    expect(find.text('Stale review'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('late core response cannot replace a newly navigated movie',
      (tester) async {
    final auth = GuestAuth();
    final movies = DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, movies, '1'));
    await tester.pumpWidget(app(auth, movies, '2'));
    movies.core[2]!.complete(const Movie(id: 2, title: 'Current movie'));
    await tester.pump();
    await tester.pump();
    movies.core[1]!.complete(const Movie(id: 1, title: 'Old movie'));
    movies.reviews.complete([]);
    movies.providers.complete([]);
    await tester.pump();
    await tester.pump();
    expect(find.text('Current movie'), findsWidgets);
    expect(find.text('Old movie'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'refresh retains resolved sections while replacement requests are pending',
      (tester) async {
    final auth = GuestAuth();
    final movies = DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(app(auth, movies, '1'));
    movies.core[1]!.complete(const Movie(id: 1, title: 'Alien'));
    movies.providers.complete([]);
    movies.reviews.complete([]);
    await tester.pump();
    await tester.pump();
    movies.providers = Completer<List<WatchProvider>>();
    movies.reviews = Completer<List<Review>>();
    movies.core[1] = Completer<Movie>();
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    expect(find.text('Alien'), findsWidgets);
    expect(
        find.byWidgetPredicate((w) =>
            w is ContentPlaceholder && w.label == 'Loading watch providers'),
        findsNothing);
    movies.core[1]!.complete(const Movie(id: 1, title: 'Alien refreshed'));
    movies.providers.complete([]);
    movies.reviews.complete([]);
    await tester.pump();
    await refresh;
    await tester.pump();
    expect(find.text('Alien refreshed'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
