import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/pages/close_friend_activity_page.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../support/api_fixture.dart';
import '../../support/unified_plan_fixture.dart';
import '../close_friends/recommendations_journey.dart'
    show SuggestionsFixture, press, sophie;

class PairFixture extends SuggestionsFixture {
  final calls = <Map>[];
  final plans = <Map>[];
  bool accepted = false, declined = false, sharing = true, failed = false;
  static const movie = {'id': 348, 'title': 'Alien', 'type': 'movie'};
  static const show = {'id': 348, 'title': 'Severance', 'type': 'show'};
  static const person = sophie;
  String? existingPlan;
  String? openedPlan;
  Map? outgoing;
  @override
  Future<http.Response> respond(http.Request req) async {
    final path = req.url.path;
    final body = req.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(req.body) as Map<String, dynamic>;
    http.Response send(Object row, [int code = 200]) =>
        http.Response(jsonEncode(row), code,
            headers: {'content-type': 'application/json; charset=utf-8'});
    if (path.endsWith('/friends/viewer')) {
      return send({
        'friendships': [
          {'id': 'f', 'friend': person}
        ],
        'pendingFriends': [],
        'requestedFriends': []
      });
    }
    if (path.endsWith('/groups/user/viewer')) return send([]);
    if (path.endsWith('/watch-plans') && req.method == 'POST') {
      plans.add(body);
      return send(unifiedPlanJson());
    }
    if (path.endsWith('/saved-for-us')) {
      return send({
        'friends': [
          {
            'user': person,
            'incoming': accepted || declined ? 0 : 1,
            'outgoing': outgoing == null ? 0 : 1
          }
        ]
      });
    }
    if (path.endsWith('/saved-for-us/s')) {
      return send({
        'friendId': 's',
        'matches': sharing,
        'sharing': sharing,
        'pending': [
          if (!accepted && !declined)
            {
              'id': 'one',
              'mine': false,
              'title': movie,
              'note': 'Friday at mine?'
            },
          if (outgoing != null) outgoing
        ],
        'items': [
          if (accepted)
            {
              'title': movie,
              'category': 'agreed',
              if (existingPlan != null) 'planId': existingPlan,
              'mine': false,
              'note': 'Friday at mine?'
            },
          if (sharing) {'title': show, 'category': 'both'},
          if (sharing)
            {
              'title': {'id': 5, 'type': 'movie', 'title': 'Arrival'},
              'category': 'one',
              'watchedBy': 's'
            },
        ],
        'together': [
          {
            'title': {'id': 7, 'title': 'Past Lives', 'type': 'movie'},
            'watchedOn': '2026-12-14'
          }
        ]
      });
    }
    if (path.endsWith('/s/sharing')) {
      sharing = body['enabled'];
      return send(body);
    }
    if (path.endsWith('/s/requests')) {
      calls.add(body);
      if (failed) return send({'error': 'bad request'}, 400);
      outgoing = {
        'id': body['id'],
        'mine': true,
        'title': body['type'] == 'show' ? show : movie,
        'note': body['note'],
        'watchedOn': body['watchedOn']
      };
      return send({'id': body['id']});
    }
    if (path.contains('/s/requests/')) {
      calls.add(body);
      final decision = body['decision'];
      if (decision == 'cancel') {
        outgoing = null;
      } else {
        accepted = decision == 'accept';
        declined = !accepted;
      }
      return send({
        'id': path.split('/').last,
        'status': {
          'cancel': 'cancelled',
          'accept': 'accepted',
          'decline': 'declined'
        }[decision]
      });
    }
    return super.respond(req);
  }

  Future<void> launch(WidgetTester t,
      {double scale = 1, bool action = false, Uri? notification}) async {
    useApiFixture(MockClient(respond));
    addTearDown(auth.dispose);
    decisions.addAll({'one': 'decline', 'two': 'decline'});
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => notification != null
              ? CloseFriendActivityPage(uri: notification)
              : action
                  ? const Scaffold(
                      body: SaveForUsAction(MovieShort(
                          id: 348, name: 'Severance', mediaType: 'show')))
                  : const WatchlistScreen()),
      GoRoute(
          path: '/plans/:id',
          builder: (_, state) {
            openedPlan = state.pathParameters['id'];
            return const Scaffold(body: Text('Opened existing plan flow'));
          })
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider(
              create: (_) => CloseFriendsController()..sync(auth)),
          ChangeNotifierProvider(
              create: (_) => SavedForUsController()..sync('viewer'))
        ],
        child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!))));
    await t.pumpAndSettle();
  }
}

Future<void> pairJourney(WidgetTester t) async {
  final f = PairFixture();
  await f.launch(t);
  await press(t, 'Saved for us');
  expect(find.text('“Friday at mine?”'), findsOneWidget);
  await press(t, 'Accept');
  expect(f.auth.current.movieWatchlist, isEmpty);
  expect(f.plans, isEmpty);
  expect(find.text('You both said yes'), findsOneWidget);
  await press(t, 'Start a Watch Plan');
  expect(find.text('Make a watch plan'), findsOneWidget);
  expect(f.plans, isEmpty);
  await press(t, 'Invite Sophie');
  expect(f.plans.single['movies'], [348]);
  expect(f.plans.single['friendIds'], ['s']);
  expect(f.plans.single.containsKey('showId'), false);
  expect(find.text('Opened existing plan flow'), findsOneWidget);
  await t.pumpWidget(const SizedBox());
}
