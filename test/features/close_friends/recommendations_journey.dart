import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import '../../support/library_posters.dart';
import '../../support/watchlist_controls.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/sharing/models/chat_share_media.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_movie_row.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/api_fixture.dart';
import '../watchlist/watchlist_partial_library_actions_test.dart'
    show ActionAuth;

const sophie = {
  'id': 's',
  'username': 'sophiesays',
  'firstName': 'Sophie',
  'profileBadges': [
    {'badge': 'OG_USER'}
  ]
};
const james = {'id': 'j', 'username': 'jamesinspace', 'firstName': 'James'};
const priya = {'id': 'p', 'username': 'priyaplays', 'firstName': 'Priya'};
const severance = {
  'id': 95396,
  'posterPath': '/fixture-severance.jpg',
  'title': 'Severance',
  'numberOfSeasons': 2,
  'numberOfEpisodes': 19,
  'firstAirDate': '2022-01-01',
  'genres': ['Drama']
};
const alien = {
  'id': 348,
  'posterPath': '/fixture-alien.jpg',
  'title': 'Alien',
  'releaseDate': '1979-01-01',
  'genres': ['Horror']
};
const owner = User(
    id: 'viewer',
    username: 'Me',
    email: '',
    iconColorId: 0,
    completedSetup: true,
    darkMode: true,
    movieWatchlist: [],
    showWatchlist: [],
    watchedMovies: [],
    watchedShows: []);

class SuggestionsFixture {
  final auth = ActionAuth()..current = owner;
  final members = {'s', 'j'};
  bool incoming = false, outgoingInvite = false, legacy = false;
  final responses = <String>[];
  final decisions = <String, String>{};
  String? filmNote = 'For our next horror night.';
  void withSavedTitles() {
    decisions.addAll({'one': 'accept', 'two': 'accept'});
    auth.current = owner.copyWith(movieWatchlist: [
      WatchlistMovie(
          id: 'a',
          userId: owner.id,
          movieId: 348,
          createdAt: '2026-12-28',
          movie: WatchlistMovieDetails.fromJson(alien)),
      // TMDB can assign the same ID to a film and a show.
      const WatchlistMovie(
          id: 'b',
          userId: 'viewer',
          movieId: 95396,
          createdAt: '2026-12-27',
          movie: WatchlistMovieDetails(id: 95396, title: 'Manual save')),
    ], showWatchlist: [
      {
        'id': 'c',
        'userId': owner.id,
        'showId': 95396,
        'show': severance,
        'createdAt': '2026-12-29'
      }
    ]);
  }

