import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/posthog_analytics_backend.dart';
import 'package:flixie_app/core/analytics/shared_preferences_analytics_consent_store.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/presentation/pages/show_detail_screen.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../patrol_test/support/person_detail_fixture.dart';
import '../../movie_detail_loading_test.dart' as movie;
import '../../support/api_fixture.dart';
import 'show_detail_controller_test.dart' show ShowAuth;
import 'show_detail_screen_test.dart' show TvDetailFixture;

class _Guest extends movie.GuestAuth {
  @override
  AuthStatus status = AuthStatus.unauthenticated;
}

class _Member extends ShowAuth {
  @override
  AuthStatus get status => AuthStatus.authenticated;
}

class _Viewer extends PersonFixtureAuth {
  @override
  AuthStatus get status => AuthStatus.authenticated;
}

class _Recorder extends PostHogAnalyticsBackend {
  final opens = <Map<String, Object>>[];

  @override
  Future<void> setCollectionEnabled(bool enabled) async {}

  @override
  Future<void> logEvent(String name, Map<String, Object>? parameters) async {
    if (name == 'content_opened' || name == 'person_opened') {
      opens.add(parameters!);
    }
  }
}

void main() {
  late _Recorder recorder;
  late AnalyticsController analytics;
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesAnalyticsConsentStore.key: 'accepted',
    });
    recorder = _Recorder();
    analytics = AnalyticsController(
        backend: recorder,
        consentStore: SharedPreferencesAnalyticsConsentStore());
    await analytics.initialize();
  });
  tearDown(() => analytics.dispose());

  Widget tracked(Widget child) =>
      ChangeNotifierProvider.value(value: analytics, child: child);

  testWidgets('guest sees the movie before optional sections finish',
      (tester) async {
    final auth = _Guest();
    final service = movie.DelayedMovies();
    addTearDown(auth.dispose);
    await tester.pumpWidget(tracked(movie.app(auth, service, '348')));
    expect(recorder.opens, isEmpty);
    // Finishing sign-in while the request is in flight must not rewrite the visit.
    auth.status = AuthStatus.authenticated;
    service.core[348]!
        .complete(const Movie(id: 348, title: 'Alien', overview: 'A story.'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Alien'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    expect(recorder.opens.single['movie_id'], 348);
    expect(recorder.opens.single['movie_title'], 'Alien');
    expect(recorder.opens.single['is_authenticated'], false);
  });

  testWidgets('member opens a show and rebuilds without another view',
      (tester) async {
    final fixture = TvDetailFixture()..install();
    addTearDown(fixture.dispose);
    final auth = _Member();
    addTearDown(auth.dispose);
    await tester.pumpWidget(tracked(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ShowDetailScreen(showId: '101')))));
    await tester.pumpAndSettle();
    auth.notifyOnly();
    await tester.pumpAndSettle();
    expect(recorder.opens.single['show_id'], 101);
    expect(recorder.opens.single['show_title'], 'Alien: Earth');
    expect(recorder.opens.single['is_authenticated'], true);
  });

  testWidgets('person navigation uses the public name for each ID',
      (tester) async {
    final fixture = PersonDetailFixture()..photos = false;
    useApiFixture(fixture.client);
    final auth = _Viewer();
    final router = personFixtureRouter();
    addTearDown(router.dispose);
    addTearDown(auth.dispose);
    await tester.pumpWidget(tracked(personFixtureApp(auth, router)));
    await tester.pumpAndSettle();
    router.go('/people/43');
    await tester.pumpAndSettle();
    expect(recorder.opens.map((e) => e['person_id']), [42, 43]);
    expect(recorder.opens.map((e) => e['person_name']),
        ['Casey Fixture 42', 'Casey Fixture 43']);
    expect(recorder.opens.last['is_authenticated'], true);
  });
}
