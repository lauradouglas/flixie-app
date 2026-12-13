import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/film_guidance_fixture.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('initial library slots preserve the rail height ($reduced)',
        (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth();
      final loaded = auth.dbUser!.copyWith(
          watchedMovies: [],
          watchedShows: [],
          showWatchlist: [],
          favoriteMovies: [],
          favoriteShows: [],
          favoritePeople: [],
          favoriteGenres: []);
      auth.account = User(
          id: loaded.id,
          username: 'Casey',
          email: '',
          iconColorId: 0,
          darkMode: true,
          completedSetup: true);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => MediaQuery(
                data:
                    MediaQuery.of(context).copyWith(disableAnimations: reduced),
                child: const Scaffold(
                    body: SingleChildScrollView(
                        child: Column(children: [
                  HomeSavedFilmRail(loading: true),
                  Text('Trending position', key: ValueKey('stable-trending'))
                ])))))
      ]);
      addTearDown(router.dispose);
      addTearDown(auth.dispose);
      await t.pumpWidget(guidanceApp(auth: auth, router: router, textScale: 2));
      await t.pump();
      final marker = find.byKey(const ValueKey('stable-trending'));
      final initial = t.getTopLeft(marker).dy;
      expect(initial, greaterThan(0));
      auth.select(loaded);
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      expect(t.getTopLeft(marker).dy, initial);
      await t.pumpAndSettle();
      expect(t.getTopLeft(marker).dy, initial);
      expect(find.text('Alien'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
    testWidgets(
        'late library arrival keeps the rail transition smooth ($reduced)',
        (t) async {
      final auth = GuidanceAuth();
      final loaded = auth.dbUser!;
      auth.account = loaded.copyWith(movieWatchlist: <WatchlistMovie>[]);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => MediaQuery(
                data:
                    MediaQuery.of(context).copyWith(disableAnimations: reduced),
                child: const Scaffold(
                    body: SingleChildScrollView(
                        child: Column(children: [
                  HomeSavedFilmRail(),
                  Text('Trending position', key: ValueKey('trending-position')),
                ])))))
      ]);
      addTearDown(router.dispose);
      addTearDown(auth.dispose);
      await t.pumpWidget(guidanceApp(auth: auth, router: router));
      await t.pumpAndSettle();
      final marker = find.byKey(const ValueKey('trending-position'));
      final initial = t.getTopLeft(marker).dy;
      auth.select(loaded);
      await t.pump();
      await t.pump(const Duration(milliseconds: 80));
      final intermediate = t.getTopLeft(marker).dy;
      await t.pumpAndSettle();
      final settled = t.getTopLeft(marker).dy;
      expect(settled, greaterThan(initial));
      if (reduced) {
        expect(intermediate, settled);
      } else {
        expect(intermediate, greaterThan(initial));
        expect(intermediate, lessThan(settled));
      }
      expect(find.text('Alien'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'Home priority, diary and saved fallback remain reachable at $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final auth = GuidanceAuth();
        final service = GuidanceSoonService()..rows = [guideAlien];
        final soon = WatchSoonController(service: service)
          ..syncUser(auth.dbUser!.id, 0);
        final entry = ValueNotifier<MovieWatchEntry?>(MovieWatchEntry(
            id: 'backdated',
            userId: auth.dbUser!.id,
            movieId: 348,
            removed: false,
            movie: guideAlien,
            watchedAt: '2020-04-03',
            rating: 8,
            notes: 'A film night to remember.'));
        var logs = 0;
        final router = GoRouter(routes: [
          GoRoute(
              path: '/',
              builder: (_, __) => Scaffold(
                      body: SingleChildScrollView(
                          child: Column(children: [
                    ValueListenableBuilder(
                        valueListenable: entry,
                        builder: (_, value, __) => HomePersonalSection(
                            latestDiary: value, onLog: (_) => logs++)),
                    const HomeSavedFilmRail()
                  ])))),
          GoRoute(
              path: '/profile/diary',
              builder: (_, __) => const Scaffold(body: Text('Full diary')))
        ]);
        addTearDown(() {
          router.dispose();
          soon.dispose();
          auth.dispose();
          entry.dispose();
        });
        await t.pumpWidget(guidanceApp(
            auth: auth, router: router, soon: soon, textScale: scale));
        await t.pumpAndSettle();
        expect(find.text('You wanted to watch'), findsOneWidget);
        expect(find.text('Your film diary'), findsNothing);
        await t.ensureVisible(find.text('Log watch'));
        await t.tap(find.text('Log watch'));
        expect(logs, 1);
        soon.watchLogged(348);
        await t.pumpAndSettle();
        expect(find.text('Your film diary'), findsOneWidget);
        expect(find.textContaining('2020'), findsNothing);
        await t.ensureVisible(find.byKey(const ValueKey('home-diary-open')));
        await t.tap(find.byKey(const ValueKey('home-diary-open')));
        await t.pumpAndSettle();
        expect(find.text('Full diary'), findsOneWidget);
        router.pop();
        await t.pumpAndSettle();
        entry.value = const MovieWatchEntry(
            id: 'someone-else', userId: 'other', movieId: 348, removed: false);
        await t.pumpAndSettle();
        expect(find.text('One you saved'), findsOneWidget);
        expect(find.text('Your film diary'), findsNothing);
        expect(t.takeException(), isNull);
      });
    }
  }
}