  final sent = <Map>[];
  bool reject = false;
  bool withPick = false;
  final invitationBodies = <Map>[];
  Map<String, dynamic> get pick => {
        'id': 'attached',
        'type': 'movie',
        'status': decisions['attached'] == 'accept' ? 'accepted' : 'pending',
        'note': 'Remember our first horror night?',
        'sender': priya,
        'title': alien,
        'createdAt': '2026-12-31T09:00:00Z'
      };
  List<Map> targets = [priya];
  Future<http.Response> respond(http.Request request) async {
    final path = request.url.path;
    final body = request.body.isEmpty ? {} : jsonDecode(request.body) as Map;
    http.Response reply(Object data, [int code = 200]) =>
        http.Response(jsonEncode(data), code,
            headers: {'content-type': 'application/json; charset=utf-8'});
    if (path.endsWith('/friends/viewer')) {
      return reply({
        'friendships': [
          for (final person in [sophie, james, priya])
            {'id': person['id'], 'friend': person}
        ]
      });
    }
    if (path.endsWith('/close-friends')) {
      return reply({
        'requests': [
          if (incoming || outgoingInvite)
            {
              'id': 'invite',
              'user': priya,
              'incoming': incoming,
              if (withPick) 'hasRecommendation': true
            }
        ],
        'legacy': [if (legacy) priya],
        'friends': [
          for (final p in [sophie, james, priya])
            if (members.contains(p['id'])) p
        ]
      });
    }
    if (path.endsWith('/close-friends/requests')) {
      expect(request.method, 'POST');
      if (body.containsKey('recommendation')) {
        invitationBodies.add(body);
        if (reject) return reply({'error': 'Check your note.'}, 400);
        withPick = true;
      } else {
        expect(body, {'friendId': 'p'});
      }
      outgoingInvite = true;
      return reply({
        'id': 'invite',
        'status': 'pending',
        if (withPick) 'hasRecommendation': true
      });
    }
    if (path.endsWith('/close-friends/requests/invite')) {
      expect(request.method, 'PUT');
      expect(request.url.queryParameters['notifySender'], 'true');
      if (reject) return reply({'error': 'Unavailable'}, 404);
      final action = body['decision'] as String;
      expect(action == 'cancel' ? outgoingInvite : incoming, isTrue);
      responses.add(action);
      if (action == 'accept') {
        members.add('p');
        legacy = false;
      }
      incoming = outgoingInvite = false;
      return reply({
        'id': 'invite',
        if (withPick && action == 'accept') 'recommendation': pick,
        'status': {
          'accept': 'accepted',
          'decline': 'declined',
          'cancel': 'cancelled'
        }[action]
      });
    }
    if (path.endsWith('/recipients')) return reply({'friends': targets});
    if (path.endsWith('/recommendations')) {
      if (request.method == 'POST') {
        sent.add(body);
        if (reject) return reply({'error': 'Check your note.'}, 400);
        return reply({'alreadySent': false});
      }
      return reply({
        'items': [
          if (withPick &&
              members.contains('p') &&
              decisions['attached'] != 'decline')
            pick,
          if (decisions['one'] != 'decline' &&
              (members.contains('s') || decisions['one'] == 'accept'))
            {
              'id': 'one',
              'type': 'show',
              'status': decisions['one'] == 'accept' ? 'accepted' : 'pending',
              'note':
                  'You loved Black Mirror. Watch the first episode and call me!',
              'sender': sophie,
              'isCloseFriend': members.contains('s'),
              'title': severance,
              'createdAt': '2026-12-29T09:00:00Z'
            },
          if (decisions['two'] != 'decline' && members.contains('j'))
            {
              'id': 'two',
              'type': 'movie',
              'status': decisions['two'] == 'accept' ? 'accepted' : 'pending',
              'note': filmNote,
              'sender': james,
              'title': alien,
              'createdAt': '2026-12-28T09:00:00Z'
            },
        ]
      });
    }
    if (path.contains('/recommendations/')) {
      expect(request.url.queryParameters['notifySender'], 'true');
      final id = request.url.pathSegments.last;
      if (reject) return reply({'error': 'Unavailable'}, 404);
      decisions[id] = body['decision'];
      final accepted = body['decision'] == 'accept';
      return reply({
        'id': id,
        'status': accepted ? 'accepted' : 'declined',
        if (accepted)
          'saved': {
            'userId': 'viewer',
            'id': 'saved',
            'removed': false,
            'createdAt': '2026-12-29',
            if (id == 'one') ...{
              'showId': 95396,
              'show': severance
            } else ...{
              'movieId': 348,
              'movie': alien
            }
          }
      });
    }
    if (path.contains('/close-friends/')) {
      final id = request.url.pathSegments.last;
      expect(body['active'], isFalse);
      members.remove(id);
      legacy = false;
      return reply({'senderId': id, 'active': body['active']});
    }
    if (path.endsWith('/friend-recommendations')) {
      return reply({
        'items': [
          for (final id in body['movieIds'] ?? body['showIds'] ?? [])
            {
              'movieId': '$id',
              'recommendPercent': 0,
              'friendCount': 0,
              'recommendedCount': 0,
              'friends': []
            }
        ]
      });
    }
    return reply(
        {'stream': [], 'rent': [], 'buy': [], 'watchProviders': [], 'ids': []});
  }

