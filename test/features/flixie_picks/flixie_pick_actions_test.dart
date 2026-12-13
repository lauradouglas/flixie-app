import 'dart:async';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_pick_film_actions.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/title_rating_editor.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../movies/movie_detail_action_flow_test.dart'
    show ActionAuth, ActionData;

class PickAuth extends ActionAuth {
  @override
  Future<bool> ensureLibraryLoaded() async => true;
}

class PickData extends ActionData {
  int removals = 0;
  @override
  Future<WatchlistMovie> removeFromWatchlist(String userId, int movieId) async {
    removals++;
    return WatchlistMovie(id: 'removed', userId: userId, movieId: movieId);
  }

  @override
  Future<List<MovieWatchEntry>> getMovieWatchHistory(
          String userId, int movieId) async =>
      [];
}

class PickMovies extends MovieService {
  final ratings = <(int, String, int, bool?)>[];
  @override
  Future<({int? rating, bool? recommended})> getUserMovieRating(
          int movieId, String userId) async =>
      (rating: 7, recommended: true);
  @override
  Future<Map<String, dynamic>> addMovieRating(
      int movieId, String userId, int rating, bool? recommended) async {
    ratings.add((movieId, userId, rating, recommended));
    return {};
  }
}

final film = FlixiePickFilm(
    id: 'arrival',
    mediaId: 329865,
    title: 'Arrival',
    year: 2016,
    poster: 'arrival.jpg',
    paragraphs: const [],
    cue: '',
    source: Uri.parse('https://www.paramount.com/'));
