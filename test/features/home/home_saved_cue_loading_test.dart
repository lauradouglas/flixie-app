import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import '../../support/film_guidance_fixture.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('ready priority is usable before diary and TV finish loading',
      (t) async {
    final auth = GuidanceAuth();
    final service = GuidanceSoonService()..rows = [guideAlien];
    final soon = WatchSoonController(service: service)
      ..syncUser(auth.dbUser!.id, 0);
    final marks = <Map<String, Object?>>[];
    StartupTrace.observer = marks.add;
    addTearDown(() => StartupTrace.observer = null);
    addTearDown(soon.dispose);
    addTearDown(auth.dispose);
    var logs = 0;
    final loading = ValueNotifier(true);
    addTearDown(loading.dispose);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: ValueListenableBuilder(
                      valueListenable: loading,
                      builder: (_, pending, __) => HomePersonalSection(
                          loading: pending,
                          latestDiary: null,
                          onLog: (_) => logs++))))),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(guidanceApp(auth: auth, router: router, soon: soon));
    await t.pumpAndSettle();
    expect(loading.value, true);
    expect(find.text('You wanted to watch'), findsOneWidget);
    expect(find.text('Alien'), findsOneWidget);
    await t.tap(find.text('Log watch'));
    expect(logs, 1);
    expect(
        marks
            .where((mark) => mark['phase'] == 'home-watch-soon-rendered')
            .length,
        1);
    loading.value = false;
    await t.pumpAndSettle();
    expect(
        marks
            .where((mark) => mark['phase'] == 'home-watch-soon-rendered')
            .length,
        1);
    auth.select(guideUser('other'));
    soon.syncUser('other', 0);
    service.rows = [];
    await t.pumpAndSettle();
    expect(find.text('You wanted to watch'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
