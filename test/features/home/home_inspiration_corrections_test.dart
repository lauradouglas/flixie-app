import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/home/presentation/home_cinema_showtimes.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_discovery_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_watchlist_film_card.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'support/home_watchlist_fixture.dart';

class _Offers extends HomeWatchlistFixtureService {
  int reads = 0;
  @override
  Future<HomeWatchlistEvidence> evidence(int id, String region) {
    reads++;
    return super.evidence(id, region);
  }
}

class _Launcher extends UrlLauncherPlatform {
  @override
  Null get linkDelegate => null;
  final opened = <Uri>[];
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    expect(options.mode, PreferredLaunchMode.externalApplication);
    opened.add(Uri.parse(url));
    return true;
  }
}

void main() {
  testWidgets('watchlist loads before its tab is tapped and stays loaded',
      (t) async {
    final auth = HomeWatchlistFixtureAuth(), service = _Offers();
    addTearDown(auth.dispose);
    var forYouMounts = 0;
    await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: HomeDiscoverySection(
                        hasPersonalPicks: false,
                        onBrowse: (_) {},
                        forYou: (_) => _Mounted(onMount: () => forYouMounts++),
                        trending: (_) => const Text('Trending preview'),
                        watchlist: (_) => HomeSavedFilmRail(
                            service: service,
                            embedded: true,
                            active: true)))))));
    await t.pumpAndSettle();
    expect(forYouMounts, 1);
    expect(service.reads, 3,
        reason: 'Availability loads without selecting Watchlist');
    expect(find.text('Cinema release'), findsNothing);
    await t.tap(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pumpAndSettle();
    expect(find.text('Cinema release'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('home-discovery-forYou')));
    await t.pumpAndSettle();
    expect(find.text('Prepared For you'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('home-discovery-watchlist')));
    await t.pumpAndSettle();
    expect(service.reads, 3);
    expect(forYouMounts, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'cinema showtimes opens Google for that film without opening details',
      (t) async {
    final launcher = _Launcher(), oldLauncher = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = oldLauncher);
    var details = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: HomeWatchlistFilmCard(
                    width: 180,
                    pick: const HomeWatchlistPick(
                        WatchlistMovieDetails(id: 348, title: 'Alien & Aliens'),
                        HomeWatchlistKind.cinema),
                    onTap: () => details++,
                    onAvailabilityTap: () => openHomeShowtimes(
                        t.element(find.byType(HomeWatchlistFilmCard)),
                        'Alien & Aliens'))))));
    await t.tap(find.text('Check showtimes'));
    await t.pumpAndSettle();
    expect(details, 0);
    expect(launcher.opened.single.host, 'www.google.com');
    expect(launcher.opened.single.queryParameters['q'],
        'Alien & Aliens cinema times near me');
    await t.tap(find.text('Alien & Aliens'));
    expect(details, 1);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('short titles do not reserve long-title space at $scale',
        (t) async {
      await t.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: const Scaffold(
              body: SingleChildScrollView(
                  child: HomeWatchlistFilmCard(
                      width: 180,
                      pick: HomeWatchlistPick(
                          WatchlistMovieDetails(id: 348, title: 'Alien'),
                          HomeWatchlistKind.cinema))))));
      await t.pump();
      final title = t.getBottomLeft(find.text('Alien'));
      final availability = t.getRect(find.text('Cinema release'));
      expect(availability.top - title.dy, closeTo(4, .1));
      final action =
          t.getRect(find.byKey(const ValueKey('home-availability-348')));
      expect(action.top - availability.bottom, closeTo(4, .1));
      expect(
          t.getSize(find.byKey(const ValueKey('home-availability-348'))).height,
          lessThan(110 * scale));
      expect(t.takeException(), isNull);
    });
    testWidgets(
        'each For you film has its own save state and options at $scale',
        (t) async {
      final saved = <int>[], options = <int>[];
      await t.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: HomeFilmGrid(
                      movies: const [
                MovieShort(id: 348, name: 'Alien'),
                MovieShort(id: 2, name: 'Spider-Man: Across the Spider-Verse'),
                MovieShort(id: 3, name: 'The Odyssey')
              ],
                      savedIds: const {
                348
              },
                      onOpen: (_, __) {},
                      onSave: (m) => saved.add(m.id),
                      onMore: (m, _) => options.add(m.id))))));
      expect(find.text('In watchlist'), findsOneWidget);
      for (final id in [348, 2, 3]) {
        final save = find.byKey(ValueKey('home-pick-save-$id'));
        await t.ensureVisible(save);
        await t.tap(save);
        final more = find.byKey(ValueKey('home-pick-options-$id'));
        await t.ensureVisible(more);
        await t.tap(more);
      }
      expect(saved, [348, 2, 3]);
      expect(options, [348, 2, 3]);
      expect(t.takeException(), isNull);
    });
  }
}

class _Mounted extends StatefulWidget {
  const _Mounted({required this.onMount});
  final VoidCallback onMount;
  @override
  State<_Mounted> createState() => _MountedState();
}

class _MountedState extends State<_Mounted> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const Text('Prepared For you');
}
