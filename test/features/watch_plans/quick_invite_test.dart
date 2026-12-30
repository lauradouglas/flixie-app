import 'dart:convert';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'dart:async';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/regional_title_info_service.dart';
import 'package:flixie_app/features/movies/presentation/pages/movie_detail_screen.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';
import '../../movie_detail_loading_test.dart' as detail;
import 'package:flutter/material.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watch_plans/data/unified_plan_reminders.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../support/unified_plan_fixture.dart';
import 'unified_watch_plans_test.dart' show open, viewer;
import 'package:flutter_test/flutter_test.dart';
import 'quick_invite_journey.dart';

Widget movieDetailFixture(detail.DelayedMovies movies) =>
    MultiProvider(providers: [
      Provider<MovieService>.value(value: movies),
      Provider<RegionalTitleInfoService>(
          create: (_) => detail.FixtureRegionalInfo()),
    ], child: const MovieDetailScreen(movieId: '348'));

Widget readyMovieDetail(List<Map<String, dynamic>> sent) {
  final movies = detail.DelayedMovies()..creditCalls = 1;

  useApiFixture(MockClient((request) async {
    final path = request.url.path;
    if (path == '/friends/viewer') {
      return http.Response(
          jsonEncode({
            'friendships': [
              {
                'id': 'edge',
                'friend': {
                  'id': 'jamie',
                  'username': 'Jamie',
                  'profileBadges': ['EARLY_ADOPTER']
                }
              }
            ],
            'pendingFriends': [],
            'requestedFriends': []
          }),
          200);
    }
    if (path == '/watch-plans' && request.method == 'POST') {
      sent.add(jsonDecode(request.body));
      return http.Response(
          jsonEncode(unifiedPlanJson(reply: 'pending')..['confirmed'] = false),
          201);
    }
    if (path.contains('/lists/containing/')) {
      return http.Response('{"listIds":[]}', 200);
    }
    if (path.endsWith('/friend-summary')) {
      return http.Response(
          '{"friendCount":0,"watchedCount":0,"favouriteCount":0,"watchlistCount":0}',
          200);
    }
    return http.Response(
        path.endsWith('/watch-providers') ? '{"watchProviders":[]}' : '[]',
        200);
  }));
  movies.core[348] = Completer<Movie>()
    ..complete(const Movie(
        id: 348,
        title: 'Alien',
        posterPath: 'http://127.0.0.1:8773/assets/images/why-flixie-alien.jpg',
        runtime: 117,
        overview: 'A crew encounters an alien.'));
  movies.providers.complete([]);
  movies.reviews.complete([]);
  return movieDetailFixture(movies);
}

class LostResponse extends UnifiedPlanFixtureService {
  @override
  Future<UnifiedWatchPlan> create(Map<String, dynamic> draft) async {
    if (creates.isEmpty) {
      creates.add(draft);
      throw const ApiException(statusCode: 0, message: 'Timed out');
    }
    return super.create(draft);
  }
}

void main() {
  testWidgets(
      'An uncertain save freezes the chosen audience until the same invitation is retried',
      (t) async {
    final service = LostResponse();
    await open(
        t,
        Scaffold(
            body: UnifiedPlanComposer(
                guided: true,
                viewer: viewer,
                service: service,
                initialFriendId: 'jamie',
                initialMovie: const MovieShort(id: 348, name: 'Alien'),
                onSaved: (_) {})));
    await t.tap(find.text('Invite Jamie'));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await t.tap(find.text('Retry same plan'));
    await t.pumpAndSettle();
    expect(service.creates, hasLength(2));
    expect(service.creates.first, service.creates.last);
  });
  testWidgets(
      'Movie detail action opens the chosen film and submits exactly one invitation',
      (t) async {
    final sent = <Map<String, dynamic>>[];
    await open(t, readyMovieDetail(sent));
    await t.pumpAndSettle();
    final plan = find.text('Watch with someone');
    await t.ensureVisible(plan);
    await t.tap(plan);
    await t.pumpAndSettle();
    expect(find.text('Who’s watching?'), findsOneWidget);
    expect(find.text('Choose a film'), findsNothing);
    await t.ensureVisible(find.text('Jamie'));
    await t.tap(find.text('Jamie'));
    await t.pumpAndSettle();
    await t.tap(find.text('Continue with Jamie'));
    await t.pumpAndSettle();
    expect(sent, isEmpty);
    await t.tap(find.text('Invite Jamie'));
    await t.pumpAndSettle();
    expect(sent.single['movies'], [348]);
    expect(sent.single['friendIds'], ['jamie']);
    expect(find.text('Opened plan'), findsOneWidget);
  });
  testWidgets('Film to one friend with a message and an explicit send',
      quickInviteJourney);

  testWidgets(
      'A date-first draft can be saved without a film on a narrow phone',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final service = UnifiedPlanFixtureService();
    await open(
        t,
        Scaffold(
            body: UnifiedPlanComposer(
                guided: true,
                viewer: viewer,
                service: service,
                onSaved: (_) {})),
        scale: 1.55);
    final start = find.text('Let’s plan a night');
    await t.ensureVisible(start);
    await t.tap(start);
    await t.pumpAndSettle();
    expect(service.creates, isEmpty);
    final save = find.text('Save my plan');
    await t.ensureVisible(save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(service.creates.single['movies'], isEmpty);
    expect(service.creates.single['version'], 2);
    expect(t.takeException(), isNull);
  });
  testWidgets(
      'A link draft needs deliberate creation and a retry keeps its identity',
      (t) async {
    final service = UnifiedPlanFixtureService()..failSave = true;
    await open(
        t,
        Scaffold(
            body: UnifiedPlanComposer(
                guided: true,
                viewer: viewer,
                service: service,
                initialMovie: const MovieShort(id: 348, name: 'Alien'),
                onSaved: (_) {})));
    final outside = find.text('Invite someone outside Flixie');
    await t.ensureVisible(outside);
    await t.tap(outside);
    await t.pumpAndSettle();
    expect(service.creates, isEmpty);
    final send = find.text('Create plan & preview link');
    await t.tap(send);
    await t.pumpAndSettle();
    service.failSave = false;
    await t.tap(send);
    await t.pumpAndSettle();
    expect(service.creates, hasLength(2));
    expect(service.creates.last['id'], service.creates.first['id']);
    expect(service.creates.last['openInvite'], true);
    expect(service.creates.last['friendIds'], isEmpty);
  });
  test('Stale votes and reminders stop after a decline or reopened choice', () {
    final data = unifiedPlanJson(reply: 'declined', timed: true);
    (data['votes'] as Map)['jamie'] = [348];
    final service = UnifiedPlanFixtureService(initial: data);
    expect(service.value.voters(348).map((p) => p.id), ['viewer']);
    expect(service.value.voted, 1);
    expect(unifiedPlanNeedsReminders(service.value, 'viewer'), isFalse);
    (data['people'] as List)[1]['response'] = 'joined';
    expect(unifiedPlanNeedsReminders(service.value, 'viewer'), isTrue);
    data['selectedMovieId'] = null;
    expect(unifiedPlanNeedsReminders(service.value, 'viewer'), isFalse);
  });
}
