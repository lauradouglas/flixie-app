import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'package:flixie_app/core/analytics/analytics_backend.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/analytics_consent_prompt.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';

class _FakeBackend implements AnalyticsBackend {
  final List<bool> collectionStates = [];
  final List<({String name, Map<String, Object>? parameters})> events = [];
  bool throwOnOperation = false;
  final List<String> screens = [];

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    if (throwOnOperation) throw StateError('analytics unavailable');
    collectionStates.add(enabled);
  }

  @override
  Future<void> logEvent(
    String name,
    Map<String, Object>? parameters,
  ) async {
    if (throwOnOperation) throw StateError('analytics unavailable');
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> logScreenView(String screenName) async {
    if (throwOnOperation) throw StateError('analytics unavailable');
    screens.add(screenName);
  }
}

class _FakeConsentStore implements AnalyticsConsentStore {
  _FakeConsentStore([this.value = AnalyticsConsent.unknown]);

  AnalyticsConsent value;
  bool throwOnWrite = false;

  @override
  Future<AnalyticsConsent> read() async => value;

  @override
  Future<void> write(AnalyticsConsent consent) async {
    if (throwOnWrite) throw StateError('storage unavailable');
    value = consent;
  }
}

AnalyticsController _controller(
  _FakeBackend backend,
  _FakeConsentStore store,
) =>
    AnalyticsController(backend: backend, consentStore: store);

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    test('signup events use the actual native ${platform.name} platform',
        () async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final backend = _FakeBackend();
      final controller =
          _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
      addTearDown(controller.dispose);
      await controller.initialize();

      // A sign-in provider or caller-supplied label must not change the surface.
      final attribution = {'signup_platform': 'web'};
      await controller.signupViewed(attribution);
      await controller.signupStarted(attribution);
      await controller.signupCompleted(attribution);

      expect(backend.events.map((event) => event.name),
          ['signup_viewed', 'signup_started', 'signup_completed']);
      for (final event in backend.events) {
        expect(event.parameters, {
          'signup_platform': platform == TargetPlatform.iOS ? 'ios' : 'android'
        });
      }
    });
  }

  test('signup platform is automatic, consent-gated and cannot be overridden',
      () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());
    addTearDown(controller.dispose);
    await controller.initialize();

    await controller.signupViewed({});
    await controller.signupStarted();
    await controller.signupCompleted();
    await controller.decline();
    await controller.signupCompleted();
    expect(backend.events, isEmpty);

    await controller.allow();
    expect(backend.events, isEmpty); // No replay of earlier sign-ups.
    await controller.signupViewed({
      'signup_platform': 'private@example.invalid',
      'email': 'private@example.invalid',
      'signup_entry_point': 'home',
    });
    await controller.signupStarted();
    await controller.signupCompleted();
    await controller.signupCompleted();
    expect(backend.events.map((event) => event.name),
        ['signup_viewed', 'signup_started', 'signup_completed']);
    expect(backend.events.first.parameters,
        {'signup_platform': 'android', 'signup_entry_point': 'home'});
    for (final event in backend.events.skip(1)) {
      expect(event.parameters, {'signup_platform': 'android'});
    }

    await controller.decline();
    await controller.signupViewed({});
    expect(backend.events, hasLength(3));
  });

  test(
      'picker outcomes honour consent and contain only controlled, anonymous dimensions',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.declined));
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.pickerOpened();
    await controller.pickerResultsReturned(
        company: 'solo', venue: 'streaming', resultCount: 3);
    await controller.pickerChoiceMade(
        company: 'solo', venue: 'streaming', action: 'view_film');
    expect(backend.events, isEmpty);
    await controller.allow();
    await controller.pickerResultsReturned(
        company: 'group', venue: 'cinema', resultCount: 3);
    await controller.pickerChoiceMade(
        company: 'group', venue: 'cinema', action: 'plan_created');
    await controller.watchLogged(
        contentType: 'movie', contentId: 348, source: 'pick');
    expect(backend.events.map((e) => e.name),
        ['picker_results_returned', 'picker_choice_made', 'watch_logged']);
    expect(backend.events[0].parameters,
        {'company': 'group', 'venue': 'cinema', 'result_count': 3});
    expect(backend.events[1].parameters, {
      'company': 'group',
      'venue': 'cinema',
      'choice_action': 'plan_created'
    });
    expect(backend.events.last.parameters!['source'], 'pick');
    expect(backend.events.last.parameters!.containsKey('content_id'), isFalse);
  });
  test('recommendation choices are consent-gated, controlled and not replayed',
      () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());
    await controller.initialize();
    await controller.ratingAdded(
        contentType: 'movie',
        contentId: 348,
        source: 'movie_detail',
        recommendationChoice: 'recommend');
    expect(backend.events, isEmpty);
    await controller.allow();
    expect(backend.events, isEmpty);
    for (final choice in ['recommend', 'not-recommend', 'neutral']) {
      await controller.ratingAdded(
          contentType: 'movie',
          contentId: 348,
          source: 'movie_detail',
          recommendationChoice: choice);
    }
    final preferences =
        backend.events.where((e) => e.name == 'recommendation_given').toList();
    expect(preferences.map((e) => e.parameters!['recommendation_choice']),
        ['recommend', 'avoid', 'neutral']);
    for (final event in preferences) {
      expect(event.parameters, {
        'content_type': 'movie',
        'source': 'movie_detail',
        'recommendation_choice': event.parameters!['recommendation_choice']!
      });
    }
    await controller.recommendationGiven(
        contentType: 'movie', contentId: 348, choice: 'private film opinion');
    expect(backend.events.where((e) => e.name == 'recommendation_given'),
        hasLength(3));
    await controller.decline();
    await controller.watchLogged(
        contentType: 'movie', contentId: 348, recommended: false);
    expect(backend.events.where((e) => e.name == 'recommendation_given'),
        hasLength(3));
    controller.dispose();
  });

  test('watch and review decisions reuse the completed preference event',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();
    await controller.watchLogged(
        contentType: 'movie',
        contentId: 348,
        source: 'watchlist',
        recommended: false);
    await controller.reviewCreated(
        contentType: 'show',
        contentId: 1,
        source: 'show_detail',
        recommended: true);
    await controller.ratingAdded(
        contentType: 'movie', contentId: 348, source: 'movie_detail');
    expect(backend.events.map((e) => e.name), [
      'watch_logged',
      'recommendation_given',
      'review_created',
      'recommendation_given',
      'rating_added'
    ]);
    expect(backend.events[1].parameters!['recommendation_choice'], 'avoid');
    expect(backend.events[3].parameters!['recommendation_choice'], 'recommend');
    controller.dispose();
  });

  test(
      'recommendation context survives consent and retains safe revision flags',
      () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());
    await controller.initialize();
    const withFriend = RecommendationAttribution(
        contentId: 348,
        contentType: 'movie',
        source: 'just_for_you',
        position: 0,
        algorithm: 'weighted_taste_profile',
        version: 'v1',
        friendContextShown: true);
    await controller.recommendationImpression(attribution: withFriend);
    await controller.allow();
    await controller.recommendationImpression(attribution: withFriend);
    await controller.recommendationImpression(attribution: withFriend);
    await controller.recommendationOpened(attribution: withFriend);
    await controller.recommendationSaved(attribution: withFriend);
    await controller.recommendationWatched(attribution: withFriend);
    await controller.ratingAdded(
        contentType: 'movie',
        contentId: 348,
        recommendation: withFriend,
        recommendationChoice: 'recommend');
    await controller.movieFavourited(
        source: 'movie_detail', recommendation: withFriend);
    await controller.movieUnfavourited(
        source: 'movie_detail', recommendation: withFriend);
    expect(backend.events.map((e) => e.name), [
      'recommendation_impression',
      'recommendation_opened',
      'recommendation_saved',
      'recommendation_watched',
      'rating_added',
      'recommendation_given',
      'content_favourited',
      'content_unfavourited'
    ]);
    for (final event in backend.events) {
      expect(event.parameters!['recommendation_experience_version'],
          'friend_context_v1');
      expect(event.parameters!['friend_context_shown'], 1);
      expect(event.parameters, isNot(contains('content_id')));
      expect(event.parameters, isNot(contains('friend_id')));
    }
    await controller.logEvent('recommendation_opened', {
      'friend_context_shown': 'private friend',
      'recommendation_experience_version': 'private label'
    });
    expect(backend.events.last.parameters,
        {'recommendation_experience_version': 'unknown'});
    controller.dispose();
  });

  test('usage tracking respects consent and rejects arbitrary action text',
      () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());
    await controller.initialize();
    await controller.searchCompleted(mode: 'movies', resultCount: 0);
    expect(backend.events, isEmpty);
    await controller.allow();
    await controller.searchCompleted(mode: 'movies', resultCount: 0);
    await controller.searchResultOpened(
        mode: 'shows', resultType: 'show', position: 3);
    await controller.detailActionTapped(
        contentType: 'movie', action: 'watchlist');
    await controller.detailTabSelected(contentType: 'show', tab: 'episodes');
    await controller.detailActionTapped(
        contentType: 'movie', action: 'private search text');
    expect(backend.events.map((e) => e.name), [
      'search_completed',
      'search_result_opened',
      'detail_action_tapped',
      'detail_tab_selected'
    ]);
    expect(backend.events.first.parameters,
        {'search_mode': 'movies', 'result_count': 0, 'has_results': 0});
    await controller.decline();
    await controller.detailActionTapped(contentType: 'movie', action: 'share');
    expect(backend.events, hasLength(4));
  });

  test('collection stays disabled for unknown consent', () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());

    await controller.initialize();

    expect(controller.consent, AnalyticsConsent.unknown);
    expect(backend.collectionStates, [false]);
  });

  test('accepting enables collection and persists the choice', () async {
    final backend = _FakeBackend();
    final store = _FakeConsentStore();
    final controller = _controller(backend, store);
    await controller.initialize();

    await controller.allow();

    expect(controller.isEnabled, isTrue);
    expect(store.value, AnalyticsConsent.accepted);
    expect(backend.collectionStates, [false, true]);
  });

  test('declining persists and keeps collection disabled', () async {
    final backend = _FakeBackend();
    final store = _FakeConsentStore();
    final controller = _controller(backend, store);
    await controller.initialize();

    await controller.decline();

    expect(store.value, AnalyticsConsent.declined);
    expect(backend.collectionStates.last, isFalse);
  });

  test('withdrawing accepted consent disables collection', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.decline();

    expect(controller.isEnabled, isFalse);
    expect(backend.collectionStates.last, isFalse);
  });

  test('saved choice is restored after restart', () async {
    final store = _FakeConsentStore(AnalyticsConsent.accepted);
    final backend = _FakeBackend();

    await _controller(backend, store).initialize();

    expect(backend.collectionStates, [false, true]);
  });

  test('events are ignored unless consent is accepted', () async {
    final backend = _FakeBackend();
    final controller = _controller(backend, _FakeConsentStore());
    await controller.initialize();

    await controller.friendRequestSent();

    expect(backend.events, isEmpty);
  });

  test('analytics and persistence errors never escape', () async {
    final backend = _FakeBackend()..throwOnOperation = true;
    final store = _FakeConsentStore()..throwOnWrite = true;
    final controller = _controller(backend, store);

    await expectLater(controller.initialize(), completes);
    await expectLater(controller.allow(), completes);
    await expectLater(controller.friendRequestSent(), completes);
  });

  test('event contract keeps only approved parameters and normalises source',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.logEvent('content_opened', {
      'content_type': 'movie',
      'content_id': 42,
      'source': 'home',
      'email': 'private@example.com',
      'username': 'private_user',
      'review_text': 'private review',
    });
    await controller.watchlistAdded(
      contentType: 'show',
      contentId: 9,
      source: 'free form text',
    );

    expect(backend.events.first.name, 'content_opened');
    expect(backend.events.first.parameters, {
      'content_type': 'movie',
      'source': 'home',
    });
    expect(backend.events.last.parameters, {
      'content_type': 'show',
      'source': 'unknown',
    });
  });

  test('content events share canonical names and content parameters', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.contentOpened(
      contentType: 'movie',
      contentId: 123,
      genre: 'Adventure',
      source: 'search',
    );
    await controller.ratingAdded(
      contentType: 'show',
      contentId: 456,
      source: 'show_detail',
    );
    await controller.reviewCreated(
      contentType: 'movie',
      contentId: 123,
      source: 'movie_detail',
    );

    expect(
      backend.events.map((event) => event.name),
      ['content_opened', 'rating_added', 'review_created'],
    );
    expect(backend.events.first.parameters?['genre'], 'Adventure');
    expect(backend.events[1].parameters?['content_type'], 'show');
    for (final event in backend.events) {
      expect(event.parameters, isNot(contains('content_id')));
    }
  });

  test('person opens include attribution without identity data', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.personOpened(
      personId: 88,
      source: 'person_credits',
      parentContentId: 42,
      parentContentType: 'movie',
    );

    expect(backend.events.single.name, 'person_opened');
    expect(backend.events.single.parameters, {
      'source': 'person_credits',
      'parent_content_type': 'movie',
    });
  });

  test('long sessions keep the latest thousand distinct impressions', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();
    Future<void> show(int id) => controller.recommendationImpression(
            attribution: RecommendationAttribution(
          contentId: id,
          contentType: 'movie',
          source: 'just_for_you',
          position: 0,
          algorithm: 'weighted_taste_profile',
          version: 'v1',
        ));
    for (var id = 1; id <= 1001; id++) {
      await show(id);
    }
    await show(1001);
    expect(backend.events, hasLength(1001));
    await show(1);
    expect(backend.events, hasLength(1002));
  });

  test('recommendation impressions are deduplicated but actions are not',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();
    const attribution = RecommendationAttribution(
      contentId: 7,
      contentType: 'movie',
      source: 'just_for_you',
      position: 0,
      algorithm: 'weighted_taste_profile',
      version: 'v1',
      reason: 'taste_profile',
      predictedScore: .82,
    );

    Future<void> impression() => controller.recommendationImpression(
          attribution: attribution,
        );
    await impression();
    await impression();
    await controller.recommendationOpened(
      attribution: attribution,
    );

    expect(
      backend.events.map((event) => event.name),
      ['recommendation_impression', 'recommendation_opened'],
    );
    expect(
        backend.events.first.parameters,
        Map<String, Object>.from(attribution.analyticsParameters)
          ..remove('content_id'));
  });

  test('rating can retain recommendation attribution', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();
    const attribution = RecommendationAttribution(
      contentId: 7,
      contentType: 'movie',
      source: 'just_for_you',
      position: 2,
      algorithm: 'weighted_taste_profile',
      version: 'v1',
      reason: 'rewatch',
      predictedScore: .7,
    );

    await controller.ratingAdded(
      contentType: 'movie',
      contentId: 7,
      source: 'just_for_you',
      recommendation: attribution,
    );

    expect(backend.events.single.name, 'rating_added');
    expect(
      backend.events.single.parameters,
      {'source': 'just_for_you', ...attribution.analyticsParameters}
        ..remove('content_id'),
    );
  });

  test('unified plan events require consent and reject private fields',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();
    for (final event in [
      'invite_preview',
      'accepted',
      'voted',
      'scheduled',
      'logged',
      'completed',
      'repeated'
    ]) {
      await controller.logEvent('watch_plan_$event', {
        'source': 'watch_plan',
        'size_bucket': 'two',
        'plan_type': 'friend',
        'watch_plan_id': 'private',
        'token': 'private',
        'notes': 'private',
        'person_id': 'private'
      });
    }
    expect(backend.events, hasLength(7));
    for (final event in backend.events) {
      expect(event.parameters, containsPair('size_bucket', 'two'));
      expect(event.parameters.toString(), isNot(contains('private')));
    }
    await controller.decline();
    await controller.logEvent('watch_plan_voted');
    expect(backend.events, hasLength(7));
  });

  test('watch-plan lifecycle keeps stable funnel dimensions', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.watchPlanCreated(
      watchPlanId: 'plan-1',
      contentId: 42,
      contentType: 'movie',
      planType: 'group',
      participantCount: 4,
      source: 'movie_detail',
    );
    await controller.watchLogged(
      contentType: 'movie',
      contentId: 42,
      source: 'watch_plan',
      watchPlanId: 'plan-1',
      planType: 'group',
      participantCount: 4,
    );

    expect(backend.events.map((event) => event.name),
        ['watch_plan_created', 'watch_logged']);
    for (final event in backend.events) {
      expect(event.parameters, isNot(contains('watch_plan_id')));
      expect(event.parameters, containsPair('plan_type', 'group'));
      expect(event.parameters, containsPair('participant_count', 4));
      expect(event.parameters, isNot(contains('content_id')));
    }
  });

  test('friend invite conversion and friendship remain distinct events',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.friendInviteConverted(
      inviteMethod: 'referral_link',
      source: 'shared_link',
    );
    await controller.friendConnected(source: 'shared_link');

    expect(backend.events.map((event) => event.name),
        ['friend_invite_converted', 'friend_connected']);
    expect(backend.events.first.parameters, {
      'invite_method': 'referral_link',
      'source': 'shared_link',
    });
  });

  test('first-run referral open waits for analytics consent', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.unknown));
    await controller.initialize();

    await controller.referralLinkOpened();
    expect(backend.events, isEmpty);

    await controller.allow();
    await controller.referralLinkOpened();

    expect(backend.events.map((event) => event.name),
        ['friend_invite_opened', 'shared_link_opened']);
  });

  test('signup and onboarding lifecycle events are not duplicated', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.signupStarted();
    await controller.signupStarted();
    await controller.signupCompleted();
    await controller.signupCompleted();
    await controller.onboardingStarted();
    await controller.onboardingStarted();
    await controller.onboardingCompleted(favouriteCount: 1);
    await controller.onboardingCompleted(favouriteCount: 1);

    expect(
      backend.events.map((event) => event.name),
      [
        'signup_started',
        'signup_completed',
        'onboarding_started',
        'taste_profile_completed',
      ],
    );
  });

  test('screen views are meaningful and consecutive duplicates are ignored',
      () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    await controller.screenViewed('Home');
    await controller.screenViewed('Home');
    await controller.screenViewed('Movie Detail');

    expect(backend.screens, ['Home', 'Movie Detail']);
  });

  test('a failed product operation does not emit its success event', () async {
    final backend = _FakeBackend();
    final controller =
        _controller(backend, _FakeConsentStore(AnalyticsConsent.accepted));
    await controller.initialize();

    Future<void> saveRating() async {
      await Future<void>.error(StateError('backend request failed'));
      await controller.ratingSaved(source: 'movie_detail');
    }

    await expectLater(saveRating(), throwsStateError);
    expect(backend.events, isEmpty);
  });

  testWidgets('first-open and sign-in stay free of optional consent sheets',
      (tester) async {
    final store = _FakeConsentStore();
    final controller = _controller(_FakeBackend(), store);
    await controller.initialize();
    final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        initialLocation: '/welcome',
        routes: [
          for (final path in ['/welcome', '/auth/signup', '/'])
            GoRoute(
                path: path,
                builder: (context, _) => Scaffold(
                    body: TextButton(
                        onPressed: () => context.go('/'),
                        child: const Text('Continue exploring'))))
        ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AnalyticsController>.value(
        value: controller,
        child: MaterialApp.router(
            routerConfig: router,
            builder: (_, child) =>
                RoutedAnalyticsConsentPrompt(router: router, child: child!))));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Help make Flixie better'), findsNothing);
    router.go('/auth/signup');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Help make Flixie better'), findsNothing);
    expect(controller.consent, AnalyticsConsent.unknown);
    await tester.tap(find.text('Continue exploring'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Help make Flixie better'), findsOneWidget);
    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(controller.consent, AnalyticsConsent.declined);
  });

  for (final allow in [false, true]) {
    testWidgets('consent disclosure expands and saves allow=$allow',
        (tester) async {
      tester.view.physicalSize =
          allow ? const Size(320, 568) : const Size(844, 390);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = _FakeConsentStore();
      final controller = _controller(_FakeBackend(), store);
      await controller.initialize();

      await tester.pumpWidget(
        ChangeNotifierProvider<AnalyticsController>.value(
          value: controller,
          child: MaterialApp(
            navigatorKey: rootNavigatorKey,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.8)),
              child: child!,
            ),
            home: const AnalyticsConsentPrompt(child: Scaffold()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Help make Flixie better'), findsOneWidget);
      expect(find.textContaining('PostHog receives the public ID'),
          findsOneWidget);
      expect(find.textContaining('whether you’re signed in'), findsOneWidget);
      final disclosure =
          find.textContaining('If you choose to allow analytics');
      expect(disclosure.hitTestable(), findsNothing);
      await tester.ensureVisible(find.text('What’s collected & how it’s used'));
      await tester.tap(find.text('What’s collected & how it’s used'));
      await tester.pumpAndSettle();
      expect(disclosure, findsOneWidget);
      expect(find.textContaining('Only PostHog receives catalogue page IDs'),
          findsOneWidget);
      expect(controller.consent, AnalyticsConsent.unknown);
      await tester.tap(find.text('What’s collected & how it’s used'));
      await tester.pumpAndSettle();
      expect(find.text('Decline'), findsOneWidget);
      expect(find.text('Allow analytics'), findsOneWidget);
      final declineSize =
          tester.getSize(find.widgetWithText(OutlinedButton, 'Decline'));
      final allowSize =
          tester.getSize(find.widgetWithText(FilledButton, 'Allow analytics'));
      expect(declineSize.width, allowSize.width);

      await tester
          .ensureVisible(find.text(allow ? 'Allow analytics' : 'Decline'));
      await tester.tap(find.text(allow ? 'Allow analytics' : 'Decline'));
      await tester.pumpAndSettle();
      expect(store.value,
          allow ? AnalyticsConsent.accepted : AnalyticsConsent.declined);
      expect(find.text('Allow analytics'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
