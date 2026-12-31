import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/notification_opt_in.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_viewing_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, scrollTvControlIntoView;

void main() {
  final bell = find.byKey(const ValueKey('show-episode-reminder'));
  Future<TvDetailFixture> open(WidgetTester tester,
      {bool? enabled = false,
      double scale = 1,
      bool guest = false,
      bool caughtUp = true}) async {
    final fixture = TvDetailFixture()..install();
    addTearDown(fixture.dispose);
    if (guest) fixture.auth.account = null;
    fixture.showDetails = {
      'id': 101,
      'title': 'Harry Potter',
      if (enabled != null) 'userState': {'episodeReminderEnabled': enabled},
      'seasons': [
        {
          'id': 10,
          'seasonNumber': 1,
          'episodeCount': 2,
          'episodes': [
            for (int i = 1; i <= 2; i++)
              {
                'id': i,
                'seasonNumber': 1,
                'episodeNumber': i,
                'airDate': i == 1 ? '2000-01-01' : '2999-01-01',
                'name': 'Secret title',
                'userState': {'watched': caughtUp && i == 1}
              }
          ]
        }
      ],
    };
    await tester.pumpWidget(tvDetailApp(fixture, scale: scale));
    await tester.pumpAndSettle();
    await scrollTvControlIntoView(tester, find.byType(ShowViewingTimeline));
    return fixture;
  }

  testWidgets(
      'Episodes opens the reminder for a show with a released episode left',
      (tester) async {
    final fixture = await open(tester, caughtUp: false);
    fixture.onEpisodeReminder =
        (_) => http.Response('{"showId":101,"enabled":true}', 200);
    expect(bell, findsNothing);
    await tester.tap(find.byKey(const ValueKey('show-view-episodes')));
    await tester.pumpAndSettle();
    expect(bell.hitTestable(), findsOneWidget);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.text('Reminders on'), findsOneWidget);
    expect(fixture.progressWrites, isEmpty);
  });

  testWidgets(
      'the bell saves one private opt-in, then turns off without logging or saving the show',
      (tester) async {
    final fixture = await open(tester);
    final gate = Completer<http.Response>();
    final requests = <http.Request>[];
    fixture.onEpisodeReminder = (request) {
      requests.add(request);
      if (requests.length == 1) return gate.future;
      return http.Response('{"showId":101,"enabled":false}', 200);
    };
    await scrollTvControlIntoView(tester, bell);
    expect(find.text('Remind me'), findsOneWidget);
    expect(find.byType(NotificationOptIn), findsNothing);
    await tester.tap(bell);
    await tester.pump();
    await tester.tap(bell);
    await tester.pump();
    expect(requests.single.method, 'PUT');
    expect(requests.single.url.path, '/shows/101/episode-reminder');
    expect(requests.single.url.queryParameters['userId'], 'viewer');
    expect(jsonDecode(requests.single.body), {'enabled': true});
    expect(find.text('Reminders on'), findsNothing);
    gate.complete(http.Response('{"showId":101,"enabled":true}', 200));
    await tester.pumpAndSettle();
    expect(find.text('Reminders on'), findsOneWidget);
    expect(find.byType(NotificationOptIn), findsOneWidget);
    await tester.ensureVisible(bell);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(requests.length, 2);
    expect(jsonDecode(requests.last.body), {'enabled': false});
    expect(find.text('Remind me'), findsOneWidget);
    expect(find.byType(NotificationOptIn), findsNothing);
    expect(fixture.progressWrites, isEmpty);
    expect(fixture.writes.any((r) => r.url.path.contains('watchlist')), false);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a mismatched receipt retains the saved value and supports retry',
      (tester) async {
    final fixture = await open(tester, enabled: true);
    await scrollTvControlIntoView(tester, bell);
    fixture.onEpisodeReminder =
        (_) => http.Response('{"showId":404,"enabled":false}', 200);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.text('Reminders on'), findsOneWidget);
    expect(
        find.textContaining('Couldn’t confirm your reminder'), findsOneWidget);
    fixture.onEpisodeReminder =
        (_) => http.Response('{"showId":101,"enabled":false}', 200);
    await tester.tap(bell);
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn’t confirm your reminder'), findsNothing);
    expect(find.text('Remind me'), findsOneWidget);
  });

  testWidgets(
      'a reply after switching accounts cannot enable the next viewer’s bell',
      (tester) async {
    final fixture = await open(tester);
    final gate = Completer<http.Response>();
    fixture.onEpisodeReminder = (_) => gate.future;
    await scrollTvControlIntoView(tester, bell);
    await tester.tap(bell);
    await tester.pump();
    ApiClient.setToken(null);
    fixture.auth.select('other');
    await tester.pumpAndSettle();
    gate.complete(http.Response('{"showId":101,"enabled":true}', 200));
    await tester.pumpAndSettle();
    expect(find.text('Reminders on'), findsNothing);
    expect(find.text('Remind me'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final guest in [false, true]) {
    testWidgets('no bell for ${guest ? "a guest" : "a legacy server"}',
        (tester) async {
      await open(tester, guest: guest, enabled: guest ? true : null);
      expect(bell, findsNothing);
    });
  }
  for (final size in [
    const Size(320, 640),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('reminder fits at $size with larger text', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, enabled: true, scale: 2);
      await scrollTvControlIntoView(tester, bell);
      expect(tester.getSize(bell).height, greaterThanOrEqualTo(48));
      expect(find.text('Secret title'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
