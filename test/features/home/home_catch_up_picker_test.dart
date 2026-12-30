import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_episode_fixture.dart';
import 'support/home_episode_quick_actions_journey.dart' show cue;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(834, 1194)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('bounded 100-episode chooser at $size and $scale', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final auth = GuidanceAuth(),
            service = HomeEpisodeServiceFixture()
              ..show = episodeFixture(count: 105);
        addTearDown(auth.dispose);
        await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: MaterialApp(
                theme: AppTheme.darkTheme,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!),
                home: Scaffold(
                    body: SingleChildScrollView(
                        child: HomeContinueWatchingCue(
                            show: cue, service: service, onOpen: () {}))))));
        await t.pumpAndSettle();
        final cardFinder = find.byKey(const ValueKey('continue-card-15621'));
        expect(
            find.descendant(
                of: cardFinder,
                matching: find.byTooltip('Continue Watching options')),
            findsOneWidget);
        expect(t.getSize(cardFinder).width, lessThanOrEqualTo(size.width));
        await t
            .ensureVisible(find.byTooltip('Continue Watching options').first);
        await t.tap(find.byTooltip('Continue Watching options').first);
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('I’ve watched more'));
        await t.tap(find.text('I’ve watched more'));
        await t.pumpAndSettle();
        expect(find.byType(DropdownButtonFormField<int>), findsNothing);
        await t.ensureVisible(
            find.byKey(const ValueKey('choose-catch-up-episode')));
        await t.tap(find.byKey(const ValueKey('choose-catch-up-episode')));
        await t.pumpAndSettle();
        final list = find.byKey(const ValueKey('catch-up-episodes'));
        final bounds = t.getRect(list);
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.bottom, lessThanOrEqualTo(size.height));
        await t.scrollUntilVisible(find.text('Season 2 · Episode 96'), 500,
            scrollable:
                find.descendant(of: list, matching: find.byType(Scrollable)),
            maxScrolls: 50);
        await t.tap(find.text('Season 2 · Episode 96'));
        await t.pumpAndSettle();
        expect(find.text('S2 E96'), findsOneWidget);
        expect(service.writes, isEmpty);
        await t.ensureVisible(find.text('Next 3'));
        await t.tap(find.text('Next 3'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Today'));
        await t.tap(find.text('Today'));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Log 3 episodes'));
        await t.tap(find.text('Log 3 episodes'));
        await t.pumpAndSettle();
        expect(service.writes, [3, 4, 5]);
        expect(service.dates, everyElement(isNotNull));
        expect(t.takeException(), isNull);
      });
    }
  }
}
