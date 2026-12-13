import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flixie_app/features/profile/presentation/widgets/change_avatar_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'signup_journey_test.dart' show JourneyAuth, JourneyData, pumpJourney;

const _avatar = ProfileAvatar(
    id: 1,
    key: 'cat',
    displayName: 'Black cat',
    storagePath: 'fixture/cat.png',
    imageUrl: 'https://fixture.invalid/cat.png');

class _Auth extends JourneyAuth {
  @override
  void updateCachedUser(User user) {
    account = user;
    notifyListeners();
  }
}

class _LogData extends JourneyData {
  bool failLog = true;
  @override
  Future<MovieWatchEntry> log(String userId, LogMovieWatchRequest request) {
    if (failLog) throw StateError('Fixture save unavailable');
    return super.log(userId, request);
  }
}

SignupPurposeChoices _choices(WidgetTester tester) =>
    tester.widget<SignupPurposeChoices>(
        find.byType(SignupPurposeChoices, skipOffstage: false));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.setToken('isolated-fixture');
  });
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });

  testWidgets('avatar completion follows saved choice, cancellation and undo',
      (tester) async {
    final auth = _Auth();
    auth.account = auth.account!.copyWith(profileBadges: ['FOUNDER']);
    var attempts = 0, removals = 0;
    var failSave = true;
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/avatars') {
        return http.Response(
            jsonEncode({
              'avatars': [_avatar.toJson()]
            }),
            200);
      }
      if (request.method == 'PATCH' && request.url.path == '/users/me/avatar') {
        attempts++;
        expect(jsonDecode(request.body), {'avatarId': 1});
        return failSave
            ? http.Response('{}', 500)
            : http.Response(jsonEncode({'avatar': _avatar.toJson()}), 200);
      }
      if (request.method == 'DELETE' &&
          request.url.path == '/users/me/avatar') {
        removals++;
        return http.Response('{}', 200);
      }
      throw StateError('Unexpected fixture request ${request.url.path}');
    }));
    final router = await pumpJourney(tester, 'home', JourneyData(), auth);
    await tester.pumpAndSettle();
    expect(_choices(tester).avatarComplete, isFalse);
    await _tap(tester, find.text('Choose an avatar'));
    expect(find.byType(ChangeAvatarSheet), findsOneWidget);
    expect(
        tester
            .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .first
            .profileBadges,
        contains('FOUNDER'));
    await _tap(tester, find.byTooltip('Close'));
    expect(_choices(tester).avatarComplete, isFalse);
    expect(attempts, 0);

    await _tap(tester, find.text('Choose an avatar'));
    await _tap(tester, find.bySemanticsLabel('Black cat'));
    await _tap(tester, find.text('Save changes'));
    expect(find.byType(ChangeAvatarSheet), findsOneWidget);
    expect(_choices(tester).avatarComplete, isFalse);
    expect(auth.dbUser?.avatar, isNull);
    failSave = false;
    await _tap(tester, find.text('Save changes'));
    expect(find.byType(ChangeAvatarSheet), findsNothing);
    expect(attempts, 2);
    expect(auth.dbUser?.avatar?.id, 1);
    expect(_choices(tester).avatarComplete, isTrue);
    expect(auth.finishes, 0);
    await _tap(tester, find.text('Undo'));
    expect(removals, 1);
    expect(_choices(tester).avatarComplete, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
  });

  testWidgets('log tick requires a saved watch and survives another draft',
      (tester) async {
    final auth = JourneyAuth();
    final data = _LogData();
    final router = await pumpJourney(tester, 'home', data, auth);
    await tester.pumpAndSettle();
    for (final save in [false, true]) {
      await _tap(tester, find.text('Log something I’ve watched'));
      await _tap(tester, find.byTooltip('Log Interstellar'));
      await _tap(tester, find.text('Save watch'));
      if (save) {
        await _tap(tester, find.text('Back to setup'));
      } else {
        await _tap(tester, find.byTooltip('Back'));
        await _tap(tester, find.byTooltip('Back'));
      }
      expect(_choices(tester).logComplete, save);
      expect(auth.finishes, 0);
      expect(find.text('Choose an avatar'), findsOneWidget);
      data.failLog = false;
    }
    expect(data.logs, hasLength(1));
    await _tap(tester, find.text('Log something I’ve watched'));
    await _tap(tester, find.byTooltip('Log The Godfather'));
    await _tap(tester, find.byTooltip('Back'));
    await _tap(tester, find.byTooltip('Back'));
    expect(_choices(tester).logComplete, isTrue);
    expect(data.logs, hasLength(1));
    expect(auth.finishes, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
  });

  testWidgets('unsaved and failed title additions leave their tick empty',
      (tester) async {
    final auth = JourneyAuth();
    final data = JourneyData()..failSave = true;
    final router = await pumpJourney(tester, 'home', data, auth);
    await tester.pumpAndSettle();
    for (final label in [
      'Find something for my watchlist',
      'Add my favourites'
    ]) {
      await _tap(tester, find.text(label));
      await _tap(
          tester,
          find.byTooltip(label == 'Add my favourites'
              ? 'Add Interstellar to favourites'
              : 'Save Interstellar'));
      await _tap(tester, find.byTooltip('Back'));
      expect(_choices(tester).watchlistComplete, isFalse);
      expect(_choices(tester).favouritesComplete, isFalse);
    }
    expect(data.saves, isEmpty);
    expect(data.favourites, isEmpty);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    auth.dispose();
  });

  for (final shows in [false, true]) {
    for (final removed in [false, true]) {
      testWidgets(
          'existing progress uses active ${shows ? 'shows' : 'films'}, removed $removed',
          (tester) async {
        final auth = _Auth();
        auth.account = auth.account!.copyWith(
          movieWatchlist: shows
              ? []
              : [
                  WatchlistMovie(
                      id: 'saved',
                      userId: 'fixture',
                      movieId: 348,
                      removed: removed)
                ],
          favoriteMovies: shows
              ? []
              : [
                  FavoriteMovie(
                      id: 'favourite',
                      userId: 'fixture',
                      movieId: 348,
                      removed: removed)
                ],
          watchedMovies: shows
              ? []
              : [
                  WatchedMovie(
                      id: 'watch',
                      userId: 'fixture',
                      movieId: 348,
                      removed: removed)
                ],
          showWatchlist: shows
              ? [
                  {'showId': 1547, 'removed': removed}
                ]
              : [],
          favoriteShows: shows
              ? [
                  {'showId': 1547, 'removed': removed}
                ]
              : [],
          watchedShows: shows
              ? [
                  {'showId': 1547, 'removed': removed}
                ]
              : [],
          avatar: removed ? null : _avatar,
          profileBadges: ['FOUNDER'],
        );
        final router = await pumpJourney(tester, 'home', JourneyData(), auth);
        await tester.pumpAndSettle();
        expect(_choices(tester).watchlistComplete, !removed);
        expect(_choices(tester).favouritesComplete, !removed);
        expect(_choices(tester).logComplete, !removed);
        expect(_choices(tester).avatarComplete, !removed);
        auth.updateCachedUser(auth.account!.copyWith(id: 'other-fixture'));
        await tester.pump();
        expect(find.byType(SignupPurposeChoices), findsNothing);
        expect(find.text('Open your title to continue.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        router.dispose();
        auth.dispose();
      });
    }
  }
}
