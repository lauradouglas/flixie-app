import 'package:flutter/material.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_hero.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/show.dart';

void main() {
  testWidgets('show badge hides source label but info explains TMDB fallback', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CustomScrollView(slivers: [
      ShowDetailHero(show: TvShow.fromJson({'id': 1399, 'name': 'Game of Thrones',
        'tmdbRating': 8.5, 'flixieRatingCount': 3})),
    ]))));
    await tester.pumpAndSettle();
    expect(find.text('8.5/10'), findsOneWidget);
    expect(find.textContaining('8.5/10  TMDB'), findsNothing);
    final info = find.byTooltip('About show ratings');
    expect(tester.getSize(info).width, greaterThanOrEqualTo(44));
    await tester.tap(info);
    await tester.pumpAndSettle();
    expect(find.text('TMDB'), findsOneWidget);
    expect(find.textContaining('shown from 20 Flixie raters'), findsOneWidget);
  });

  test(
      'TMDB is used until 20 distinct Flixie raters and source survives copying',
      () {
    final small = TvShow.fromJson({
      'id': 1399,
      'name': 'Game of Thrones',
      'tmdbRating': 8.6,
      'voteCount': 0,
      'flixieScore': 7.2,
      'flixieRatingCount': 19
    });
    expect(small.displayScore, 8.6);
    expect(small.displayScoreSource, 'TMDB');
    final established =
        TvShow.fromJson({...small.toJson(), 'flixieRatingCount': 20});
    expect(established.displayScore, 7.2);
    expect(established.displayScoreSource, 'FlixScore');
    expect(TvShow.fromJson(established.toJson()).displayScore, 7.2);
  });
  test(
      'legacy TMDB average is usable without a vote count and missing data stays empty',
      () {
    expect(const TvShow(id: 1, name: 'Fixture', voteAverage: 8.1).displayScore,
        8.1);
    expect(const TvShow(id: 1, name: 'Fixture').displayScore, isNull);
  });
}
