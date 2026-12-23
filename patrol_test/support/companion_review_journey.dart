import 'package:flixie_app/models/movie_watch_entry.dart';
import 'dart:convert' show jsonDecode;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/movie_detail_action_flow.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/social/presentation/pages/watch_requests_screen.dart';
import 'package:flixie_app/models/movie.dart';
import '../../test/support/api_fixture.dart';
import 'store_screenshot_fixture.dart';
import 'watch_plan_fixture.dart';

const _film = {
  'id': 1417,
  'title': "Pan's Labyrinth",
  'releaseDate': '2006-08-25',
  'runtime': 118
};

class CompanionReviewFixture extends WatchPlanFixture {
  CompanionReviewFixture({this.rejectFirstReview = false})
      : super(status: 'ACCEPTED', scheduled: true) {
    plan.addAll({
      'requesterId': 'store-viewer',
      'recipientId': 'fixture-robin',
      'requester': screenshotPerson,
      'recipient': {
        'id': 'fixture-robin',
        'username': 'Robin',
        'profileBadges': ['EARLY_ADOPTER']
      },
      'movieId': 1417,
      'movie': _film,
      'selectedCandidateId': 'pan',
      'candidates': [
        {
          'id': 'pan',
          'movieId': 1417,
          'title': "Pan's Labyrinth",
          'mediaType': 'movie'
        }
      ]
    });
  }
  final bool rejectFirstReview;
  final logWrites = <Map<String, dynamic>>[];
  final published = <String, Map<String, dynamic>>{};
  int reviewAttempts = 0;
  Map<String, dynamic>? watch;
  Map<String, dynamic> get fullWatch =>
      {...watch!, 'reviews': published.values.toList()};
  @override
  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    if (request.method == 'GET') {
      if (path == '/movies/id/1417') return json(_film);
      if (path == '/movies/1417/trailers') return json([]);
      if (path == '/requests/store-viewer/all') {
        return json(watch == null ? [] : [plan]);
      }
      if (path == '/groups/home/watch-plans') return json({'groups': []});
      if (path == '/users/store-viewer/movie/1417/watches') {
        return json(watch == null ? [] : [fullWatch]);
      }
    }
    if (request.method == 'POST' && path == '/watch-requests/log-watch') {
      final body = Map<String, dynamic>.from(jsonDecode(request.body));
      logWrites.add(body);
      watch = {
        ...body,
        'id': 'fixture-watch',
        'userId': 'store-viewer',
        'movieId': 1417,
        'removed': false
      };
      diary['store-viewer'] = body;
      plan['watchConfirmations'] = [
        {
          'id': 'own-confirmation',
          'userId': 'store-viewer',
          'watched': true,
          'rating': body['rating'],
          'recommended': body['recommended'],
          'watchEntryId': 'fixture-watch',
          'watchEntry': {...watch!, 'reviews': []}
        },
        {
          'id': 'friend-confirmation',
          'userId': 'fixture-robin',
          'watched': true,
          'rating': 7,
          'watchEntryId': 'friend-watch',
          'watchEntry': {'notes': null, 'reviews': []}
        },
      ];
      plan['status'] = 'COMPLETED';
      return json(fullWatch);
    }
    if (request.method == 'POST' &&
        path == '/users/store-viewer/movie/watched/1417') {
      return json(watch);
    }
    if (request.method == 'POST' && path == '/users/add/MOVIE/review') {
      final review =
          Map<String, dynamic>.from(jsonDecode(request.body)['review']);
      reviewAttempts++;
      if (rejectFirstReview && reviewAttempts == 1) {
        return json({'error': 'Couldn’t save this review. Try again.'}, 422);
      }
      final saved = {...review, 'id': 'fixture-review', 'movieId': 1417};
      published[review['watchEntryId'] as String] = saved;
      final confirmation = (plan['watchConfirmations'] as List).first as Map;
      confirmation['reviewText'] = review['body'];
      (confirmation['watchEntry'] as Map)['reviews'] = [
        {'body': review['body'], 'containsSpoilers': review['containsSpoilers']}
      ];
      return json(saved);
    }
    return super.handle(request);
  }
}

class _FilmController extends MovieDetailController {
  _FilmController({required super.auth, required super.service}) {
    movie = Movie.fromJson(_film);
    isLoading = false;
  }
  @override
  int get movieId => 1417;
}

