import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/router/router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/app/theme/appearance_controller.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/social_auth_provider.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_header.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_tabs.dart';
import 'package:flixie_app/features/profile/presentation/pages/profile_diary_screen.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_library_tab.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/social_screen.dart';
import 'package:flixie_app/features/profile/presentation/pages/notification_screen.dart';
import 'package:flixie_app/features/settings/presentation/pages/settings_screen.dart';
import 'package:flixie_app/features/settings/presentation/widgets/favorite_genres_sheet.dart';
import 'shared_link_startup_test.dart' show StartupAuth;
import '../../features/guest/guest_router_test.dart' show GuestReferrals;
import '../../features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;

/// A fictional signed-in account whose library is deliberately held pending.
class LibraryAuth extends StartupAuth {
  LibraryAuth() {
    current = AuthStatus.authenticated;
  }
  User? viewer = const User(
      id: 'fictional-viewer',
      firstName: 'Casey',
      username: 'CaseyFilms',
      bio: 'Films with friends.',
      email: 'casey@example.invalid',
      iconColorId: 0,
      completedSetup: true,
      darkMode: true,
      profileBadges: ['FOUNDER']);
  Completer<User> library = Completer<User>();
  int libraryReads = 0;
  @override
  User? get dbUser => viewer;
  @override
  int get unreadNotificationCount => 0;
  @override
  bool isProviderConnected(SocialAuthProvider provider) => false;
  @override
  bool get hasPassword => true;
  @override
  bool get hasConnectedSocialProvider => true;
  @override
  Future<bool> ensureLibraryLoaded() async {
    libraryReads++;
    final owner = viewer?.id;
    try {
      final result = await library.future;
      if (viewer?.id != owner) return false;
      viewer = result;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  User hydrated() => viewer!.copyWith(
      watchedMovies: [],
      watchedShows: [],
      movieWatchlist: [],
      showWatchlist: [],
      favoriteMovies: [],
      favoriteShows: [],
      favoritePeople: [],
      favoriteGenres: []);
}

class LibraryAnalytics extends ActionAnalytics {
  @override
  AnalyticsConsent get consent => AnalyticsConsent.unknown;
}

class LibraryFixture {
  final auth = LibraryAuth(), analytics = LibraryAnalytics();
  final requests = <http.Request>[];
  late final router = buildRouter(auth, analytics, GuestReferrals());
  void install() {
    ApiClient.useClientForTesting(MockClient((request) async {
      requests.add(request);
      if (request.method != 'GET') throw StateError('Unexpected fixture write');
      final path = request.url.path;
      if (path == '/availability-alerts' ||
          path == '/return-reminders' ||
          path == '/community/settings') {
        return http.Response(
            jsonEncode({'enabled': false, 'communitySharing': false}), 200,
            headers: {'content-type': 'application/json'});
      }
      final Object data = path == '/search'
          ? {
              'page': 1,
              'totalPages': 1,
              'totalResults': 1,
              'results': [
                {'id': 348, 'media_type': 'movie', 'title': 'Alien'}
              ]
            }
          : path.endsWith('/activity')
              ? {'items': [], 'nextCursor': null}
              : path.endsWith('/watch-providers')
                  ? {'watchProviders': []}
                  : <Object>[];
      return http.Response(jsonEncode(data), 200,
          headers: {'content-type': 'application/json'});
    }));
  }

  Widget app(
          {double scale = 1,
          bool light = false,
          AppearanceController? appearance}) =>
      MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
            if (appearance != null)
              ChangeNotifierProvider<AppearanceController>.value(
                  value: appearance),
          ],
          child: MaterialApp.router(
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true),
                  child: child!)));

  void dispose() {
    router.dispose();
    auth.dispose();
    analytics.dispose();
    ApiClient.useClientForTesting(null);
  }
}

