import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/discovery/models/discovery_topic.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_screen.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_welcome_screen.dart';
import 'package:flixie_app/features/discovery/presentation/widgets/discovery_example.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/guest/presentation/pages/why_flixie_screen.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';

GoRouter _router(String path) => GoRouter(initialLocation: path, routes: [
      GoRoute(
          path: '/start-exploring',
          builder: (_, __) => const DiscoveryWelcomeScreen()),
      GoRoute(
          path: '/explore-flixie',
          builder: (_, state) => DiscoveryScreen(
              topic:
                  DiscoveryTopic.fromName(state.uri.queryParameters['topic']),
              returning: state.uri.queryParameters['view'] == 'returning')),
      GoRoute(path: '/why-flixie', builder: (_, __) => const WhyFlixieScreen()),
      for (final path in [
        '/',
        '/search',
        '/guest-diary',
        '/guest-watchlist',
        '/settings',
        '/auth/signup',
        '/auth/login'
      ])
        GoRoute(
            path: path,
            builder: (_, state) =>
                Scaffold(body: Text('Destination: ${state.uri}'))),
    ]);
Future<void> _mount(WidgetTester tester, GoRouter router,
    {double scale = 1}) async {
  await tester.pumpWidget(MaterialApp.router(
      theme: AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!)));
  await tester.pumpAndSettle();
}

Uri _location(WidgetTester tester) =>
    GoRouterState.of(tester.element(find.byType(Scaffold).last)).uri;

