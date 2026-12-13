import 'dart:async';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/pick_log_watch_button.dart';
import 'package:flixie_app/features/profile/data/diary_entry_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/friendship.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/models/pick_reader_details.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'flixie_pick_actions_test.dart' show PickAuth, account;

class ReaderAuth extends PickAuth {
  @override
  int activityVersion = 0;
  void setMember(bool member) {
    this.account = member ? readerAccount : null;
    notifyListeners();
  }

  @override
  void markActivityChanged() {
    activityVersion++;
    notifyListeners();
  }
}

final readerAccount = account.copyWith(movieWatchlist: [
  WatchlistMovie(id: 'fixture-save', userId: account.id, movieId: 965150)
]);

class ReaderCatalog extends FlixiePicksCatalog {
  ReaderCatalog(this.post);
  final FlixiePick post;
  int reads = 0;
  Completer<PickReaderDetails>? pending;
  @override
  Future<List<FlixiePick>> load({String? slug, int page = 1}) async => [post];
  @override
  Future<PickReaderDetails> loadReaderDetails(String slug) async {
    reads++;
    return pending?.future ??
        Future.value(PickReaderDetails.fromJson({
          'ratings': {'movie:965150': 8},
          'watches': {
            'movie:965150': {
              'watchedAt': '2026-11-14T12:00:00Z',
              'watchedAtCinema': true,
              'notes': 'The last dance stayed with me.',
              'companions': [
                {
                  'id': 'fixture-sam',
                  'username': 'Sam',
                  'profileBadges': [
                    {'badge': 'FOUNDER'}
                  ]
                }
              ]
            }
          }
        }));
  }

  static Future<ReaderCatalog> create() async {
    final source = jsonDecode(
        await rootBundle.loadString('assets/editorial/flixie_picks.json'));
    final post = source['posts'][0] as Map<String, dynamic>;
    (post['films'] as List)
        .firstWhere((row) => row['id'] == 'aftersun')['founderRating'] = 8;
    return ReaderCatalog(FlixiePick.fromJson(post));
  }
}

Widget readerFixture(ReaderAuth auth, ReaderCatalog catalog,
        {GlobalKey? boundary}) =>
    MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<FlixiePicksCatalog>.value(value: catalog)
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: RepaintBoundary(
                key: boundary,
                child: FlixiePickPage(slug: catalog.post.slug))));

class ReaderDiary extends DiaryEntryService {
  LogMovieWatchRequest? saved;
  @override
  Future<List<Friendship>> friends(String userId) async => [];
  @override
  Future<MovieWatchEntry> log(
      String userId, LogMovieWatchRequest request) async {
    saved = request;
    return MovieWatchEntry(
        id: 'fixture-watch',
        userId: userId,
        movieId: request.movieId,
        removed: false);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
      'reader sees one personal lookup, their real score, watch and companion border; signing out clears even late replies',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final catalog = (await tester.runAsync(ReaderCatalog.create))!;
    final auth = ReaderAuth();
    addTearDown(auth.dispose);
    await tester.pumpWidget(readerFixture(auth, catalog));
    await tester.pumpAndSettle();
    expect(catalog.reads, 0);
    final action = find.byKey(const ValueKey('picks-rate-aftersun'));
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    expect(find.textContaining('Flixie Founder', findRichText: true),
        findsOneWidget);
    expect(find.text('Your latest diary entry'), findsNothing);
    auth.setMember(true);
    await tester.pumpAndSettle();
    expect(catalog.reads, 1);
    expect(find.descendant(of: action, matching: find.text('8/10')),
        findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
    expect(
        tester
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .profileBadges,
        ['FOUNDER']);
    expect(find.text('The last dance stayed with me.'), findsOneWidget);
    expect(find.text('Log a watch'), findsNWidgets(8));
    expect(find.text('Saved'), findsOneWidget);
    catalog.pending = Completer();
    auth.markActivityChanged();
    await tester.pump();
    auth.setMember(false);
    await tester.pump();
    catalog.pending!.complete(PickReaderDetails.fromJson({
      'ratings': {'movie:965150': 10}
    }));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsNothing);
    expect(find.text('The last dance stayed with me.'), findsNothing);
    expect(find.text('10/10'), findsNothing);
    expect(find.text('Log a watch'), findsNothing);
    expect(find.textContaining('Flixie Founder', findRichText: true),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'logging from a Pick uses the native editor, preserves an undated watch, and refreshes reader activity',
      (tester) async {
    final auth = ReaderAuth()..setMember(true);
    addTearDown(auth.dispose);
    final film = (await tester.runAsync(ReaderCatalog.create))!.post.films.last;
    final diary = ReaderDiary();
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body:
                    PickLogWatchButton(film: film, rating: 8, diary: diary)))));
    await tester.tap(find.text('Log a watch'));
    await tester.pumpAndSettle();
    final date = find.byKey(const ValueKey('unknown-date-checkbox'));
    await tester.ensureVisible(date);
    await tester.tap(date);
    await tester.pump();
    final cinema = find.byKey(const ValueKey('cinema-checkbox'));
    await tester.ensureVisible(cinema);
    await tester.tap(cinema);
    await tester.pump();
    final save = find.text('Save watch');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(diary.saved?.movieId, film.mediaId);
    expect(diary.saved!.watchedAt, isNull);
    expect(diary.saved!.watchedAtCinema, isTrue);
    expect(diary.saved!.rating, 8);
    expect(auth.activityVersion, 1);
    expect(find.text('Save watch'), findsNothing);
  });
}
