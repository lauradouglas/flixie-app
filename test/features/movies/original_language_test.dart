import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/original_language.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/presentation/widgets/film_info_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_metadata.dart';

void main() {
  test('movie language survives parsing, copying and serialisation', () {
    for (final key in ['originalLanguage', 'original_language']) {
      final movie = Movie.fromJson({'id': 348, 'title': 'Alien', key: 'en'});
      expect(movie.originalLanguage, 'en');
      expect(
          Movie.fromJson(movie.copyWith(title: 'Alien').toJson())
              .originalLanguage,
          'en');
    }
    for (final key in [
      'originalLanguage',
      'original_language',
      'originLanguage'
    ]) {
      final show = TvShow.fromJson({'id': 70523, 'name': 'Dark', key: 'de'});
      expect(show.originalLanguage, 'de');
      expect(show.withEpisodeProgress({}).originalLanguage, 'de');
    }
    expect(originalLanguageLabel(' JA '), 'Japanese');
    expect(originalLanguageLabel(null), isNull);
    expect(originalLanguageLabel(''), isNull);
    expect(originalLanguageLabel('zz'), 'Unknown language (zz)');
  });

  testWidgets(
      'film and show details use readable original language and hide missing values',
      (tester) async {
    for (final size in [
      const Size(320, 700),
      const Size(844, 390),
      const Size(1024, 900)
    ]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: TextScaler.linear(scale)),
              child: const Scaffold(
                  body: SingleChildScrollView(
                      child: Column(children: [
                FilmInfoCard(
                    director: null,
                    writers: [],
                    producers: [],
                    movie:
                        Movie(id: 348, title: 'Alien', originalLanguage: 'en')),
                ShowInfoSection(
                    show: TvShow(
                        id: 1, name: 'Example show', originalLanguage: 'ja'),
                    credits: []),
              ]))),
            )));
        expect(find.text('Original language'), findsNWidgets(2));
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Japanese'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Column(children: [
      FilmInfoCard(
          director: null,
          writers: [],
          producers: [],
          movie: Movie(id: 348, title: 'Alien')),
      ShowInfoSection(show: TvShow(id: 1, name: 'Example show'), credits: []),
    ]))));
    expect(find.text('Original language'), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });
}
