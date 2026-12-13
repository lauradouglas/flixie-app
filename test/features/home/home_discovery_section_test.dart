import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_discovery_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/pip_popcorn_builder.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'discovery opens the selected source and full titles at $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final selected = <HomeDiscoveryTab>[];
        final opened = <int>[], options = <int>[];
        Widget grid() => HomeFilmGrid(
                movies: const [
                  MovieShort(id: 348, name: 'Alien'),
                  MovieShort(
                      id: 2, name: 'Spider-Man: Across the Spider-Verse'),
                  MovieShort(id: 3, name: 'The Odyssey'),
                  MovieShort(id: 4, name: 'Obsession')
                ],
                onOpen: (m, _) => opened.add(m.id),
                onMore: (m, _) => options.add(m.id));
        Widget app(bool personal) => MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: HomeDiscoverySection(
                        hasPersonalPicks: personal,
                        onBrowse: selected.add,
                        forYou: (_) => const Text('Taste picks'),
                        trending: (_) => grid(),
                        watchlist: (_) => const Text('Saved availability')))));
        await t.pumpWidget(app(false));
        expect(find.text('Alien'), findsOneWidget);
        expect(find.text('Obsession'), findsNothing,
            reason: 'Home preview is bounded to three full posters');
        expect(find.text('Taste picks'), findsNothing);
        await t.pumpWidget(app(true));
        expect(find.text('Alien'), findsOneWidget,
            reason: 'late recommendations must not switch the active preview');
        await t.ensureVisible(find.text('Spider-Man: Across the Spider-Verse'));
        await t.tap(find.text('Spider-Man: Across the Spider-Verse'));
        expect(opened, [2]);
        await t.ensureVisible(find.byTooltip('Options for Alien'));
        await t.tap(find.byTooltip('Options for Alien'));
        expect(options, [348]);
        await t
            .ensureVisible(find.byKey(const ValueKey('home-discovery-forYou')));
        await t.tap(find.byKey(const ValueKey('home-discovery-forYou')));
        await t.pump();
        expect(find.text('Taste picks'), findsOneWidget);
        expect(find.text('Alien'), findsNothing);
        await t.tap(find.text('See all'));
        expect(selected.last, HomeDiscoveryTab.forYou);
        await t.tap(find.byKey(const ValueKey('home-discovery-watchlist')));
        await t.pump();
        expect(find.text('Saved availability'), findsOneWidget);
        await t.tap(find.text('See all'));
        expect(selected.last, HomeDiscoveryTab.watchlist);
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'Pip completes one build and respects reduced motion and paused Home',
      (t) async {
    Widget app({bool reduced = false, bool active = true}) => MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: TickerMode(
                enabled: active,
                child: const Scaffold(body: PipPopcornBuilder()))));
    await t.pumpWidget(app(active: false));
    await t.pump(const Duration(seconds: 1));
    expect(t.hasRunningAnimations, false);
    await t.pumpWidget(app());
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, true);
    await t.pump(const Duration(seconds: 6));
    expect(t.hasRunningAnimations, false);
    await t.pumpWidget(app(reduced: true));
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, false);
    final image = t.widget<Image>(find.byType(Image));
    expect(((image.image as ResizeImage).imageProvider as AssetImage).assetName,
        PipPopcornBuilder.asset);
    expect(t.takeException(), isNull);
  });
}
