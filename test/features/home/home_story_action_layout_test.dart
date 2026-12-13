import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/home/presentation/models/home_activity_presentation.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_reaction_controls.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/activity_reaction.dart';
import 'support/home_activity_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final type in ActivityListType.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          '${type.value} keeps icon reactions left and content action right at $scale',
          (t) async {
        t.view.physicalSize = const Size(320, 568);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final item = activityFixture(type);
        var reacted = 0, opened = 0;
        await t.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: HomeCommunityPreview(
                            item: item,
                            onOpen: () => opened++,
                            onProfile: () {},
                            reactionControls: ActivityReactionControls(
                                reactions: const ActivityReactionSummary(
                                    counts: {'❤️': 3}),
                                busy: false,
                                onReact: (_) => reacted++,
                                onSelected: (_) {})))))));
        await t.pumpAndSettle();
        final footer = find.byKey(ValueKey('home-story-actions-${item.id}'));
        final react = find.byKey(const ValueKey('activity-react'));
        final label = find.text(HomeActivityPresentation(item).openLabel);
        final open = find
            .ancestor(
                of: label,
                matching: find.byWidgetPredicate((w) => w is TextButton))
            .first;
        expect(find.text('React'), findsNothing);
        expect(find.text('Love'), findsNothing);
        expect(t.widget<IconButton>(react).tooltip, 'React');
        expect(t.getRect(react).left, closeTo(t.getRect(footer).left, .1));
        expect(t.getRect(open).right, closeTo(t.getRect(footer).right, .1));
        expect(
            t.getRect(react).center.dy, closeTo(t.getRect(open).center.dy, .1),
            reason: 'Reaction picker and content link stay on the same row');
        expect(t.getSize(react).width, greaterThanOrEqualTo(44));
        expect(t.getSize(react).height, greaterThanOrEqualTo(44));
        expect(find.byType(Divider), findsNothing,
            reason: 'Home separates activity entries, not their action rows');
        await t.ensureVisible(react);
        await t.pumpAndSettle();
        await t.tap(react);
        await t.pumpAndSettle();
        expect(reacted, 1);
        await t.ensureVisible(open);
        await t.pumpAndSettle();
        await t.tap(open);
        await t.pumpAndSettle();
        expect(opened, 1);
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final size in [
    const Size(320, 568),
    const Size(430, 932),
    const Size(844, 390),
    const Size(834, 1194),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'many emotes scroll while the content link stays put at $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var comments = 0, opened = 0;
        final item = activityFixture(ActivityListType.movieReview);
        await t.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: HomeCommunityPreview(
                            item: item,
                            onOpen: () => opened++,
                            onProfile: () {},
                            commentCount: 17,
                            onComments: () => comments++,
                            reactionControls: ActivityReactionControls(
                                reactions: ActivityReactionSummary(counts: {
                                  for (final reaction
                                      in ActivityReaction.values)
                                    reaction.emoji: 99,
                                }),
                                busy: false,
                                onReact: (_) {},
                                onSelected: (_) {})))))));
        await t.pumpAndSettle();
        final react = find.byKey(const ValueKey('activity-react'));
        final strip = find.byKey(const ValueKey('home-story-reaction-strip'));
        final open = find.ancestor(
            of: find.text('Read review'),
            matching: find.byWidgetPredicate((w) => w is TextButton));
        await t.ensureVisible(strip);
        await t.pumpAndSettle();
        final initialOpen = t.getRect(open);
        expect(t.getRect(react).center.dy, closeTo(initialOpen.center.dy, .1));
        expect(t.getRect(strip).width, greaterThanOrEqualTo(44));
        final controls = t.getRect(find.byType(ActivityReactionControls));
        for (var i = 0; i < ActivityReaction.values.length; i++) {
          expect(t.getRect(find.text('99').at(i)).center.dy,
              closeTo(controls.center.dy, .1));
        }
        final comment = find.text('17 comments');
        await t.ensureVisible(comment);
        await t.pumpAndSettle();
        expect(t.getRect(open), initialOpen,
            reason: 'Browsing reactions never moves the content action');
        final button = find.ancestor(
            of: comment,
            matching: find.byWidgetPredicate((w) => w is TextButton));
        final visible = t.getRect(button).intersect(t.getRect(strip));
        expect(visible.width, greaterThanOrEqualTo(44));
        await t.tapAt(visible.center);
        await t.pumpAndSettle();
        expect(comments, 1);
        await t.tap(open);
        await t.pumpAndSettle();
        expect(opened, 1);
        expect(t.takeException(), isNull);
      });
    }
  }
}
