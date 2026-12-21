import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_detail_hero.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/api_fixture.dart';

class _RegionalInfo extends RegionalTitleInfoService {
  @override
  Future<Map<String, dynamic>> load(int id, bool isShow, String region) async =>
      {'region': region, 'certifications': [], 'releases': []};
}

void main() {
  for (final oldRuntime in [null, 0]) {
    test('opening an unrated film refreshes cached runtime=$oldRuntime',
        () async {
      final service = MovieService()..clearCache();
      addTearDown(service.clearCache);
      MovieCacheService().cacheMovie(
          Movie(id: 1003596, title: 'Avengers: Doomsday', runtime: oldRuntime));
      var reads = 0;
      useApiFixture(MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/movies/id/1003596'));
        expect(request.url.queryParameters.containsKey('userId'), isFalse);
        reads++;
        return http.Response(
            jsonEncode({
              'id': 1003596,
              'title': 'Avengers: Doomsday',
              'runtime': 150,
            }),
            200);
      }));
      expect((await service.getMovieById(1003596)).runtime, 150);
      expect((await service.getMovieById(1003596)).runtime, 150);
      expect(reads, 1,
          reason: 'Recovered runtime is shared, without rating it');
    });
  }
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
    const Size(820, 1180),
    const Size(1194, 834),
  ]) {
    testWidgets('unrated film keeps runtime when scores unlock at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const viewer = 'fictional-runtime-viewer';
      SharedPreferences.setMockInitialValues({
        MovieRatingPrivacy.storageKey(viewer): true,
      });
      final privacy = MovieRatingPrivacy(loadRatings: (_) async => {});
      addTearDown(privacy.dispose);
      privacy.syncUser(viewer);
      await tester.runAsync(() async {
        await Future<void>.delayed(Duration.zero);
        await privacy.refreshRatings();
      });
      final service = MovieService()..clearCache();
      addTearDown(service.clearCache);
      var metadataReads = 0;
      useApiFixture(MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/movies/id/1003596'));
        expect(request.url.queryParameters.containsKey('userId'), isFalse);
        metadataReads++;
        return http.Response(
            jsonEncode({
              'id': 1003596,
              'title': 'Avengers: Doomsday',
              // Synthetic duration: this is not a claim about the final film.
              'runtime': 150,
              'tmdbVoteAverage': 8.2,
              'tmdbVoteCount': 100,
            }),
            200);
      }));
      final movie = await tester.runAsync(() => service.getMovieById(1003596));
      expect(privacy.hides(movie!.id), isTrue);
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<MovieRatingPrivacy>.value(value: privacy),
            Provider<RegionalTitleInfoService>(create: (_) => _RegionalInfo()),
          ],
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!),
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: MovieDetailHero(
                          movie: movie,
                          region: 'GB',
                          onShowScoreInfo: () {}))))));
      await tester.pumpAndSettle();
      expect(find.text('Rate to see scores'), findsOneWidget);
      expect(find.text('8.2/10'), findsNothing);
      expect(find.text('2h 30m'), findsOneWidget);
      expect(tester.takeException(), isNull);

      privacy.ratingSaved(viewer, movie.id, 8);
      await tester.pump();
      expect(find.text('8.2/10'), findsOneWidget);
      expect(find.text('2h 30m'), findsOneWidget);
      expect(metadataReads, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
