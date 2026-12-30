import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'package:flixie_app/features/authentication/models/signup_country.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../support/api_fixture.dart';
import '../guest/guest_router_test.dart' show GuestAuth, GuestReferrals;
import '../movies/movie_detail_action_flow_test.dart' show ActionAnalytics;
import 'signup_journey_test.dart'
    show JourneyAuth, JourneyData, JourneySetup, pumpJourney;

const _countries = [
  Country(
      id: 1,
      name: 'United Kingdom',
      abbreviation: 'GB',
      nativeName: 'United Kingdom'),
  Country(id: 2, name: 'Canada', abbreviation: 'CA', nativeName: 'Canada'),
  Country(id: 3, name: 'France', abbreviation: 'FR', nativeName: 'France'),
];

class _SocialUser extends Fake implements fb.User {
  @override
  String get email => 'casey@example.invalid';
  @override
  String get displayName => 'Private Provider Name';
}

class _Signup extends GuestAuth {
  _Signup(this.needsSocialProfile);
  @override
  final bool needsSocialProfile;
  @override
  fb.User? get firebaseUser => needsSocialProfile ? _SocialUser() : null;
  final submitted = <int?>[];

  @override
  Future<bool> beginAvatarSignUp({
    required bool termsAccepted,
    bool communitySharing = true,
    required String email,
    required String password,
    required String displayName,
    required String username,
    int? languageId,
    int? countryId,
    String? referralCode,
  }) async {
    submitted.add(countryId);
    account = User(
        id: 'fixture',
        firstName: displayName,
        username: username,
        email: 'casey@example.invalid',
        iconColorId: 1,
        completedSetup: false,
        darkMode: true,
        countryId: countryId);
    return true;
  }

  @override
  void updateCachedUser(User user) => account = user;

  @override
  Future<bool> completeSignupWithDefaultAvatar() async => true;
}

class _Services extends JourneySetup {
  @override
  Future<List<Country>> countries() async => _countries;
  @override
  Future<List<WatchProvider>> providers(int countryId) async {
    const names = [
      'Apple TV',
      'Netflix',
      'Disney Plus',
      'HBO Max',
      'Amazon Prime Video',
      'NOW',
      'MUBI'
    ];
    return [
      for (final (index, name) in names.indexed)
        WatchProvider.fromJson({'id': index + 1, 'providerName': name})
    ];
  }

  final saves = <(int, List<int>)>[];
  @override
  Future<void> saveWatching(
      String id, Country country, Set<int> providers) async {
    saves.add((country.id, providers.toList()));
  }
}

class _RegionalServices extends _Services {
  int? countryOnlySave;

  @override
  Future<void> saveCountry(String id, Country country) async {
    countryOnlySave = country.id;
  }

  @override
  Future<List<WatchProvider>> providers(int countryId) =>
      const SetupService().providers(countryId);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester, {String? region = 'CA'}) {
  tester.platformDispatcher.localeTestValue = Locale('fr', region);
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);
}

Future<_Signup> _form(WidgetTester tester,
    {bool social = false, bool offline = false}) async {
  ApiClient.setToken(null);
  useApiFixture(MockClient((request) async {
    if (request.url.path == '/utils/countries') {
      if (offline) return http.Response('{}', 503);
      return http.Response(jsonEncode(_countries), 200);
    }
    if (request.url.path == '/users/casey/exists') {
      return http.Response('false', 200);
    }
    throw StateError('Unexpected signup request ${request.url.path}');
  }));
  final auth = _Signup(social);
  final analytics = ActionAnalytics();
  addTearDown(auth.dispose);
  addTearDown(analytics.dispose);
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
      ],
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: SignupScreen(referralStore: GuestReferrals()))));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _submit(WidgetTester tester, _Signup auth) async {
  Future<void> fill(String label, String value) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), value);
  }

  await fill('Display name', 'Casey');
  await fill('Username', 'casey');
  if (!auth.needsSocialProfile) {
    await fill('Email Address', 'casey@example.invalid');
    await fill('Password', 'Example1!');
    await fill('Confirm Password', 'Example1!');
  }
  await tester.pump(const Duration(milliseconds: 400));
  await _tap(tester, find.text('I agree to the Terms of Use'));
  await _tap(tester, find.text('Continue'));
}