Future<void> selectTab(WidgetTester tester, String name) async {
  final tabs = find.text(name);
  for (var i = 0;
      i < 25 &&
          (tabs.evaluate().isEmpty ||
              tabs.first.hitTestable().evaluate().isEmpty);
      i++) {
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -140));
    await tester.pumpAndSettle();
  }
  await tester.pumpAndSettle();
  expect(tabs.first.hitTestable(), findsOneWidget);
  await tester.tap(tabs.first.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GuestAccess.clear();
  });

  for (final spec in [
    (path: '/social?tab=people', screen: SocialScreen),
    (path: '/notifications', screen: NotificationScreen),
  ]) {
    testWidgets('${spec.path} opens while saved collections are pending',
        (tester) async {
      final f = LibraryFixture()..install();
      addTearDown(f.dispose);
      f.router.go(spec.path);
      await tester.pumpWidget(f.app());
      await tester.pumpAndSettle();
      expect(find.byType(spec.screen), findsOneWidget);
      expect(find.text('Loading your library…'), findsNothing);
      expect(f.auth.dbUser!.hasLibrarySnapshot, isFalse);
      expect(f.auth.libraryReads, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Watchlist opens independently and owns saved-title recovery',
      (tester) async {
    final f = LibraryFixture()..install();
    addTearDown(f.dispose);
    f.router.go('/watchlist');
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistScreen), findsOneWidget);
    expect(find.text('Loading your library…'), findsNothing);
    expect(f.auth.libraryReads, 0);
    expect(find.text('Couldn’t load your watchlist'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(
        f.requests
            .any((r) => r.url.path == '/users/fictional-viewer/watchlists'),
        isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Settings opens immediately and only genre editing waits for selections',
      (tester) async {
    final f = LibraryFixture()..install();
    addTearDown(f.dispose);
    final appearance =
        AppearanceController(await SharedPreferences.getInstance());
    addTearDown(appearance.dispose);
    f.router.go('/settings');
    await tester.pumpWidget(f.app(appearance: appearance));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(f.auth.libraryReads, 0);
    expect(find.text('Loading your library…'), findsNothing);
    final settingsScroll = find
        .descendant(
            of: find.byType(SettingsScreen), matching: find.byType(Scrollable))
        .first;
    for (var i = 0;
        i < 15 &&
            find.text('Content Preferences').hitTestable().evaluate().isEmpty;
        i++) {
      await tester.drag(settingsScroll, const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 350));
    }
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Content Preferences').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Content Preferences').hitTestable());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(FavoriteGenresSheet), findsNothing);
    expect(find.text('Loading your genre preferences…'), findsOneWidget);
    expect(f.auth.libraryReads, 1);
    f.auth.library.complete(f.auth.hydrated().copyWith(favoriteGenres: [28]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
        tester
            .widget<FavoriteGenresSheet>(find.byType(FavoriteGenresSheet))
            .currentGenres,
        [28]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Search submits and shows results before the library is ready',
      (tester) async {
    final f = LibraryFixture()..install();
    addTearDown(f.dispose);
    f.router.go('/search');
    await tester.pumpWidget(f.app());
    await tester.pumpAndSettle();
    expect(f.auth.dbUser!.hasLibrarySnapshot, isFalse);
    expect(find.text('Loading your library…'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Alien');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Alien', findRichText: true), findsWidgets);
    expect(f.requests.where((r) => r.url.path == '/search'), hasLength(1));
    expect(f.auth.libraryReads, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Profile keeps identity and independent tabs usable, then reveals Taste',
      (tester) async {
    final f = LibraryFixture()..install();
    addTearDown(f.dispose);
    f.router.go('/profile');
    await tester.pumpWidget(f.app());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Casey'), findsOneWidget);
    expect(find.text('@CaseyFilms'), findsOneWidget);
    expect(find.text('Films with friends.'), findsOneWidget);
    expect(
        tester
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView).first)
            .profileBadges,
        ['FOUNDER']);
    // The history shortcut can put the lazy Taste section below the fold.
    await tester.scrollUntilVisible(find.byType(ContentPlaceholder), 100,
        scrollable: find.byType(Scrollable).first);
    expect(find.byType(ContentPlaceholder), findsWidgets);
    expect(find.byType(ProfileLibraryTab), findsNothing);
    expect(find.text('Loading your library…'), findsNothing);
    expect(f.auth.libraryReads, 1);
    await selectTab(tester, 'Diary');
    expect(find.text('Dear film diary,'), findsOneWidget);
    await selectTab(tester, 'Activity');
    expect(find.text('All'), findsOneWidget);
    await selectTab(tester, 'Taste');
    expect(find.byType(ProfileLibraryTab), findsNothing);
    final header = tester.element(find.byType(ProfileHeader));
    f.auth.library.complete(f.auth.hydrated());
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(ProfileHeader)), same(header));
    expect(find.byType(ProfileLibraryTab), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Profile retry stays within the section and Search remains available',
      (tester) async {
    final f = LibraryFixture()..install();
    addTearDown(f.dispose);
    f.router.go('/profile');
    await tester.pumpWidget(f.app());
    await tester.pump();
    await tester.scrollUntilVisible(find.byType(ContentPlaceholder), 100,
        scrollable: find.byType(Scrollable).first);
    expect(f.auth.libraryReads, 1);
    f.auth.library.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileHeader), findsOneWidget);
    expect(find.text('Couldn’t load your library.'), findsOneWidget);
    expect(find.byType(ProfileLibraryTab), findsNothing);
    f.auth.library = Completer<User>();
    await Scrollable.ensureVisible(tester.element(find.text('Try again')),
        alignment: .5);
    await tester.pumpAndSettle();
    expect(find.text('Try again').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(f.auth.libraryReads, 2);
    f.router.go('/search');
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(f.auth.dbUser!.hasLibrarySnapshot, isFalse);
    f.auth.library.complete(f.auth.hydrated());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final spec in [
    (size: const Size(320, 740), scale: 2.0, light: false),
    (size: const Size(844, 390), scale: 1.0, light: true),
    (size: const Size(1194, 834), scale: 2.0, light: true),
  ]) {
    testWidgets('loading Profile reflows at ${spec.size} ${spec.scale}x',
        (tester) async {
      tester.view.physicalSize = spec.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final f = LibraryFixture()..install();
      addTearDown(f.dispose);
      f.router.go('/profile');
      await tester.pumpWidget(f.app(scale: spec.scale, light: spec.light));
      await tester.pump(const Duration(milliseconds: 300));
      await selectTab(tester, 'Diary');
      expect(
          tester
              .widget<ProfileTabSelector>(find.byType(ProfileTabSelector))
              .selected
              .name,
          'diary');
      await tester.scrollUntilVisible(find.text('Dear film diary,'), 100,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileDiaryScreen), findsOneWidget);
      expect(find.text('Dear film diary,'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