  Future<void> open(WidgetTester t,
      {double scale = 1,
      bool light = false,
      bool pairs = false,
      Widget? page}) async {
    addTearDown(auth.dispose);
    useApiFixture(MockClient(respond));
    await primeLibraryPosters(t, const {
      'severance': 'welcome/severance.jpg',
      'alien': 'why-flixie-alien.jpg'
    });
    await t.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          if (pairs)
            ChangeNotifierProvider(
                create: (_) => SavedForUsController()..sync(auth.current.id)),
          ChangeNotifierProxyProvider<AuthProvider, CloseFriendsController>(
              create: (_) => CloseFriendsController(),
              update: (_, a, c) => c!..sync(a))
        ],
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: page ??
                const Scaffold(
                    backgroundColor: FlixieColors.background,
                    body: SafeArea(
                        child: SingleChildScrollView(
                            child: Column(children: [
                      CloseFriendsEntry(),
                      RecommendTitleAction(ChatShareMedia(
                          id: 95396, title: 'Severance', isShow: true)),
                    ])))))));
    await t.pumpAndSettle();
  }
}

Future<void> press(WidgetTester t, String text) async {
  final button = find.text(text).first;
  await t.ensureVisible(button);
  await t.pumpAndSettle();
  await t.tap(button);
  await t.pumpAndSettle();
}

Future<void> closeRequestJourney(WidgetTester t) async {
  final data = SuggestionsFixture();
  await data.open(t);
  await press(t, 'Close Friends');
  expect(find.text('2 Close Friends'), findsOneWidget);
  await t.enterText(find.byType(TextField), 'priyaplays');
  await t.pumpAndSettle();
  expect(find.text('Sophie'), findsNothing);
  await press(t, 'Add');
  expect(data.outgoingInvite, isFalse);
  await press(t, 'Send request');
  expect(data.members, isNot(contains('p')));
  expect(data.outgoingInvite, isTrue);
  expect(find.text('2 Close Friends'), findsOneWidget);
  await press(t, 'Cancel request');
  expect(data.responses, ['cancel']);
  await press(t, 'Done');
  data.incoming = true;
  await press(t, 'Close Friends');
  await press(t, 'Accept');
  expect(data.responses, ['cancel', 'accept']);
  expect(data.members, contains('p'));
  expect(find.text('3 Close Friends'), findsOneWidget);
  await t.enterText(find.byType(TextField), 'priyaplays');
  await t.pumpAndSettle();
  await press(t, 'Remove');
  await press(t, 'Cancel');
  expect(data.members, contains('p'));
  await press(t, 'Remove');
  await press(t, 'Remove from Close Friends');
  expect(data.members, isNot(contains('p')));
  await press(t, 'Done');
  expect(find.text('Sophie, James'), findsOneWidget);
  await t.pumpWidget(const SizedBox());
}

Future<void> recommendationsJourney(WidgetTester t) async {
  final data = SuggestionsFixture();
  await data.open(t, page: const WatchlistScreen());
  final inbox = find.byTooltip('Recommendations · 2 titles waiting for you');
  expect(inbox, findsOneWidget);
  await tapWatchlistControl(t, inbox);
  expect(find.textContaining('Black Mirror'), findsOneWidget);
  await press(t, 'Accept');
  expect(data.auth.current.showWatchlist!.single['showId'], 95396);
  expect(data.auth.current.movieWatchlist, isEmpty);
  await t.pump(const Duration(seconds: 6));
  await t.pumpAndSettle();
  await press(t, 'Decline');
  expect(data.decisions, {'one': 'accept', 'two': 'decline'});
  expect(data.auth.current.movieWatchlist, isEmpty);
  await press(t, 'View Watchlist');
  await t.scrollUntilVisible(find.text('Recommended by Sophie'), 140,
      scrollable: find.byType(Scrollable).first);
  expect(find.text('Severance'), findsOneWidget);
  expect(
      find.text(
          '“You loved Black Mirror. Watch the first episode and call me!”'),
      findsOneWidget);
  expect(find.textContaining('For our next horror night.'), findsNothing);
  expect(
      find.descendant(
          of: find.byType(WatchlistMovieRow), matching: find.byType(Divider)),
      findsNothing);
  expect(find.text('Recommended by James'), findsNothing);
  await openWatchlistFilters(t);
  await chooseWatchlistFilter(t, 'Close Friends');
  await press(t, 'Sophie');
  await applyWatchlistFilters(t);
  expect(find.text('From Sophie'), findsOneWidget);
  expect(find.text('Severance'), findsOneWidget);
  await press(t, 'From Sophie');
  await press(t, 'All titles');
  expect(
      t
          .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
          .any((a) => a.profileBadges.contains('OG_USER')),
      true);
  await t.pumpWidget(const SizedBox());
}

