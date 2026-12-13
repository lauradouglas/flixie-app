import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/data/milestone_badge_service.dart';
import 'package:flixie_app/features/profile/models/milestone_badge.dart';
import 'package:flixie_app/features/profile/presentation/widgets/film_milestone_badge.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_milestone_badges.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../sharing/fixture.dart';

class BadgeAuth extends ShareAuth {
  @override
  int get activityVersion => 0;
}

class VisibleBadgesFixture extends MilestoneBadgeService {
  const VisibleBadgesFixture(this.tiers);
  final List<MilestoneBadge> tiers;

  @override
  Future<List<MilestoneBadge>> load(String userId) async => [
        for (final (index, badge) in tiers.indexed)
          MilestoneBadge(
              id: badge.id,
              target: badge.target,
              metal: badge.metal,
              label: badge.label,
              earned: true,
              displayOrder: index)
      ];
}

void main() {
  testWidgets('film coins match identity badge slots and share the same row',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(430, 932);
    addTearDown(t.view.reset);
    final auth = BadgeAuth();
    addTearDown(auth.dispose);
    await _profile(t,
        auth: auth, tiers: MilestoneBadge.examples.take(3).toList());
    final chips = t.widgetList<RawChip>(find.byType(RawChip)).toList();
    expect(chips.length, 7);
    final rects = [
      for (var i = 0; i < chips.length; i++)
        t.getRect(find.byType(RawChip).at(i))
    ];
    for (final rect in rects) {
      expect(rect.size, rects.first.size);
      expect(rect.center.dy, rects.first.center.dy);
      expect(rect.width, greaterThanOrEqualTo(44));
      expect(rect.height, greaterThanOrEqualTo(44));
    }
    expect(t.getRect(find.text('Customise badges')).top,
        greaterThanOrEqualTo(rects.last.bottom));
    expect(t.takeException(), isNull);
  });

  for (final own in [true, false]) {
    for (final badge in MilestoneBadge.examples) {
      testWidgets(
          '${own ? 'own' : 'friend'} ${badge.id} explains its actual threshold',
          (t) async {
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final auth = BadgeAuth();
        addTearDown(auth.dispose);
        for (final scenario in [
          (size: const Size(320, 640), scale: 2.0),
          (size: const Size(430, 932), scale: 1.0),
          (size: const Size(834, 1194), scale: 1.0),
          (size: const Size(1194, 834), scale: 2.0),
        ]) {
          t.view.physicalSize = scenario.size;
          await _profile(t,
              auth: auth, tiers: [badge], own: own, scale: scenario.scale);
          expect(find.text('Customise badges'),
              own ? findsOneWidget : findsNothing);
          final trigger = find.byTooltip('${badge.label} watched');
          await t.tap(trigger);
          await t.pumpAndSettle();
          expect(find.text('${badge.label} watched'), findsOneWidget);
          final detail = find.textContaining(
              'Earned by logging at least ${badge.target} different films');
          await t.ensureVisible(detail);
          expect(detail, findsOneWidget);
          expect(t.widget<Text>(detail).data,
              contains('Rewatches of the same film count once'));
          final art = t
              .widgetList<FilmMilestoneBadge>(find.byType(FilmMilestoneBadge))
              .last;
          expect(art.badge.target, badge.target);
          expect(art.size, 72);
          await t.ensureVisible(find.text('Got it'));
          await t.tap(find.text('Got it'));
          await t.pumpAndSettle();
          expect(find.textContaining('Earned by logging'), findsNothing);
          expect(t.takeException(), isNull);
        }
      });
    }
  }

  testWidgets('an open explanation clears when the viewer changes', (t) async {
    final auth = BadgeAuth();
    addTearDown(auth.dispose);
    await _profile(t, auth: auth, tiers: [MilestoneBadge.examples.first]);
    await t.tap(find.byTooltip('50 films watched'));
    await t.pumpAndSettle();
    auth.change(null);
    await t.pumpAndSettle();
    expect(find.textContaining('Earned by logging'), findsNothing);
    expect(find.text('Your account has changed. Close this sheet to continue.'),
        findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

Future<void> _profile(WidgetTester t,
    {required ShareAuth auth,
    required List<MilestoneBadge> tiers,
    bool own = true,
    double scale = 1}) async {
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: ProfileMilestoneBadges(
                          userId: own ? auth.id! : 'fictional-friend',
                          editable: own,
                          identityBadges: const [
                            'OG_USER',
                            'EARLY_ADOPTER',
                            'FOUNDING_FILM_FRIEND',
                            'PEACH_USER'
                          ],
                          service: VisibleBadgesFixture(tiers))))))));
  await t.pumpAndSettle();
}
