import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol/patrol.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/discovery/presentation/pages/first_open_intro_screen.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/movie_detail_action_flow.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/user.dart';
import '../test/app/router/watch_invite_startup_test.dart' show InviteAuth;
import '../test/core/analytics/acquisition_attribution_test.dart'
    show Backend, Consent;
import '../test/features/guest/guest_router_test.dart' show GuestReferrals;
import '../test/features/movies/movie_detail_action_flow_test.dart'
    show ActionAuth, ActionData;
import '../test/movie_detail_loading_test.dart' show DelayedMovies;

void main() {
  patrolTest('welcome attribution and real opinion saves remain consent-safe',
      ($) async {
    // All identities, preferences, requests and analytics remain fixture-local.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    final guest = InviteAuth()..current = AuthStatus.unauthenticated;
    final router = GoRouter(initialLocation: '/welcome', routes: [
      GoRoute(
          path: '/welcome', builder: (_, __) => const FirstOpenIntroScreen()),
      GoRoute(
          path: '/auth/signup',
          builder: (_, state) => SignupScreen(
              referralStore: GuestReferrals(),
              entryPoint: state.uri.queryParameters['entry'])),
    ]);
    await $.pumpWidgetAndSettle(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: guest),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router)));
    final tester = $.tester;
    await tester.tap(find.byTooltip('Slide 3: Your picks get smarter'));
    await tester.pumpAndSettle();
    for (final key in ['rating', 'recommendation', 'favourite']) {
      final action = find.byKey(ValueKey('first-open-example-$key'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
    }
    expect(backend.events, isEmpty,
        reason: 'Demo actions are not real activity, even with consent.');
    await $('Create account').tap();
    final viewed = backend.events.singleWhere((e) => e.name == 'signup_viewed');
    expect(viewed.properties!['signup_entry_point'], 'first_open');
    expect(viewed.properties!['welcome_version'], 'smarter_picks_v2');
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    guest.dispose();
    backend.events.clear();

    final auth = ActionAuth();
    final service = DelayedMovies();
    service.core[1] = Completer<Movie>()
      ..complete(const Movie(id: 1, title: 'The Odyssey'));
    service.reviews.complete([]);
    service.providers.complete([]);
    final data = MovieDetailController(
        auth: auth, service: service, actions: ActionData());
    await data.load('1');
    auth.account = const User(
        id: 'fictional-viewer',
        username: 'Fixture',
        email: '',
        iconColorId: 0,
        completedSetup: false,
        darkMode: true,
        favoriteMovies: [],
        movieWatchlist: []);
    var fail = true;
    final writes = <Map<String, dynamic>>[];
    // ignore: invalid_use_of_visible_for_testing_member
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.url.path == '/movies/1/add/rating') {
        writes.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(
            fail ? '{}' : '{"rating":8,"recommended":false}', fail ? 500 : 200,
            headers: {'content-type': 'application/json'});
      }
      return http.Response('{}', 200,
          headers: {'content-type': 'application/json'});
    }));
    await $.pumpWidgetAndSettle(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () =>
                            MovieDetailActionFlow(context: context, data: data)
                                .showRatingSheet(),
                        child: const Text('Rate title')))))));
    await $('Rate title').tap();
    await $('8').tap();
    await $('No').tap();
    await tester.ensureVisible(find.text('Save rating'));
    await $('Save rating').tap();
    expect(
        find.text('Your rating couldn’t be saved. Try again.'), findsOneWidget);
    expect(backend.events, isEmpty);
    fail = false;
    await $('Save rating').tap();
    expect(writes, hasLength(2));
    expect(writes.last['recommended'], false);
    expect(backend.events.map((e) => e.name),
        ['rating_added', 'recommendation_given']);
    expect(backend.events.last.properties!['recommendation_choice'], 'avoid');
    expect(backend.events.last.properties, isNot(contains('content_id')));
    await analytics.decline();
    await analytics.recommendationGiven(
        contentType: 'movie', contentId: 1, choice: 'recommend');
    expect(backend.events, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    // ignore: invalid_use_of_visible_for_testing_member
    ApiClient.useClientForTesting(null);
    data.dispose();
    auth.dispose();
    analytics.dispose();
    GuestAccess.clear();
    expect(tester.takeException(), isNull);
  });
}
