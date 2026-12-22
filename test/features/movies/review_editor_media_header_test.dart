import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review/review_editor_media_header.dart';
import '../../support/api_fixture.dart';

void main() {
  testWidgets(
      'missing caller poster resolves film artwork and keeps rounded 2:3 slot',
      (tester) async {
    var reads = 0;
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/movies/id/969681');
      reads++;
      return http.Response(
          jsonEncode({
            'id': 969681,
            'title': 'Spider-Man: Brand New Day',
            'posterPath': '/film-poster.jpg'
          }),
          200);
    }));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
            body: ReviewEditorMediaHeader(
                movieId: 969681, title: 'Spider-Man: Brand New Day'))));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.byKey(const ValueKey('review-media-context-card')),
        findsOneWidget);
    expect(find.text('Film review'), findsOneWidget);
    expect(find.text('Spider-Man: Brand New Day'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('review-film-poster'))),
        const Size(56, 84));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url,
        'https://image.tmdb.org/t/p/w185/film-poster.jpg');
    expect(image.fit, BoxFit.contain);
    expect(tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
        BorderRadius.circular(6));
  });

  testWidgets('missing show artwork reads a public summary without episodes',
      (tester) async {
    final reads = <Uri>[];
    useApiFixture(MockClient((request) async {
      reads.add(request.url);
      return http.Response(
          '{"id": 101, "name": "Alien: Earth", "posterPath": "/earth.jpg"}',
          200);
    }));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
            body:
                ReviewEditorMediaHeader(showId: 101, title: 'Alien: Earth'))));
    await tester.pumpAndSettle();
    expect(reads.single.path, '/shows/id/101');
    expect(reads.single.queryParameters, {'summary': 'true'});
    expect((tester.widget<Image>(find.byType(Image)).image as NetworkImage).url,
        endsWith('/earth.jpg'));
  });

  testWidgets('provided artwork is used without a metadata request',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: ReviewEditorMediaHeader(
                title: 'Alien',
                poster: '/alien.jpg',
                loadPoster: () async =>
                    throw StateError('Should not fetch supplied artwork')))));
    await tester.pumpAndSettle();
    expect((tester.widget<Image>(find.byType(Image)).image as NetworkImage).url,
        'https://image.tmdb.org/t/p/w185/alien.jpg');
  });
}