/// Uses the real movie logging action, companion picker, review API/editor and
/// Watch Plan page. Only external I/O is replaced with fictional fixture data.
Future<void> companionReviewJourney(WidgetTester tester,
    {bool rejectFirstReview = false,
    Future<void> Function(Finder, String)? enterText}) async {
  final api = CompanionReviewFixture(rejectFirstReview: rejectFirstReview);
  useApiFixture(api.client);
  final auth = StoreScreenshotAuth(), service = MovieService();
  service.evictMovie(1417);
  final data = _FilmController(auth: auth, service: service);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
                body: Column(children: [
              TextButton(
                  onPressed: () =>
                      MovieDetailActionFlow(context: context, data: data)
                          .showLogWatchSheet(),
                  child: const Text('Log Pan’s Labyrinth')),
              TextButton(
                  onPressed: () => context.push('/plan'),
                  child: const Text('Open saved plan')),
            ]))),
    GoRoute(
        path: '/plan',
        builder: (_, __) =>
            const WatchRequestsScreen(initialRequestId: 'patrol-plan')),
  ]);
  addTearDown(() => expect(api.unexpected, isEmpty));
  addTearDown(() => service.evictMovie(1417));
  addTearDown(data.dispose);
  addTearDown(auth.dispose);
  addTearDown(router.dispose);
  await tester.pumpWidget(storeScreenshotApp(auth, router));
  await tester.pumpAndSettle();
  Future<void> tap(String text) async {
    final f = find.text(text).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> write(Finder finder, String value) async {
    await tester.ensureVisible(finder);
    await (enterText ?? tester.enterText)(finder, value);
    await tester.pumpAndSettle();
  }

  await tap('Log Pan’s Labyrinth');
  await tap('Add someone');
  await tap('Robin');
  await tap('Done · 1 selected');
  await tap('7');
  await tap('Write a review next');
  await tap('Save & write review');
  expect(api.logWrites, hasLength(1));
  expect(api.logWrites.single['companionIds'], ['fixture-robin']);
  expect(api.logWrites.single['rating'], 7);
  expect(api.logWrites.single['notes'], isNull);
  expect(api.published, isEmpty);
  expect(
      tester
          .widget<WriteReviewSheet>(find.byType(WriteReviewSheet))
          .watchEntryId,
      'fixture-watch');
  final title =
      find.widgetWithText(TextFormField, 'Still thinking about that ending');
  final body =
      find.widgetWithText(TextFormField, 'What made this one memorable?');
  await write(title, 'A haunting fairytale');
  await write(body, 'Beautifully dark and imaginative.');
  await tap('Contains spoilers');
  await tap('Post review');
  if (rejectFirstReview) {
    expect(api.published, isEmpty);
    expect(api.logWrites, hasLength(1));
    expect(find.text('Couldn’t save this review. Try again.').hitTestable(),
        findsOneWidget);
    expect(find.text('A haunting fairytale'), findsOneWidget);
    expect(find.text('Beautifully dark and imaginative.'), findsOneWidget);
    await tap('Post review');
  }
  expect(api.published, hasLength(1));
  expect(find.byType(WriteReviewSheet), findsNothing);
  expect(api.published.values.single['rating'], 7);
  expect(api.published.values.single['watchEntryId'], 'fixture-watch');
  expect(data.reviews.single.id, api.published.values.single['id']);
  expect(data.reviews.single.body, 'Beautifully dark and imaginative.');
  expect(find.text('Open saved plan').hitTestable(), findsOneWidget);
  await tap('Open saved plan');
  expect(find.text('Your review'), findsOneWidget);
  expect(find.text('Your diary note'), findsNothing);
  expect(find.text('Beautifully dark and imaginative.'), findsOneWidget);
  // Let the completed-watch feedback finish before using the bottom action.
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
  await tap('Edit review');
  expect(find.byType(RewatchLogSheet), findsNothing);
  await write(body, 'Beautifully dark, imaginative and worth another watch.');
  await tap('Post review');
  expect(api.published, hasLength(1));
  expect(api.logWrites, hasLength(1));
  expect(api.published.values.single['title'], 'A haunting fairytale');
  expect(api.published.values.single['body'],
      'Beautifully dark, imaginative and worth another watch.');
  expect(api.published.values.single['containsSpoilers'], isTrue);
  expect(api.reviewAttempts, rejectFirstReview ? 3 : 2);
  expect(api.watch!['notes'], isNull);
  expect(
      ((api.plan['watchConfirmations'] as List).last['watchEntry']
          as Map)['reviews'],
      isEmpty);
  expect(find.text('Beautifully dark, imaginative and worth another watch.'),
      findsOneWidget);
  expect(find.text('Your diary note'), findsNothing);
  expect(tester.takeException(), isNull);
}

