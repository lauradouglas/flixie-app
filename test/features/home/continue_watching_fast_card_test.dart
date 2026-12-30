import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import '../../support/film_guidance_fixture.dart';
import 'continue_watching_summary_test.dart' show quickShow, CountingEpisodes;

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'ready TV appears before diary and opens catch-up lazily at $scale',
        (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth(), service = CountingEpisodes();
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
                      child: HomePersonalSection(
                          loading: true,
                          latestDiary: null,
                          continueWatching: const [quickShow],
                          onContinue: (_) {},
                          onLog: (_) {}))))));
      await t.pumpAndSettle();
      expect(find.text('The Newsroom'), findsOneWidget);
      expect(find.text('Season 1 · 2 of 6 watched'), findsOneWidget);
      expect(find.text('Watched S1 E3'), findsOneWidget);
      expect(service.reads, 0);
      await t.ensureVisible(find.byTooltip('Continue Watching options').first);
      await t.tap(find.byTooltip('Continue Watching options').first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('I’ve watched more'));
      await t.tap(find.text('I’ve watched more'));
      await t.pumpAndSettle();
      expect(service.reads, 1);
      expect(find.text('You’re up to'), findsOneWidget);
      expect(service.writes, isEmpty);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  for (final saved in ['released', 'missing', 'future']) {
    testWidgets(
        'cached $saved episode stays read-only without a catalogue read',
        (t) async {
      final data = quickShow.toJson();
      if (saved == 'missing') data.remove('quickProgress');
      if (saved == 'future') {
        data['quickProgress']['nextEpisode']['airDate'] = '2999-01-01';
      }
      final show = ContinueWatchingShow.fromJson(data).asCached();
      final auth = GuidanceAuth(), service = CountingEpisodes();
      addTearDown(auth.dispose);
      await t.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<HomeContinueWatchingDataService>.value(value: service),
          ],
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: HomePersonalSection(
                          loading: true,
                          latestDiary: null,
                          continueWatching: [show],
                          onContinue: (_) {},
                          onLog: (_) {}))))));
      await t.pumpAndSettle();
      expect(find.text('The Newsroom'), findsOneWidget);
      if (saved == 'released') {
        expect(find.text('Up next · S1 E3 (saved)'), findsOneWidget);
      } else {
        expect(find.text('Saved progress · awaiting refresh'), findsOneWidget);
        expect(find.textContaining('Up next'), findsNothing);
      }
      expect(find.textContaining('Watched S1'), findsNothing);
      expect(find.text('I’ve watched more'), findsNothing);
      expect(service.reads, 0);
      expect(service.writes, isEmpty);
    });
  }
}