void main() {
  test('matches catalogue region codes without guessing a missing country', () {
    expect(signupCountry(_countries, deviceRegion: ' ca ')?.id, 2);
    expect(signupCountry(_countries, deviceRegion: 'UK')?.id, 1);
    expect(signupCountry(_countries, deviceRegion: 'ZZ'), isNull);
    expect(
        signupCountry(_countries, deviceRegion: 'CA', selectedId: 99), isNull);
  });

  testWidgets(
      'email signup sends the phone region even with a different app language',
      (tester) async {
    _phone(tester);
    final auth = await _form(tester);
    expect(find.text('Which country do you watch in?'), findsOneWidget);
    expect(find.text('Canada'), findsOneWidget);
    expect(auth.submitted, isEmpty);
    await _submit(tester, auth);
    expect(auth.submitted, [2]);
    expect(auth.dbUser?.watchProviderRegion, 'CA');
  });

  testWidgets(
      'social profile can change the suggested country before continuing',
      (tester) async {
    _phone(tester);
    final auth = await _form(tester, social: true);
    expect(find.text('Private Provider Name'), findsNothing);
    expect(find.text('casey@example.invalid'), findsOneWidget);
    await _tap(tester, find.text('Canada'));
    await tester.enterText(
        find.widgetWithText(TextField, 'Search countries...'), 'Fran');
    await tester.pumpAndSettle();
    await _tap(tester, find.widgetWithText(ListTile, 'France'));
    expect(find.text('France'), findsOneWidget);
    await _submit(tester, auth);
    expect(auth.submitted, [3]);
    expect(auth.dbUser?.firstName, 'Casey');
    expect(auth.dbUser?.watchProviderRegion, 'FR');
  });

  testWidgets(
      'picker results remain reachable beside a landscape keyboard with large text',
      (tester) async {
    tester.view.physicalSize = const Size(640, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const MediaQuery(
            data: MediaQueryData(
                size: Size(640, 320),
                textScaler: TextScaler.linear(2),
                viewInsets: EdgeInsets.only(bottom: 178)),
            child: Scaffold(
                resizeToAvoidBottomInset: false,
                body: SignupCountryPickerSheet(countries: _countries)))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'France');
    await tester.pumpAndSettle();
    final result = find.widgetWithText(ListTile, 'France');
    await tester.ensureVisible(result);
    await tester.pumpAndSettle();
    expect(result.hitTestable(), findsOneWidget);
    expect(tester.getCenter(result).dy, lessThan(320 - 178));
    expect(tester.takeException(), isNull);
  });

  for (final state in ['cleared', 'missing region', 'offline']) {
    testWidgets('country is optional when $state', (tester) async {
      _phone(tester, region: state == 'missing region' ? null : 'CA');
      final auth =
          await _form(tester, social: true, offline: state == 'offline');
      if (state == 'cleared') {
        await _tap(tester, find.byTooltip('Clear country'));
      }
      expect(
          find.text(state == 'offline'
              ? 'Retry loading countries'
              : 'Select country'),
          findsOneWidget);
      await _submit(tester, auth);
      expect(auth.submitted, [null]);
    });
  }

  testWidgets(
      'setup offers country without requiring a watchlist, services or alerts',
      (tester) async {
    _phone(tester);
    final setup = _Services();
    final auth = JourneyAuth();
    final router =
        await pumpJourney(tester, 'home', JourneyData(), auth, setup: setup);
    addTearDown(router.dispose);
    await _tap(tester, find.text('Choose streaming services'));
    expect(find.text('Where do you watch?').hitTestable(), findsOneWidget);
    expect(find.text('Canada').hitTestable(), findsOneWidget);
    expect(find.text('Save and go back').hitTestable(), findsOneWidget);
    expect(find.text('Streaming services (optional)'), findsOneWidget);
    await _tap(tester, find.text('Save and go back'));
    expect(setup.saves.single.$1, 2);
    expect(setup.saves.single.$2, isEmpty);
    expect(auth.finishes, 0);
    expect(find.text('What brings you to Flixie?'), findsOneWidget);
  });

  testWidgets(
      'search reaches all services and keeps selections in the short list',
      (tester) async {
    _phone(tester);
    final setup = _Services();
    final router = await pumpJourney(
        tester, 'home', JourneyData(), JourneyAuth(),
        setup: setup);
    addTearDown(router.dispose);
    await _tap(tester, find.text('Choose streaming services'));
    expect(find.byType(CheckboxListTile), findsNWidgets(5));
    final search = find.widgetWithText(TextField, 'Search streaming services');
    await tester.enterText(search, 'mubi');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('MUBI'));
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'MUBI'))
            .value,
        isTrue);
    await _tap(tester, find.text('Show all services'));
    await _tap(tester, find.text('NOW'));
    await _tap(tester, find.text('Save and go back'));
    expect(setup.saves.single.$2, unorderedEquals([6, 7]));
  });

  testWidgets(
      'changing country refreshes the ranked list, search and saved services',
      (tester) async {
    _phone(tester, region: 'GB');
    final setup = _RegionalServices();
    final paths = <String>[];
    useApiFixture(MockClient((request) async {
      paths.add(request.url.path);
      final id = int.parse(request.url.pathSegments.last);
      return http.Response(
          jsonEncode({
            'countryId': id,
            'region': id == 1 ? 'GB' : 'CA',
            'watchProviders': [
              if (id == 1)
                {'id': 38, 'providerName': 'BBC iPlayer', 'displayPriority': 55}
              else
                {'id': 230, 'providerName': 'Crave', 'displayPriority': 7},
              {'id': 8, 'providerName': 'Netflix', 'displayPriority': 0},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'});
    }));
    final router = await pumpJourney(
        tester, 'home', JourneyData(), JourneyAuth(),
        setup: setup);
    addTearDown(router.dispose);
    await _tap(tester, find.text('Choose streaming services'));
    List<String?> names() => tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .map((tile) => (tile.title as Text).data)
        .toList();
    expect(names(), ['BBC iPlayer', 'Netflix']);
    await _tap(tester, find.text('BBC iPlayer'));
    await _tap(tester, find.text('Netflix'));
    final search = find.widgetWithText(TextField, 'Search streaming services');
    await tester.enterText(search, 'bbc');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('United Kingdom'));
    await _tap(tester, find.widgetWithText(ListTile, 'Canada'));
    expect(paths, [
      '/utils/streaming-providers/1',
      '/utils/streaming-providers/2',
    ]);
    expect(names(), ['Crave', 'Netflix']);
    expect(
        tester
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'Netflix'))
            .value,
        isTrue);
    await tester.enterText(search, 'bbc');
    await tester.pumpAndSettle();
    expect(names(), isEmpty);
    await _tap(tester, find.text('Save and go back'));
    expect(setup.saves.single.$1, 2);
    expect(setup.saves.single.$2, [8]);
  });

  testWidgets('an empty local catalogue keeps country and sharing available',
      (tester) async {
    _phone(tester);
    final setup = _RegionalServices();
    useApiFixture(MockClient((request) async => http.Response(
        '{"countryId":2,"region":"CA","watchProviders":[]}', 200,
        headers: {'content-type': 'application/json'})));
    final router = await pumpJourney(
        tester, 'home', JourneyData(), JourneyAuth(),
        setup: setup);
    addTearDown(router.dispose);
    await _tap(tester, find.text('Choose streaming services'));
    expect(
        find.textContaining('streaming listings for Canada'), findsOneWidget);
    expect(find.text('Around Flixie'), findsOneWidget);
    expect(find.text('Watchlist availability alerts'), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    await _tap(tester, find.text('Save and go back'));
    expect(setup.countryOnlySave, 2);
    expect(setup.saves, isEmpty);
  });

  testWidgets('saved country wins and skipping a change writes nothing',
      (tester) async {
    _phone(tester);
    final setup = _Services();
    final auth = JourneyAuth();
    auth.account = auth.account!.copyWith(countryId: 3);
    final router =
        await pumpJourney(tester, 'home', JourneyData(), auth, setup: setup);
    addTearDown(router.dispose);
    await _tap(tester, find.text('Choose streaming services'));
    await _tap(tester, find.text('France'));
    await _tap(tester, find.widgetWithText(ListTile, 'Canada'));
    await _tap(tester, find.text('Skip for now'));
    expect(setup.saves, isEmpty);
    expect(auth.dbUser?.countryId, 3);
  });
}
