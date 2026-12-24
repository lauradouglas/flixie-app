import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/safety/safety_service.dart';
import 'package:flixie_app/features/movies/data/media_review_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_reviews_section.dart';
import 'package:flixie_app/features/movies/presentation/widgets/review_card.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../support/api_fixture.dart';
import '../../support/watchlist_auth.dart';

Map<String, dynamic> _row(int i) => {
      'id': 'review-$i',
      'userId': 'author',
      'title': 'Alien review $i',
      'body': 'A slow build.',
      'rating': 9,
      'user': {
        'id': 'author',
        'username': 'Casey',
        'profileBadges': [
          {'badge': 'founder'}
        ]
      },
      'myReaction': 'LOVE',
      'reactions': {'LOVE': 12},
    };
Review _review(int i) => Review.fromJson(_row(i));

class _Viewer extends TestAuth {
  User? changed;
  @override
  User get dbUser => changed ?? super.dbUser;
  void switchUser() {
    changed = User.fromJson({'id': 'other'});
    notifyListeners();
  }
}

Future<void> _open(
    WidgetTester tester, TitleReviewPage page, _Viewer viewer) async {
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: viewer,
      child: MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: MediaReviewsSection(
                      page: page,
                      currentUserId: 'viewer',
                      onWriteReview: () {}))))));
  await tester.pumpAndSettle();
  expect(find.byType(ReviewCard), findsNWidgets(4));
  final all = find.text('See all ${page.total} reviews →');
  await tester.ensureVisible(all);
  await tester.tap(all);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(SafetyService.reset);
  for (final type in ReviewMediaType.values) {
    test(
        '${type.name} reads four reviews, then requests only the selected continuation',
        () async {
      final requests = <Uri>[];
      useApiFixture(MockClient((request) async {
        requests.add(request.url);
        return http.Response(
            jsonEncode(requests.length == 1
                ? {
                    'items': [for (var i = 1; i <= 4; i++) _row(i)],
                    'total': 6,
                    'nextCursor': 'first/page+'
                  }
                : {
                    'items': [_row(5), _row(6)],
                    'nextCursor': null
                  }),
            200);
      }));
      final page =
          await MediaReviewService.getReviews(type, 42, userId: 'viewer');
      expect(
          requests.single.path, '/users/${type.name.toUpperCase()}/42/reviews');
      expect(requests.single.queryParameters,
          {'page': 'true', 'userId': 'viewer'});
      expect(page.total, 6);
      expect(page.items.length, 4);
      expect(page.items.first.user!.profileBadges, ['founder']);
      expect(page.items.first.reactions, {'LOVE': 12});
      expect(page.items.first.myReaction, 'LOVE');
      final tail = await page.loadNext!();
      expect(requests.length, 2);
      expect(requests.last.queryParameters['cursor'], 'first/page+');
      expect(tail.items.map((item) => item.id), ['review-5', 'review-6']);
      expect(tail.loadNext, isNull);
    });
  }

  test(
      'legacy arrays are complete and a new or edited review updates the count once',
      () async {
    useApiFixture(MockClient(
        (_) async => http.Response(jsonEncode(List.generate(8, _row)), 200)));
    final page = await MediaReviewService.getReviews(ReviewMediaType.movie, 42,
        userId: 'viewer');
    expect(page.total, 8);
    expect(page.loadNext, isNull);
    final posted = page.withReview(_review(8));
    expect(posted.total, 9);
    expect(posted.withReview(_review(8)).total, 9);
    expect(posted.items.first.id, 'review-8');
    final preview = TitleReviewPage(page.items.take(4).toList(),
        total: 8, loadNext: () async => page);
    expect(preview.withReview(_review(6), editing: true).total, 8);
    expect(preview.withReview(_review(9)).loadNext, isNotNull);
  });

  test('incomplete counts and repeated cursors surface a retryable failure',
      () async {
    useApiFixture(MockClient((request) async => http.Response(
        jsonEncode({
          'items': [_row(1)],
          'total': 2,
          'nextCursor': request.url.queryParameters['cursor']
        }),
        200)));
    for (final cursor in [null, 'same-page']) {
      await expectLater(
          MediaReviewService.getReviews(ReviewMediaType.show, 42,
              userId: 'viewer', cursor: cursor),
          throwsFormatException);
    }
  });

  testWidgets(
      'See all retains the preview, retries a failed page and skips an overlapping review',
      (tester) async {
    useApiFixture(MockClient((_) async => http.Response('[]', 200)));
    final viewer = _Viewer();
    addTearDown(viewer.dispose);
    var reads = 0;
    final page = TitleReviewPage(List.generate(4, _review), total: 6,
        loadNext: () async {
      if (++reads == 1) throw StateError('offline');
      return TitleReviewPage([_review(3), _review(4), _review(5)]);
    });
    await _open(tester, page, viewer);
    await tester.pumpAndSettle();
    expect(find.text('All Reviews (6)'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(ListView),
            matching: find.byKey(const ValueKey('review-0'))),
        findsOneWidget);
    final retry = find.text('Couldn’t load more reviews · Retry');
    await tester.scrollUntilVisible(retry, 300,
        scrollable: find.byType(Scrollable).last);
    expect(reads, 1);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(reads, 2);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('review-5')), 300,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('All Reviews (6)'), findsOneWidget);
    expect(retry, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the next page waits for the reader to approach the end',
      (tester) async {
    useApiFixture(MockClient((_) async => http.Response('[]', 200)));
    final viewer = _Viewer();
    addTearDown(viewer.dispose);
    var reads = 0;
    final page = TitleReviewPage(List.generate(4, _review), total: 25,
        loadNext: () async {
      reads++;
      return TitleReviewPage(List.generate(20, (i) => _review(i + 4)),
          loadNext: () async {
        reads++;
        return TitleReviewPage([_review(24)]);
      });
    });
    await _open(tester, page, viewer);
    await tester.pumpAndSettle();
    expect(reads, 1);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('review-24')), 550,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.text('All Reviews (25)'), findsOneWidget);
  });

  testWidgets(
      'only one request is pending per page and changing account dismisses private reviews',
      (tester) async {
    useApiFixture(MockClient((_) async => http.Response('[]', 200)));
    final viewer = _Viewer();
    addTearDown(viewer.dispose);
    final response = Completer<TitleReviewPage>();
    var reads = 0;
    final page =
        TitleReviewPage(List.generate(4, _review), total: 40, loadNext: () {
      reads++;
      return response.future;
    });
    await _open(tester, page, viewer);
    await tester.drag(find.byType(ListView).last, const Offset(0, -1400));
    await tester.pump();
    expect(reads, 1);
    viewer.switchUser();
    await tester.pump();
    response.complete(TitleReviewPage([_review(10)]));
    await tester.pumpAndSettle();
    expect(find.text('All Reviews (40)'), findsNothing);
    expect(find.byKey(const ValueKey('review-10')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
