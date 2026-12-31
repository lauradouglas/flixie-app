import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_hero.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_images.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_header_backdrop.dart';

import '../../support/context_sheet_capture.dart' show loadSheetFonts;
import 'regional_title_info_test.dart' show DelayedRegionalService;

void main() {
  setUpAll(loadSheetFonts);

  testWidgets(
      'show header overlays back, keeps sharing out of hero and reserves backdrop space',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Widget page(String? backdrop, {double scale = 1}) => MaterialApp(
        home: Scaffold(
            body: MediaQuery(
                data: MediaQueryData(
                    size: const Size(390, 844),
                    padding: const EdgeInsets.only(top: 44),
                    textScaler: TextScaler.linear(scale)),
                child: CustomScrollView(slivers: [
                  ShowDetailHero(
                      show: TvShow(
                          id: 101,
                          name: 'Alien: Earth',
                          backdropPath: backdrop))
                ]))));
    await tester.pumpWidget(page(null));
    final poster = tester.getRect(find.byType(ShowPoster));
    final back = find.byTooltip('Home');
    expect(poster.top, 44);
    expect(poster.overlaps(tester.getRect(back)), isTrue);
    expect(find.text('Share'), findsNothing);
    expect(tester.getBottomLeft(find.text('No ratings yet')).dy,
        closeTo(poster.bottom, 1));
    expect(find.byType(MovieHeaderBackdrop), findsNothing);
    await tester.pumpWidget(page('/alien-earth.jpg'));
    expect(tester.getTopLeft(find.byType(ShowPoster)).dy,
        closeTo(poster.top + 148.2, .01));
    expect(tester.getTopLeft(back).dy, 46);
    expect(tester.getBottomLeft(find.text('Alien: Earth')).dy,
        greaterThan(tester.getTopLeft(find.byType(ShowPoster)).dy + 100));
    expect(find.byType(MovieHeaderBackdrop), findsOneWidget);
    expect(tester.getBottomLeft(find.text('No ratings yet')).dy,
        closeTo(tester.getBottomLeft(find.byType(ShowPoster)).dy, 1));
    await tester.pumpWidget(page('  ', scale: 2));
    expect(find.byType(MovieHeaderBackdrop), findsNothing);
    expect(tester.getTopLeft(find.byType(ShowPoster)).dy, 44);
    expect(tester.getTopLeft(find.text('Alien: Earth')).dy,
        greaterThan(tester.getBottomLeft(find.byType(ShowPoster)).dy));
    expect(tester.takeException(), isNull);
  });

  for (final (size, name, backdrop) in [
    (const Size(402, 874), 'Severance', null),
    (const Size(375, 812), 'Only Murders in the Building', '/show.jpg'),
    (const Size(340, 680), 'Only Murders in the Building', null),
    (const Size(844, 390), 'Severance', null),
    (const Size(1024, 860), 'Severance', '/show.jpg'),
  ]) {
    testWidgets(
        'show details stay level with the poster as ratings load at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = DelayedRegionalService();
      var shared = false;
      await tester.pumpWidget(Provider<RegionalTitleInfoService>.value(
        value: service,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: CustomScrollView(slivers: [
              ShowDetailHero(
                show: TvShow(
                    id: 101,
                    name: name,
                    backdropPath: backdrop,
                    firstAirDate: '2022-01-01',
                    numberOfSeasons: 2,
                    tmdbRating: 8.5),
                region: 'GB',
                onShare: () => shared = true,
              ),
            ]),
          ),
        ),
      ));
      void checkBottom(String label) {
        final poster = tester.getRect(find.byType(ShowPoster));
        final title = tester.getRect(find.text(name));
        expect(poster.width / poster.height, closeTo(2 / 3, .001));
        expect(title.left, greaterThan(poster.right));
        expect(title.top,
            greaterThan(tester.getBottomLeft(find.byTooltip('Share show')).dy));
        expect(tester.getBottomLeft(find.text(label)).dy,
            closeTo(poster.bottom, 1));
      }

      checkBottom('2022  ·  2 seasons');
      service.responses['GB']!.complete({
        'region': 'GB',
        'certifications': ['15'],
        'releases': [],
      });
      await tester.pumpAndSettle();
      checkBottom('Series rating · episodes may differ');
      await tester.tap(find.byTooltip('Share show'));
      expect(shared, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'the score meets the poster edge when there are no show dates or seasons',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: CustomScrollView(slivers: [
      ShowDetailHero(show: TvShow(id: 101, name: 'Severance', tmdbRating: 8.5)),
    ]))));
    expect(tester.getBottomLeft(find.byType(FlixiePill)).dy,
        closeTo(tester.getBottomLeft(find.byType(ShowPoster)).dy, 1));
  });
}
