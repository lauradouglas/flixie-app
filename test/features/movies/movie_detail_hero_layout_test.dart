import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_detail_hero.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../support/context_sheet_capture.dart' show loadSheetFonts;

class _RegionalInfo extends RegionalTitleInfoService {
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) async =>
      {
        'region': region,
        'certifications': ['15'],
        'releases': []
      };
}

void main() {
  setUpAll(loadSheetFonts);

  for (final (width, scale, title, hasTrailer) in [
    (402.0, 1.0, 'Digger', true),
    (402.0, 1.0, 'Digger', false),
    (320.0, 1.0, 'The Grand Budapest Hotel', true),
    (390.0, 2.0, 'The Grand Budapest Hotel', true),
    (844.0, 1.0, 'The Grand Budapest Hotel', true),
  ]) {
    testWidgets(
        'film information stays grouped and readable at $width × $scale (trailer $hasTrailer)',
        (tester) async {
      tester.view.physicalSize = Size(width, width == 844 ? 390 : 874);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final movie = Movie.fromJson({
        'id': 42,
        'title': title,
        'releaseDate': '${DateTime.now().year}-01-01',
        'runtime': 106,
        'tmdbVoteAverage': 7.5,
        'tmdbVoteCount': 100,
        if (hasTrailer)
          'videos': [
            {'key': 'test-trailer', 'videoTypeName': 'Trailer'}
          ],
      });
      var opened = false;
      await tester.pumpWidget(Provider<RegionalTitleInfoService>(
        create: (_) => _RegionalInfo(),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: MovieDetailHero(
                movie: movie,
                region: 'GB',
                onShowScoreInfo: () => opened = true,
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final poster = tester.getRect(find.byType(Hero));
      final heading = tester.getRect(find.text(title));
      final last = tester.getRect(
          hasTrailer ? find.text('Watch trailer') : find.byType(FlixiePill));
      expect(poster.width / poster.height, closeTo(2 / 3, .001));
      expect(find.textContaining('1h 46m'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('7.5/10'), findsOneWidget);
      if (width == 402) {
        expect(heading.top - poster.top, greaterThan(28));
        if (hasTrailer) {
          expect(last.center.dy - tester.getCenter(find.text('7.5/10')).dy,
              lessThan(46));
        }
      }
      if (scale > 1) {
        expect(heading.top, greaterThan(poster.bottom));
      } else {
        expect(heading.left, greaterThan(poster.right));
        expect(last.bottom, closeTo(poster.bottom, 1));
        if (hasTrailer) {
          final button = find.widgetWithText(TextButton, 'Watch trailer');
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        }
      }
      await tester.ensureVisible(find.byTooltip('About film ratings'));
      await tester.tap(find.byTooltip('About film ratings'));
      expect(opened, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