const account = User(
    id: 'fictional-picks-reader',
    username: 'Reader',
    email: '',
    iconColorId: 0,
    completedSetup: false,
    darkMode: true,
    movieWatchlist: []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'GET',
          reason:
              'Only optional header artwork is requested while opening the review');
      return http.Response('{"id":329865,"title":"Arrival"}', 200);
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
  });
  Future<(PickAuth, PickData, PickMovies)> setup(WidgetTester tester,
      {FlixiePickFilm? selection}) async {
    final auth = PickAuth()..account = account;
    final data = PickData(), movies = PickMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<MovieService>.value(value: movies),
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body: FlixiePickFilmActions(
                    film: selection ?? film, watchlist: data)))));
    return (auth, data, movies);
  }

  for (final (width, scale) in [
    (320.0, 1.0),
    (390.0, 1.0),
    (320.0, 2.0),
    (1024.0, 1.4)
  ]) {
    testWidgets('article actions keep complete labels at $width/$scale',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final auth = PickAuth()..account = account;
      addTearDown(auth.dispose);
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                  body: MediaQuery(
                      data: MediaQueryData(
                          size: Size(width, 700),
                          textScaler: TextScaler.linear(scale)),
                      child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: FlixiePickFilmActions(film: film)))))));
      await tester.pumpAndSettle();
      final rects = ['save', 'rate', 'review']
          .map((action) =>
              tester.getRect(find.byKey(ValueKey('picks-$action-arrival'))))
          .toList();
      for (final rect in rects) {
        expect(rect.width, closeTo(rects.first.width, .01));
        expect(rect.height, closeTo(rects.first.height, .01));
        expect(rect.height, greaterThanOrEqualTo(44));
      }
      if (width == 320 && scale == 2) {
        expect(rects[1].top, greaterThanOrEqualTo(rects[0].bottom + 8));
        expect(rects[2].top, greaterThanOrEqualTo(rects[1].bottom + 8));
      } else {
        for (final rect in rects) {
          expect(rect.top, closeTo(rects.first.top, .01));
        }
      }
      for (final label in ['Watchlist', 'Rate', 'Review']) {
        final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
            of: find.text(label), matching: find.byType(RichText)));
        final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length));
        expect(boxes, hasLength(1),
            reason: '$label must remain an intact word');
        expect(
            boxes.single.right, lessThanOrEqualTo(paragraph.size.width + .01));
      }
      expect(rects.last.right, lessThanOrEqualTo(width - 20));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'saving and removing a film updates the actual account library in place',
      (tester) async {
    final (auth, data, _) = await setup(tester);
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(data.watchlistSaves, 1);
    expect(auth.dbUser!.isMovieInWatchlist(329865), isTrue);
    expect(find.text('Saved'), findsOneWidget);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(data.removals, 1);
    expect(auth.dbUser!.isMovieInWatchlist(329865), isFalse);
  });
  testWidgets(
      'a failed save is retryable and does not claim the film was saved',
      (tester) async {
    final (auth, data, _) = await setup(tester);
    data.fail = true;
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(auth.dbUser!.isMovieInWatchlist(329865), isFalse);
    expect(find.textContaining('Couldn’t update Watchlist'), findsOneWidget);
    data.fail = false;
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(auth.dbUser!.isMovieInWatchlist(329865), isTrue);
  });
  testWidgets('a pending save cannot publish into a replacement account',
      (tester) async {
    final (auth, data, _) = await setup(tester);
    data.gate = Completer<WatchlistMovie>();
    await tester.tap(find.text('Watchlist'));
    await tester.pump();
    await tester.tap(find.text('Watchlist'));
    await tester.pump();
    expect(data.watchlistSaves, 1);
    auth.account = account.copyWith(id: 'fictional-other-reader');
    auth.notifyListeners();
    data.gate!.complete(
        WatchlistMovie(id: 'old-result', userId: account.id, movieId: 329865));
    await tester.pumpAndSettle();
    expect(auth.dbUser!.isMovieInWatchlist(329865), isFalse);
    expect(find.text('Saved'), findsNothing);
  });
  testWidgets(
      'Rate uses the existing editor and persists against the selected film',
      (tester) async {
    final (_, _, movies) = await setup(tester);
    await tester.tap(find.text('Rate'));
    await tester.pumpAndSettle();
    expect(find.byType(TitleRatingEditor), findsOneWidget);
    final editor =
        tester.widget<TitleRatingEditor>(find.byType(TitleRatingEditor));
    expect(editor.initialRating, 7);
    await tester.tap(find.bySemanticsLabel('9 out of 10'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save rating'));
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(movies.ratings, [(329865, account.id, 9, true)]);
    expect(find.byType(TitleRatingEditor), findsNothing);
    expect(find.text('Watchlist'), findsOneWidget);
  });
  testWidgets(
      'Review opens in the article and disappears when the account changes',
      (tester) async {
    final (auth, _, _) = await setup(tester);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    final editor =
        tester.widget<WriteReviewSheet>(find.byType(WriteReviewSheet));
    expect(editor.movieId, 329865);
    expect(editor.userId, account.id);
    expect(editor.initialRating, 7);
    auth.account = account.copyWith(id: 'fictional-other-reader');
    auth.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.byType(WriteReviewSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
  final show = FlixiePickFilm(
      id: 'show-329865',
      mediaKind: 'show',
      mediaId: 329865,
      title: 'Fictional TV show',
      year: 2020,
      paragraphs: const [],
      cue: '',
      source: Uri());
  testWidgets(
      'TV Watchlist actions use the show endpoint and keep movie membership separate',
      (tester) async {
    final requests = <http.Request>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      return http.Response('{}', 200);
    }));
    final (auth, _, _) = await setup(tester, selection: show);
    await tester.tap(find.text('Watchlist'));
    await tester.pumpAndSettle();
    expect(
        requests.single.url.path, '/users/${account.id}/show/watchlist/329865');
    expect(find.text('Saved'), findsOneWidget);
    expect(auth.dbUser!.isMovieInWatchlist(329865), isFalse);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'DELETE');
    expect(find.text('Saved'), findsNothing);
  });
  testWidgets('TV rating and review retain show identity in the shared editors',
      (tester) async {
    final requests = <http.Request>[];
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      return http.Response(
          request.url.path.endsWith('/user/rating')
              ? '{"rating":7,"recommendation":"recommend"}'
              : '{}',
          200);
    }));
    await setup(tester, selection: show);
    await tester.tap(find.text('Rate'));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<TitleRatingEditor>(find.byType(TitleRatingEditor))
            .initialRating,
        7);
    await tester.tap(find.bySemanticsLabel('9 out of 10'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save rating'));
    await tester.tap(find.text('Save rating'));
    await tester.pumpAndSettle();
    expect(requests.last.url.path, '/shows/329865/add/rating');
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    final editor =
        tester.widget<WriteReviewSheet>(find.byType(WriteReviewSheet));
    expect(editor.showId, 329865);
    expect(editor.movieId, isNull);
    expect(editor.watchEntries, isEmpty);
  });
}
