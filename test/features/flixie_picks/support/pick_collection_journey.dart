import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/referral_attribution_store.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/guest/data/guest_diary_store.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/flixie_picks/data/pick_collection_store.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/pick_collection_page.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/models/user.dart';

class CollectionAuth extends ChangeNotifier implements AuthProvider {
  User? account;
  @override
  bool get isLoading => false;
  @override
  bool get needsSocialProfile => false;
  @override
  bool get isAuthenticated => account != null;
  @override
  int get activityVersion => 0;
  @override
  User? get dbUser => account;
  @override
  Future<bool> ensureLibraryLoaded() async => true;
  @override
  Future<bool> refreshLibrary() async => true;
  @override
  void markActivityChanged() {}
  void promote() {
    account = const User(
        id: 'fictional-article-reader',
        username: 'film_friend',
        email: '',
        iconColorId: 0,
        darkMode: true,
        completedSetup: true,
        movieWatchlist: [],
        showWatchlist: []);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class CollectionAnalytics extends ChangeNotifier
    implements AnalyticsController {
  @override
  bool get isEnabled => false;
  @override
  Map<String, Object> signupAttribution({String? entryPoint, String? action}) =>
      {};
  @override
  dynamic noSuchMethod(Invocation i) => Future<void>.value();
}

class CollectionCatalog extends FlixiePicksCatalog {
  CollectionCatalog(this.post);
  final FlixiePick post;
  @override
  Future<List<FlixiePick>> load({String? slug, int page = 1}) async => [post];
}

class CollectionReferrals implements ReferralAttributionStore {
  @override
  Future<void> clear() async {}
  @override
  Future<String?> read() async => null;
  @override
  Future<void> save(String value) async {}
}

/// Production choices/account sheet and APIs; identity and transport are
/// explicitly fictional. No Firebase, production accounts or database seeds.
Future<void> pickCollectionJourney(WidgetTester tester,
    {double scale = 1,
    bool light = false,
    Future<void> Function(String)? capture}) async {
  SharedPreferences.setMockInitialValues({});
  GuestDiaryStore.instance = GuestDiaryStore();
  GuestAccess.clear();
  final analytics = CollectionAnalytics();
  final auth = CollectionAuth(),
      requests = <Map<String, dynamic>>[],
      receipts = <String>{};
  var loseReply = false;
  final bundle = jsonDecode((await tester.runAsync(() => rootBundle.loadString(
      'assets/editorial/flixie_picks.json',
      cache: false)))!) as Map;
  final original = FlixiePick.fromJson(
      Map<String, dynamic>.from((bundle['posts'] as List).first));
  final post = FlixiePick(
      slug: 'fictional-film-night',
      title: 'A fictional film night',
      deck: 'Four films to revisit, at your own pace.',
      byline: 'Fixture',
      readMinutes: 2,
      spoilerFree: true,
      coverFilmIds: original.films.take(4).map((f) => f.id).toList(),
      intro: const [
        'Local preview: choose films for later or record what you’ve already watched.'
      ],
      films: original.films.take(4).toList(),
      closingTitle: '',
      closing: '');
  ApiClient.useClientForTesting(MockClient((request) async {
    if (request.method == 'GET' &&
        request.url.path.contains('/users/me/picks/')) {
      return http.Response('{"ratings":{},"watches":{}}', 200);
    }
    if (request.method == 'POST') {
      final body = request.body.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(request.body));
      requests.add({'path': request.url.path, ...body});
      if (request.url.path == '/watch-requests/log-watch') {
        receipts.add(body['draftId']);
        if (loseReply) {
          loseReply = false;
          return http.Response('{"error":"fixture reply lost"}', 503);
        }
        return http.Response(
            jsonEncode({
              'id': body['draftId'],
              'userId': auth.dbUser!.id,
              'movieId': body['movieId'],
              'rating': body['rating']
            }),
            200);
      }
      if (request.url.path.contains('/movie/watchlist/')) {
        return http.Response(
            jsonEncode({
              'id': 'fixture-save',
              'userId': auth.dbUser!.id,
              'movieId': int.parse(request.url.path.split('/').last)
            }),
            200);
      }
    }
    throw StateError(
        'Unexpected fixture request: ${request.method} ${request.url.path}');
  }));
  late GoRouter router;
  router = GoRouter(initialLocation: post.path, routes: [
    GoRoute(
        path: post.path, builder: (_, __) => FlixiePickPage(slug: post.slug)),
    GoRoute(
        path: '${post.path}/choose',
        builder: (_, __) => PickCollectionPage(slug: post.slug)),
    GoRoute(
        path: '/auth/signup',
        builder: (_, __) => SignupScreen(
            referralStore: CollectionReferrals(), entryPoint: 'picks_article')),
    GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
            backgroundColor: context.colors.background,
            body: Center(
                child: TextButton(
                    onPressed: () => context.go('${post.path}/choose'),
                    child: const Text('Return to article choices'))))),
    GoRoute(
        path: '/auth/login',
        builder: (_, __) =>
            const Scaffold(body: Text('Fictional sign-in fixture'))),
  ]);
  try {
    await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<FlixiePicksCatalog>.value(value: CollectionCatalog(post)),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics)
        ],
        child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!))));
    Future<void> settle() =>
        tester.pumpAndSettle(const Duration(milliseconds: 100));
    Future<void> tap(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(finder, 300,
            scrollable: find.byType(Scrollable).last);
      }
      await tester.ensureVisible(finder.first);
      await settle();
      await tester.tap(finder.first);
      await settle();
    }

    await settle();
    expect(find.text(post.title), findsOneWidget);
    await capture?.call('00-article-entry');
    await tap(find.byKey(const ValueKey('picks-choose-titles')));
    await capture?.call('01-chooser-ready');
    await tap(find.text('Select all'));
    expect(requests, isEmpty);
    final first = find.text('I’ve watched').first;
    await tap(first);
    await tap(find.text('No rating').first);
    await tap(find.text('8 / 10'));
    await capture?.call('02-guest-choices');
    await tap(find.byKey(const ValueKey('picks-collection-continue')));
    expect(find.text('Keep your choices'), findsOneWidget);
    await capture?.call('03-account-sheet');
    await tap(find.text('Create account'));
    expect(requests, isEmpty);
    expect(find.textContaining('4 titles selected.'), findsOneWidget);
    await capture?.call('04-signup-context');
    await tap(find.text('Keep exploring'));
    await tap(find.text('Return to article choices'));
    expect(
        ((await PickCollectionStore.instance.read())!['rows']
            as Map)[post.films.first.mediaKey]['rating'],
        8);
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await settle();
    await tap(find.byKey(const ValueKey('picks-collection-continue')));
    await tap(find.text('Create account'));
    auth.promote();
    final target =
        await PickCollectionStore.instance.claimPending(auth.dbUser!.id);
    router.go(target!);
    await settle();
    expect(requests, isEmpty,
        reason: 'authentication alone never writes activity');
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await settle();
    await tester.scrollUntilVisible(
        find.textContaining('Saving to @film_friend'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Saving to @film_friend'), findsOneWidget);
    await capture?.call('05-review-choices');
    loseReply = true;
    await tap(find.byKey(const ValueKey('picks-collection-continue')));
    expect(find.textContaining('Couldn’t save all'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('picks-collection-continue')), 200,
        scrollable: find.byType(Scrollable).last);
    await tester
        .ensureVisible(find.byKey(const ValueKey('picks-collection-continue')));
    await settle();
    await capture?.call('06-save-error');
    await tap(find.byKey(const ValueKey('picks-collection-continue')));
    expect(find.text('4 titles are now in your Watchlist or diary.'),
        findsOneWidget);
    final watches = requests
        .where((r) => r['path'] == '/watch-requests/log-watch')
        .toList();
    expect(watches, hasLength(2));
    expect(watches[0], watches[1]);
    expect(receipts, hasLength(1));
    expect(watches[0]['rating'], 8);
    expect(watches[0]['watchedAt'], isNull);
    expect(requests.where((r) => '${r['path']}'.contains('/movie/watchlist/')),
        hasLength(3));
    await tester.scrollUntilVisible(find.text('Back to the article'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Back to the article'));
    await settle();
    await capture?.call('07-saved');
    expect(tester.takeException(), isNull);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    auth.dispose();
    analytics.dispose();
    ApiClient.useClientForTesting(null);
    GuestAccess.clear();
  }
}