Future<void> _tap(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    GuestAccess.clear();
    SharedPreferences.setMockInitialValues({});
  });
  test('only the exact Explore route is public and unknown topics are harmless',
      () {
    expect(GuestAccess.isPublicPath('/explore-flixie'), isTrue);
    expect(GuestAccess.isPublicPath('/explore-flixie/private'), isFalse);
    expect(GuestAccess.isPublicPath('/settings'), isFalse);
    expect(DiscoveryTopic.fromName('not-a-topic'), isNull);
    expect(DiscoveryTopic.values.length, 29);
  });

  for (final (label, destination) in [
    ('Find something to watch', '/search?focus=1'),
    ('Remember what I’ve watched', '/guest-diary'),
    ('Keep up with my shows', '/search?mode=shows&focus=1'),
    ('Watch with my people', '/explore-flixie?topic=picker'),
  ]) {
    testWidgets('$label opens its actual destination without extra setup',
        (tester) async {
      final router = _router('/start-exploring');
      addTearDown(router.dispose);
      GuestAccess.destination = '/movies/348';
      GuestAccess.action = 'watchlist';
      await _mount(tester, router);
      await _tap(tester, label);
      expect(_location(tester).toString(), destination);
      expect(GuestAccess.destination, '/movies/348');
      expect(GuestAccess.action, 'watchlist');
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Your next watch\nstarts here.'), findsOneWidget);
    });
  }
  testWidgets('Skip is always reachable and preserves an existing intent',
      (tester) async {
    final router = _router('/start-exploring');
    addTearDown(router.dispose);
    GuestAccess.destination = '/shows/1399';
    GuestAccess.action = 'episode';
    await _mount(tester, router);
    await _tap(tester, 'Skip');
    expect(_location(tester).path, '/');
    expect(GuestAccess.destination, '/shows/1399');
    expect(GuestAccess.action, 'episode');
  });
  testWidgets(
      'More ways is optional and closes before the selected topic opens',
      (tester) async {
    final router = _router('/start-exploring');
    addTearDown(router.dispose);
    await _mount(tester, router);
    expect(find.text('Have a little fun'), findsNothing);
    await _tap(tester, 'More ways to enjoy Flixie');
    expect(find.text('Have a little fun'), findsOneWidget);
    await _tap(tester, 'Have a little fun');
    expect(_location(tester).queryParameters['topic'], 'arcade');
    expect(find.text('A little cinema intermission'), findsOneWidget);
    expect(find.text('What else would you enjoy?'), findsNothing);
  });
  testWidgets(
      'all topics are independently findable and original tour remains available',
      (tester) async {
    final router = _router('/explore-flixie');
    addTearDown(router.dispose);
    await _mount(tester, router);
    for (final group in DiscoveryGroup.values) {
      await _tap(tester, group.title);
      for (final topic
          in DiscoveryTopic.values.where((t) => t.group == group)) {
        expect(find.text(topic.label), findsOneWidget);
      }
    }
    await _tap(tester, 'Take the original story tour');
    expect(find.byType(WhyFlixieScreen), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('A little more\nto explore.'), findsOneWidget);
  });
  testWidgets(
      'return suggestions are useful without fabricating account activity',
      (tester) async {
    final router = _router('/explore-flixie?view=returning');
    addTearDown(router.dispose);
    await _mount(tester, router);
    for (final group in DiscoveryReturnGroup.values) {
      await _tap(tester, group.label);
      for (final topic in group.topics) {
        expect(find.text(topic.label), findsOneWidget);
      }
      expect(find.textContaining('Robin added'), findsNothing);
      expect(find.textContaining('new-activity notices'), findsOneWidget);
    }
    await _tap(tester, 'Pip arcade & leaderboards');
    expect(_location(tester).queryParameters['topic'], 'arcade');
  });
  testWidgets(
      'examples, TV progress and ratings never write to APIs or guest storage',
      (tester) async {
    final requests = <String>[];
    ApiClient.useClientForTesting(MockClient((r) async {
      requests.add('${r.method} ${r.url.path}');
      return http.Response(jsonEncode({}), 500);
    }));
    addTearDown(() => ApiClient.useClientForTesting(null));
    final router = _router('/explore-flixie?topic=tv');
    addTearDown(router.dispose);
    await _mount(tester, router);
    await _tap(tester, 'Mark episode 4 watched');
    expect(find.text('Season 1 · Episode 5 is up next'), findsOneWidget);
    router.go('/explore-flixie?topic=shared');
    await tester.pumpAndSettle();
    await _tap(tester, '8');
    expect(find.text('Your film-night rating: 8/10'), findsOneWidget);
    final avatars = tester
        .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))
        .toList();
    expect(avatars.every((a) => a.profileBadges.isNotEmpty), isTrue);
    router.go('/explore-flixie?topic=watchlist');
    await tester.pumpAndSettle();
    await _tap(tester, 'Save Alien in this example');
    expect(find.text('Alien is saved in this example.'), findsOneWidget);
    expect(requests, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 2.0),
    (const Size(430, 932), 1.0),
    (const Size(1024, 768), 2.0),
  ]) {
    testWidgets(
        'first visit, choices and all examples reflow at $size / $scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = _router('/start-exploring');
      addTearDown(router.dispose);
      await _mount(tester, router, scale: scale);
      await tester.ensureVisible(find.text('Keep up with my shows'));
      expect(tester.takeException(), isNull);
      await _tap(tester, 'More ways to enjoy Flixie');
      await tester.ensureVisible(find.text('Make Flixie my own'));
      expect(tester.takeException(), isNull);
      await _tap(tester, 'I’ll explore on my own');
      for (final topic in DiscoveryTopic.values) {
        router.go('/explore-flixie?topic=${topic.name}');
        await tester.pumpAndSettle();
        expect(find.byType(DiscoveryExample), findsOneWidget);
        await tester.ensureVisible(find.text(topic.actionLabel));
        expect(tester.takeException(), isNull, reason: topic.name);
      }
      router.go('/explore-flixie?view=returning');
      await tester.pumpAndSettle();
      for (final group in DiscoveryReturnGroup.values) {
        await _tap(tester, group.label);
        await tester.ensureVisible(find.text(group.topics.last.label));
        expect(tester.takeException(), isNull, reason: group.name);
      }
    });
  }
}
