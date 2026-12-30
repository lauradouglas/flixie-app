import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import '../../../support/film_guidance_fixture.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'home_episode_fixture.dart';

const cue = ContinueWatchingShow(
    showId: 15621,
    name: 'The Newsroom',
    watchedEpisodes: 2,
    totalEpisodes: 10,
    completionPercent: 20);

Future<void> runHomeEpisodeQuickActionsJourney(WidgetTester t,
    {Size? size, double scale = 1, bool lowerSection = false}) async {
  SharedPreferences.setMockInitialValues({});
  if (size != null) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }
  final auth = GuidanceAuth(), service = HomeEpisodeServiceFixture();
  addTearDown(auth.dispose);
  await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        Provider<HomeContinueWatchingDataService>.value(value: service),
      ],
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: lowerSection
                      ? ContinueWatchingCarousel(
                          shows: const [cue], onTap: (_) {})
                      : HomeContinueWatchingCue(
                          show: cue, service: service, onOpen: () {}))))));
  await t.pumpAndSettle();
  expect(find.text('Watched S1 E3'), findsOneWidget);
  expect(find.textContaining('Hidden episode title'), findsNothing);
  await t.ensureVisible(find.text('Watched S1 E3'));
  await t.tap(find.text('Watched S1 E3'));
  await t.pumpAndSettle();
  expect(service.writes, [3]);
  expect(find.text('Watched S1 E4'), findsOneWidget);
  await t.tap(find.text('Undo'));
  await t.pumpAndSettle();
  expect(service.undone!.revisions.keys, [3]);
  expect(find.text('Watched S1 E3'), findsOneWidget);
  // Let the completed Undo confirmation clear before the next action.
  await t.pump(const Duration(seconds: 5));
  await t.pumpAndSettle();
  await t.ensureVisible(find.byTooltip('Continue Watching options').first);
  await t.tap(find.byTooltip('Continue Watching options').first);
  await t.pumpAndSettle();
  await t.ensureVisible(find.text('I’ve watched more'));
  await t.tap(find.text('I’ve watched more'));
  await t.pumpAndSettle();
  expect(find.text('Watched a few more?'), findsOneWidget);
  expect(find.text('5 episodes to log'), findsOneWidget);
  expect(find.text('Not recorded'), findsOneWidget);
  await t.ensureVisible(find.byKey(const ValueKey('choose-catch-up-episode')));
  await t.tap(find.byKey(const ValueKey('choose-catch-up-episode')));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(find.text('Season 2 · Episode 1'), 200,
      scrollable: find.descendant(
          of: find.byKey(const ValueKey('catch-up-episodes')),
          matching: find.byType(Scrollable)),
      maxScrolls: 20);
  await t.pumpAndSettle();
  await t.tap(find.text('Season 2 · Episode 1'));
  await t.pumpAndSettle();
  expect(find.text('S2 E1'), findsOneWidget);
  await t.ensureVisible(find.text('Log 5 episodes'));
  await t.pumpAndSettle();
  await t.tap(find.text('Log 5 episodes'));
  await t.pumpAndSettle();
  expect(service.writes, [3, 3, 4, 5, 6, 7]);
  expect(service.dates, everyElement(isNull));
  expect(find.text('Watched S2 E2'), findsOneWidget);
  expect(t.takeException(), isNull);
}