Future<void> combinedInviteJourney(WidgetTester t) async {
  final sender = SuggestionsFixture()
    ..targets = []
    ..reject = true;
  await sender.open(t);
  await press(t, 'Recommend to a friend');
  expect(find.text('Recommend to a Close Friend'), findsOneWidget);
  await press(t, 'Add a Close Friend');
  expect(find.text('Sophie'), findsNothing);
  await press(t, 'Priya');
  expect(find.text('Severance'), findsOneWidget);
  expect(find.textContaining('only after accepting'), findsOneWidget);
  expect(sender.invitationBodies, isEmpty);
  final field = find.byType(TextField);
  await t.ensureVisible(field);
  await t.pumpAndSettle();
  await t.enterText(field, '  Try episode one  ');
  await t.pumpAndSettle();
  // Let iOS finish bringing the focused multiline field above its keyboard
  // before scrolling to the action underneath it.
  final send = find.text('Send invite & recommendation');
  await t.ensureVisible(send);
  await t.pumpAndSettle();
  expect(send.hitTestable(), findsOneWidget);
  await t.tap(send);
  await t.pumpAndSettle();
  expect(sender.invitationBodies, hasLength(1));
  await pumpUntilDecoded(t, find.text('Check your note and try again.'));
  expect(find.text('Check your note and try again.'), findsOneWidget);
  sender.reject = false;
  await press(t, 'Send invite & recommendation');
  expect(sender.invitationBodies.last, {
    'friendId': 'p',
    'recommendation': {
      'type': 'show',
      'titleId': 95396,
      'note': 'Try episode one'
    }
  });
  expect(sender.sent, isEmpty);
  expect(sender.members, isNot(contains('p')));
  await t.pump(const Duration(seconds: 6));
  await t.pumpAndSettle();
  await press(t, 'Recommend to a friend');
  await press(t, 'Add a Close Friend');
  expect(find.text('Invite sent'), findsOneWidget);
  await press(t, 'Priya');
  expect(find.text('Send invite & recommendation'), findsNothing);
  await t.pumpWidget(const SizedBox());

  final receiver = SuggestionsFixture()
    ..incoming = true
    ..withPick = true;
  await receiver.open(t);
  await press(t, 'Close Friends');
  expect(find.textContaining('sent you a recommendation'), findsOneWidget);
  expect(find.text('Alien'), findsNothing);
  expect(find.textContaining('first horror night'), findsNothing);
  await press(t, 'Accept');
  expect(receiver.members, contains('p'));
  expect(receiver.decisions, isEmpty);
  expect(find.text('Alien'), findsOneWidget);
  expect(find.textContaining('first horror night'), findsOneWidget);
  expect(find.textContaining('Priya will be notified'), findsOneWidget);
  await press(t, 'Accept & add to Watchlist');
  expect(receiver.decisions, {'attached': 'accept'});
  expect(receiver.auth.current.movieWatchlist!.single.movieId, 348);
  expect(find.text('3 Close Friends'), findsOneWidget);
  await t.pumpWidget(const SizedBox());
}
