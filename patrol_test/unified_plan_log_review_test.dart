// Debug-only journey with fictional accounts and isolated API responses.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol/patrol.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import '../test/features/watch_plans/unified_plan_logging_test.dart'
    show openPlan, rating;
import '../test/support/unified_plan_fixture.dart';

void main() => patrolTest(
        'Log an early shared viewing, rate it and post a linked review with retry',
        ($) async {
      final firstDate = DateTime.now()
          .subtract(const Duration(days: 2))
          .toUtc()
          .toIso8601String();
      final json = unifiedPlanJson(timed: true)
        ..['firstWatch'] = {'userId': 'jamie', 'watchedAt': firstDate};
      final service = UnifiedPlanFixtureService(initial: json);
      final reviews = <Map<String, dynamic>>[];
      final client = MockClient((r) async {
        if (r.method == 'GET' && r.url.path == '/movies/id/348') {
          return http.Response(
              jsonEncode({
                'id': 348,
                'title': 'Alien',
                'releaseDate': '1979-05-25',
                'status': 'Released'
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }
        if (r.method == 'POST' && r.url.path == '/users/add/MOVIE/review') {
          final body = Map<String, dynamic>.from(jsonDecode(r.body)['review']);
          reviews.add(body);
          if (reviews.length == 1) {
            return http.Response(
                jsonEncode({'error': 'Couldn’t save this review. Try again.'}),
                422,
                headers: {'content-type': 'application/json; charset=utf-8'});
          }
          return http.Response(
              jsonEncode({...body, 'id': 'fixture-review', 'movieId': 348}),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }
        throw StateError(
            'Unexpected fixture request: ${r.method} ${r.url.path}');
      });
      ApiClient.useClientForTesting(client);
      addTearDown(() {
        ApiClient.useClientForTesting(null);
        client.close();
      });
      await openPlan($.tester, service);
      expect(find.textContaining('Watched on'), findsOneWidget);
      await $(find.text('Log my watch')).tap();
      await $.tester.ensureVisible(rating(9));
      await $(rating(9)).tap();
      await $.tester.ensureVisible(find.text('Recommend'));
      await $(find.text('Recommend')).tap();
      await $.tester.ensureVisible(find.text('Write a review next'));
      await $(find.text('Write a review next')).tap();
      await $(find.text('Save & write review')).tap();
      await $(find.byType(WriteReviewSheet)).waitUntilVisible();
      expect(service.logs, hasLength(1));
      expect(service.logs.single['rating'], 9);
      expect(service.logs.single['watchedAt'], firstDate);
      expect(service.value.schedule!.at.year, 2099);
      final editor =
          $.tester.widget<WriteReviewSheet>(find.byType(WriteReviewSheet));
      expect(editor.watchEntryId, 'fixture-viewer-watch');
      expect(editor.initialRating, 9);
      if (const bool.fromEnvironment('CAPTURE_WATCH_PLAN_REVIEW')) {
        debugPrint('WATCH_PLAN_REVIEW_CAPTURE_READY');
        await Future<void>.delayed(const Duration(seconds: 20));
      }
      final title = find.widgetWithText(
          TextFormField, 'Still thinking about that ending');
      final body =
          find.widgetWithText(TextFormField, 'What made this one memorable?');
      await $(title).enterText('Perfect tension');
      await $(body).enterText('The quiet moments are terrifying.');
      FocusManager.instance.primaryFocus?.unfocus();
      await $.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 350));
      await $(find.text('Contains spoilers')).tap();
      await $.pumpAndSettle();
      expect($.tester.widgetList<Switch>(find.byType(Switch)).last.value, true);
      await $(find.text('Post review')).tap();
      expect(reviews, hasLength(1),
          reason: 'posting must reach the review API');
      await $(find.text('Couldn’t save this review. Try again.'))
          .waitUntilVisible();
      expect(service.logs, hasLength(1),
          reason: 'retrying a review never logs another watch');
      await $(find.text('Post review')).tap();
      await $.pumpAndSettle();
      expect(find.byType(WriteReviewSheet), findsNothing);
      expect(reviews, hasLength(2));
      expect(reviews.last['watchEntryId'], 'fixture-viewer-watch');
      expect(reviews.last['containsSpoilers'], true);
      expect(service.logs, hasLength(1));
    });
