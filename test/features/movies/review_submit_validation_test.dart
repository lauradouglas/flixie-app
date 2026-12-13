import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import '../../support/api_fixture.dart';

class _Analytics extends ChangeNotifier implements AnalyticsController {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  final pending = Completer<void>();
  @override
  Future<void> reviewCreated(
          {required String contentType,
          required int contentId,
          String source = 'unknown',
          bool? recommended}) =>
      pending.future;
}

void main() {
  Future<void> open(WidgetTester tester, _Analytics analytics,
      ValueChanged<dynamic> saved) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(ChangeNotifierProvider<AnalyticsController>.value(
        value: analytics,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            useRootNavigator: true,
                            useSafeArea: true,
                            isScrollControlled: true,
                            builder: (_) => WriteReviewSheet(
                                movieId: 1417,
                                userId: 'fixture-viewer',
                                watchEntryId: 'fixture-watch-with-companion',
                                initialRating: 8,
                                onSubmitted: saved)),
                        child: const Text('Review saved watch')))))));
    await tester.tap(find.text('Review saved watch'));
    await tester.pumpAndSettle();
    final title =
        find.widgetWithText(TextFormField, 'Still thinking about that ending');
    final body =
        find.widgetWithText(TextFormField, 'What made this one memorable?');
    await tester.ensureVisible(title);
    await tester.enterText(title, 'A haunting fairytale');
    await tester.ensureVisible(body);
    await tester.enterText(body, 'A memorable film night with a friend.');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
  }

  testWidgets(
      'a rejected linked review shows its reason inside the open sheet and retries once',
      (tester) async {
    final analytics = _Analytics();
    final posts = <Map<String, dynamic>>[];
    var saved = 0;
    useApiFixture(MockClient((request) async {
      expect(request.url.path, '/users/add/MOVIE/review');
      final review =
          Map<String, dynamic>.from(jsonDecode(request.body)['review']);
      posts.add(review);
      if (posts.length == 1) {
        return http.Response(
            jsonEncode({'error': 'Please edit the wording in your review.'}),
            422);
      }
      return http.Response(
          jsonEncode({...review, 'id': 'fixture-review', 'movieId': 1417}),
          200);
    }));
    await open(tester, analytics, (_) => saved++);
    await tester.tap(find.text('Post review'));
    await tester.pumpAndSettle();
    expect(posts.length, 1);
    expect(
        find
            .descendant(
                of: find.byType(WriteReviewSheet),
                matching: find.text('Please edit the wording in your review.'))
            .hitTestable(),
        findsOneWidget);
    expect(find.text('A haunting fairytale'), findsOneWidget);
    expect(find.text('A memorable film night with a friend.'), findsOneWidget);
    expect(saved, 0);
    await tester.tap(find.text('Post review'));
    await tester.pumpAndSettle();
    expect(posts.length, 2);
    expect(posts.last['watchEntryId'], 'fixture-watch-with-companion');
    expect(posts.last['rating'], 8);
    expect(saved, 1);
    expect(find.byType(WriteReviewSheet), findsNothing);
    analytics.pending.complete();
    await tester.pump();
  });

  testWidgets(
      'a saved review closes immediately even while analytics remains pending',
      (tester) async {
    final analytics = _Analytics();
    var posts = 0, saved = 0;
    useApiFixture(MockClient((request) async {
      posts++;
      final review =
          Map<String, dynamic>.from(jsonDecode(request.body)['review']);
      return http.Response(
          jsonEncode({...review, 'id': 'fixture-review', 'movieId': 1417}),
          200);
    }));
    await open(tester, analytics, (_) => saved++);
    await tester.tap(find.text('Post review'));
    await tester.pumpAndSettle();
    expect(posts, 1);
    expect(saved, 1);
    expect(find.byType(WriteReviewSheet), findsNothing);
    analytics.pending.complete();
    await tester.pump();
  });
}
