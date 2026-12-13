import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import '../features/movies/show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, scrollTvControlIntoView;

Future<void> seasonRatingsJourney(WidgetTester tester) async {
  Future<void> waitForOverallScore() async {
    final score = find.text('8 / 10');
    for (var attempt = 0; attempt < 50 && score.evaluate().isEmpty; attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(score, findsOneWidget,
        reason:
            'The existing overall score must finish loading independently.');
  }

  final fixture = TvDetailFixture()..seasonCount = 3;
  fixture.install();
  double? seasonRating;
  var failSave = true;
  final writes = <http.Request>[];
  final client = MockClient((request) async {
    if (request.url.path == '/shows/101/user/rating') {
      return http.Response('{"rating":8}', 200);
    }
    if (request.url.path == '/shows/101/season-ratings') {
      return http.Response(
          jsonEncode({
            'showId': 101,
            'minimumCommunityRatings': 3,
            'seasons': [
              for (var i = 1; i <= 3; i++)
                {
                  'seasonId': i,
                  'seasonNumber': i,
                  'name': 'Season $i',
                  'canRate': true,
                  'releaseStatus': 'released',
                  'community': {
                    'average': [8.9, 7.8, 6.2][i - 1],
                    'count': 42
                  },
                  'friends': {
                    'average': [9, 8, 6.5][i - 1],
                    'count': 3
                  },
                  'userRating': i == 3 ? seasonRating : 8.5,
                },
            ]
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    }
    if (request.url.path == '/shows/101/season-ratings/3') {
      writes.add(request);
      if (failSave) return http.Response('{"error":"Please try again"}', 503);
      if (request.method == 'DELETE') {
        seasonRating = null;
        return http.Response('', 204);
      }
      seasonRating = (jsonDecode(request.body)['rating'] as num).toDouble();
      return http.Response(
          jsonEncode(
              {'seasonId': 3, 'seasonNumber': 3, 'rating': seasonRating}),
          200);
    }
    final copy = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..bodyBytes = request.bodyBytes;
    return http.Response.fromStream(await fixture.client.send(copy));
  });
  ApiClient.useClientForTesting(client);
  try {
    await tester.pumpWidget(tvDetailApp(fixture));
    await tester.pumpAndSettle();
    await scrollTvControlIntoView(tester, find.text('Ratings'));
    await tester.tap(find.text('Ratings'));
    await tester.pumpAndSettle();
    await scrollTvControlIntoView(tester, find.text('Rate this season'));
    await tester.pumpAndSettle();
    expect(find.text('6.2 / 10'), findsOneWidget);
    await tester.tap(find.text('Rate this season').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsOneWidget);
    expect(find.text('Rate Season 3'), findsOneWidget);
    await waitForOverallScore();
    tester.widget<Slider>(find.byType(Slider)).onChanged!(6.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save season rating'));
    await tester.pumpAndSettle();
    expect(find.text('Your season rating couldn’t be saved. Please try again.'),
        findsOneWidget);
    expect(find.text('6.5 / 10'), findsOneWidget);
    failSave = false;
    await tester.tap(find.text('Save season rating'));
    await tester.pumpAndSettle();
    expect(seasonRating, 6.5);
    expect(find.text('Rate Season 3'), findsNothing);
    expect(find.text('6.5 / 10'), findsOneWidget);
    expect(fixture.watched.values.every((v) => !v), isTrue);
    expect(
        tester
            .widget<FlixiePill>(find.widgetWithText(FlixiePill, 'You'))
            .selected,
        isTrue);
    expect(find.byKey(const ValueKey('season-point-3')), findsOneWidget);
    expect(writes.map((r) => jsonDecode(r.body)['rating']), [6.5, 6.5]);
    await scrollTvControlIntoView(tester, find.text('Edit your season rating'));
    await tester.tap(find.text('Edit your season rating').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsOneWidget);
    await waitForOverallScore();
    await tester.ensureVisible(find.text('Remove season rating'));
    await tester.tap(find.text('Remove season rating'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove rating'));
    await tester.pumpAndSettle();
    expect(seasonRating, isNull);
    expect(writes.last.method, 'DELETE');
    expect(
        writes.every((r) => jsonDecode(r.body)['userId'] == 'viewer'), isTrue,
        reason:
            'Every write remains bound to the account that opened the draft, including transport retries.');
    expect(find.text('Unrated'), findsOneWidget);
    expect(
        fixture.writes.where((r) =>
            r.url.path.contains('/progress') ||
            r.url.path.contains('/add/rating')),
        isEmpty);
    final savedWrites = writes.length;
    await scrollTvControlIntoView(tester, find.text('Rate this season'));
    await tester.tap(find.text('Rate this season').hitTestable());
    await tester.pumpAndSettle();
    tester.widget<Slider>(find.byType(Slider)).onChanged!(9);
    await tester.pumpAndSettle();
    fixture.auth.select('another-viewer');
    await tester.pumpAndSettle();
    expect(find.text('Rate Season 3'), findsNothing);
    expect(writes.length, savedWrites,
        reason:
            'An old account draft must close without saving into the next account.');
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox());
    fixture.dispose();
    client.close();
  }
}
