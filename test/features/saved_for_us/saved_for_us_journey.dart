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
import 'package:flixie_app/features/saved_for_us/presentation/widgets/collection_friends.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../support/api_fixture.dart';
import '../../support/unified_plan_fixture.dart';
import '../close_friends/recommendations_journey.dart'
    show SuggestionsFixture, james, press, sophie;

class PairFixture extends SuggestionsFixture {
  final calls = <Map>[];
  final plans = <Map>[];
  bool accepted = false, declined = false, sharing = true, failed = false;
  bool includeJames = false;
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
    if (path.endsWith('/friendship-films/s')) {
      return send({
        'friend': sophie,
        'preferences': {'ratings': false, 'picks': false, 'shows': false},
        'otherPreferences': {'ratings': false, 'picks': false, 'shows': false},
        'nights': [
          {
            'id': 'plan:one',
            'date': '2026-12-15',
            'movie': movie,
            'watchPlan': true,
            'status': 'accepted'
          }
        ],
        'undatedNights': [
          {
            'id': 'plan:two',
            'date': null,
            'movie': movie,
            'watchPlan': true,
            'status': 'accepted'
          }
        ],
        'stats': {'count': 1, 'rated': 0, 'close': 0},
        'picks': [],
        'shows': [],
        'years': [2026],
        'recap': {
          'revision': 'rev',
          'status': 'draft',
          'template': {'year': 2026, 'count': 1, 'nights': 1}
        }
      });
    }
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
          },
          if (includeJames) {'user': james, 'incoming': 0, 'outgoing': 0}
        ]
      });
    }
    if (includeJames && path.endsWith('/saved-for-us/j')) {
      return send({
        'friendId': 'j',
        'matches': true,
        'sharing': true,
        'pending': [],
        'items': [
          {'title': movie, 'category': 'both'}
        ],
        'together': []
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
      if (notification != null || action)
        GoRoute(
            path: '/',
            builder: (_, __) => notification != null
                ? CloseFriendActivityPage(uri: notification)
                : const Scaffold(
                    body: SaveForUsAction(MovieShort(
                        id: 348, name: 'Severance', mediaType: 'show'))))
      else
        // Watchlist has its own navigator below the root prompt sheets.
        StatefulShellRoute.indexedStack(
            builder: (_, __, shell) => shell,
            branches: [
              StatefulShellBranch(routes: [
                GoRoute(
                    path: '/',
                    builder: (_, __) => const WatchlistScreen(embedded: true))
              ])
            ]),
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

Future<void> switchCollectionsJourney(WidgetTester t) async {
  final f = PairFixture()
    ..includeJames = true
    ..declined = true;
  await f.launch(t);
  await press(t, 'Saved for us');
  String? selection() =>
      t.widget<CollectionFriends>(find.byType(CollectionFriends)).selectedId;
  expect(selection(), 'j');
  expect(find.text('Alien'), findsOneWidget);
  await press(t, 'Sophie');
  expect(find.text('Your collections'), findsNothing);
  expect(selection(), 's');
  expect(find.text('Severance'), findsOneWidget);
  expect(find.text('Alien'), findsNothing);
  await press(t, 'James');
  expect(selection(), 'j');
  expect(find.text('Alien'), findsOneWidget);
  expect(find.text('Severance'), findsNothing);
  await press(t, 'Sophie');
  expect(find.text('Your friendship in films').hitTestable(), findsOneWidget);
  await press(t, 'Your friendship in films');
  expect(find.text('You & Sophie'), findsOneWidget);
  expect(find.text('2 completed Watch Plans'), findsOneWidget);
  await press(t, '1 film together');
  expect(find.text('15 Dec 2026 · Watch Plan'), findsOneWidget);
  expect(find.text('Date unsure · Watch Plan'), findsOneWidget);
  await press(t, '15 Dec 2026 · Watch Plan');
  expect(find.text('Completed Watch Plan'), findsOneWidget);
  await press(t, 'Done');
  await press(t, 'You & Sophie');
  await press(t, 'See your 2026 recap');
  expect(find.text('Includes 1 completed Watch Plan.'), findsOneWidget);
  await t.pumpWidget(const SizedBox());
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