class RewatchReflectionFixture extends CompanionReviewFixture {
  final reflectionWrites = <Map<String, dynamic>>[];
  final earlier = <String, dynamic>{
    'id': 'earlier-watch',
    'userId': 'store-viewer',
    'movieId': 1417,
    'watchedAt': '2023-11-12T18:00:00Z',
    'rating': 6,
    'notes': 'A beautiful film, but it did not quite land.',
    'removed': false
  };
  @override
  Future<http.Response> handle(http.Request request) async {
    if (request.method == 'GET' &&
        request.url.path == '/users/store-viewer/movie/1417/watches') {
      return json([if (watch != null) fullWatch, earlier]);
    }
    if (request.method == 'GET' &&
        request.url.path == '/users/store-viewer/movie/1417/reflections') {
      return json({'items': reflectionWrites});
    }
    if (request.method == 'PUT' &&
        request.url.path ==
            '/users/store-viewer/movie/watches/fixture-watch/reflection') {
      final body = Map<String, dynamic>.from(jsonDecode(request.body));
      final saved = {'watchEntryId': 'fixture-watch', ...body};
      reflectionWrites.add(saved);
      return json(saved);
    }
    return super.handle(request);
  }
}

/// Real logging form, companions, cinema, saved watch and private reflection API.
Future<void> rewatchReflectionJourney(WidgetTester tester,
    {Future<void> Function(Finder, String)? enterText}) async {
  final api = RewatchReflectionFixture();
  useApiFixture(api.client);
  final auth = StoreScreenshotAuth(), service = MovieService();
  service.evictMovie(1417);
  final data = _FilmController(auth: auth, service: service);
  data.movieWatchHistory = [MovieWatchEntry.fromJson(api.earlier)];
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
            body: TextButton(
                onPressed: () =>
                    MovieDetailActionFlow(context: context, data: data)
                        .showLogWatchSheet(),
                child: const Text('Log rewatch fixture'))))
  ]);
  addTearDown(data.dispose);
  addTearDown(auth.dispose);
  addTearDown(router.dispose);
  addTearDown(() => service.evictMovie(1417));
  await tester.pumpWidget(storeScreenshotApp(auth, router));
  await tester.pumpAndSettle();
  Future<void> tap(String value) async {
    final f = find.text(value).first;
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  await tap('Log rewatch fixture');
  await tap('Add someone');
  await tap('Robin');
  await tap('Done · 1 selected');
  await tap('At cinema');
  await tap('8');
  final note = find.widgetWithText(TextField, 'Diary note (optional)');
  await tester.ensureVisible(note);
  await (enterText ?? tester.enterText)(note, 'Cinema night with Robin.');
  await tester.pumpAndSettle();
  await tap('Save watch');
  expect(api.logWrites, hasLength(1));
  expect(api.logWrites.single['watchedAtCinema'], true);
  expect(api.logWrites.single['companionIds'], ['fixture-robin']);
  expect(api.logWrites.single['notes'], 'Cinema night with Robin.');
  expect(find.text('A different watch this time?'), findsOneWidget);
  expect(find.text('6 / 10'), findsOneWidget);
  expect(find.text('8 / 10'), findsOneWidget);
  final reflection = find.byType(TextField);
  await tester.ensureVisible(reflection);
  await (enterText ?? tester.enterText)(
      reflection, 'The story stayed with me this time.');
  await tester.pumpAndSettle();
  await tap('Save reflection');
  expect(api.reflectionWrites, hasLength(1));
  expect(api.reflectionWrites.single['previousWatchEntryId'], 'earlier-watch');
  expect(api.earlier['rating'], 6);
  expect(api.earlier['notes'], 'A beautiful film, but it did not quite land.');
  expect(api.published, isEmpty);
  await tap('See watch history');
  expect(find.text('Your history with this film'), findsOneWidget);
  expect(find.text('The story stayed with me this time.'), findsOneWidget);
  expect(find.text('Cinema'), findsOneWidget);
  expect(api.logWrites, hasLength(1));
}
