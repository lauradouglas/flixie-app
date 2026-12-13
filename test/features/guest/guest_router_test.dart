import 'package:flixie_app/features/guest/presentation/guest_home_screen.dart';
import 'package:flixie_app/features/pip_games/presentation/pages/pip_games_screen.dart';
import 'package:flixie_app/features/pip_games/audio/game_audio.dart';
import '../../support/fake_game_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/features/guest/presentation/guest_community_feed.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/referral_attribution_store.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../movies/movie_detail_action_flow_test.dart'
    show ActionAuth, ActionAnalytics;

class GuestAuth extends ActionAuth {
  @override
  int get activityVersion => 0;
  @override
  AuthStatus get status => AuthStatus.unauthenticated;
  @override
  Listenable get authStatusListenable => this;
  @override
  bool get needsSocialProfile => false;
  @override
  bool get isLoading => false;
}

class GuestReferrals implements ReferralAttributionStore {
  @override
  Future<void> clear() async {}
  @override
  Future<String?> read() async => null;
  @override
  Future<void> save(String value) async {}
}

void main() {
  setUp(() {
    GameAudioSession.backendFactory = FakeGameAudioBackend.new;
  });
  tearDown(() {
    GameAudioSession.backendFactory = NativeGameAudioBackend.new;
  });
  setUp(() => SharedPreferences.setMockInitialValues(
      {FirstOpenStore.welcomeSeenKey: true}));
  setUpAll(() async {
    for (final family in ['Manrope', '.SF Pro Display', 'Roboto']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  for (final (name, size, scale) in [
    ('phone', const Size(390, 844), 1.0),
    ('small-large-text', const Size(320, 568), 2.0),
    ('tablet', const Size(1024, 768), 1.0)
  ]) {
    testWidgets(
        '$name guest Home has public activity and exactly Home Search You tabs',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final captureKey = GlobalKey();
      GuestAccess.clear();
      final requests = <String>[];
      ApiClient.useClientForTesting(MockClient((request) async {
        requests.add(request.url.path);
        return http.Response(
            jsonEncode(request.url.path == '/guest/home'
                ? {
                    'activity': [
                      {
                        'id': 'fixture-review',
                        'movie': {
                          'id': 348,
                          'title': 'Alien',
                          'mediaType': 'MOVIE'
                        },
                        'user': {
                          'username': 'FilmFriend',
                          'avatar': null,
                          'profileBadges': ['FOUNDER']
                        }
                      }
                    ],
                    'communities': [
                      {'id': 27, 'name': 'Horror'}
                    ]
                  }
                : request.url.path == '/guest/community/activity'
                    ? {'items': [], 'nextCursor': null}
                    : [
                        {'id': 348, 'title': 'Alien', 'mediaType': 'MOVIE'}
                      ]),
            200);
      }));
      final auth = GuestAuth(), analytics = ActionAnalytics();
      final router = buildRouter(auth, analytics, GuestReferrals());
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
          ],
          child: RepaintBoundary(
              key: captureKey,
              child: MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  routerConfig: router,
                  theme: AppTheme.darkTheme,
                  builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(scale),
                          disableAnimations: true),
                      child: child!)))));
      await tester.pumpAndSettle();
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
          .onRefresh();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
          find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Home'),
          findsOneWidget);
      expect(
          find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'Search'),
          findsOneWidget);
      expect(
          find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.label == 'You'),
          findsOneWidget);
      expect(find.text('Plans'), findsNothing);
      expect(find.text('Social'), findsNothing);
      expect(
          requests.where((path) =>
              path.startsWith('/users') ||
              path.startsWith('/friends') ||
              path.startsWith('/community/')),
          isEmpty);
      expect(tester.takeException(), isNull);
      const output = String.fromEnvironment('GUEST_SCREENSHOT_DIR');
      if (output.isNotEmpty) {
        await tester.runAsync(() async {
          final image = await (captureKey.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(output).create(recursive: true);
          await File('$output/$name-home.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      // Public discovery uses the same immediate iOS entry as nearby pages,
      // while keeping a real route to pop back from.
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        router.push('/around-flixie');
        await tester.pumpAndSettle();
        final route =
            ModalRoute.of(tester.element(find.byType(GuestCommunityFeed)))!;
        expect(route.transitionDuration, Duration.zero);
        expect(route.canPop, isTrue);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(GuestHomeScreen), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      // All three games are genuinely reachable without a signup redirect.
      await tester.scrollUntilVisible(
          find.text('Take a break with Pip’s games'), 400,
          scrollable: find
              .descendant(
                  of: find.byType(GuestHomeScreen),
                  matching: find.byType(Scrollable))
              .first);
      await Scrollable.ensureVisible(
          tester.element(find.text('Take a break with Pip’s games')),
          alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take a break with Pip’s games'));
      await tester.pumpAndSettle();
      expect(find.byType(PipGamesScreen), findsOneWidget);
      for (final path in [
        '/play/pip-pairs',
        '/play/space-premiere',
        '/play/popcorn-catch'
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, path);
        expect(find.text('Create account'), findsNothing);
        expect(tester.takeException(), isNull);
      }
      router.go('/');
      await tester.pumpAndSettle();
      await tester.tap(find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'You'));
      await tester.pumpAndSettle();
      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.text('Your streaming services'), findsNothing);
      expect(find.text('Already a member? Sign in'), findsOneWidget);
      await tester.tap(find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == 'Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Join free'));
      await tester.pumpAndSettle();
      expect(find.text('Already have an account?'), findsOneWidget);
      await tester.ensureVisible(find.text('Sign In'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Already have an account?'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
      auth.dispose();
      analytics.dispose();
      ApiClient.useClientForTesting(null);
    });
  }
}
