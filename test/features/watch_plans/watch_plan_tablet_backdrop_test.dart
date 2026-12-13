import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/friend_plan/friend_watch_plan_flow.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/watch_plan_backdrop_page.dart';
import 'support/shared_viewing_fixture.dart';

Future<void> mountBackdrop(WidgetTester t, Size size, double scale,
    {bool backdrop = true, bool longNote = false, VoidCallback? onNew}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final request = sharedViewingFixture(backdrop: backdrop, confirmations: [
    {
      'id': 'mine',
      'userId': 'viewer',
      'watched': true,
      'rating': 8,
      'watchEntry': {
        'notes': longNote
            ? List.filled(60, 'A film night worth remembering.').join(' ')
            : null
      }
    },
  ]);
  await t.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(
          body: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: FriendWatchPlanFlow(
                request: request,
                myUserId: 'viewer',
                compact: false,
                scheduledLabel: '',
                onOpen: () {},
                onAccept: () {},
                onDecline: () {},
                onSuggestSchedule: () {},
                onRespondToProposal: (_, __) {},
                onConfirmWatched: () {},
                onNotThisTime: () {},
                onClosePlan: () {},
                onNewPlan: onNew ?? () {},
                onCancelPlan: () {},
                candidateChoiceDraft: const {},
                onToggleCandidateChoice: (_) {},
                onSaveCandidateChoices: () async => true,
                onAddCandidate: () {},
                onRemoveCandidate: (_) {},
                onSelectCandidate: (_) {},
                onChangeMovie: () {},
              )))));
  await t.pumpAndSettle();
}

void main() {
  for (final size in [
    const Size(320, 740),
    const Size(820, 1180),
    const Size(1180, 820),
    const Size(1024, 768)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          'artwork uses spare tablet height and actions still work at $size / $scale',
          (t) async {
        var newPlans = 0;
        await mountBackdrop(t, size, scale, onNew: () => newPlans++);
        final page = find.byType(WatchPlanBackdropPage);
        if (size.shortestSide >= 600) {
          expect(page, findsOneWidget);
          expect(
              t.getSize(page).height, greaterThanOrEqualTo(size.height - 24));
          final position =
              t.state<ScrollableState>(find.byType(Scrollable).first).position;
          if (position.maxScrollExtent < 1) {
            final header =
                find.byKey(const ValueKey('watch-plan-backdrop-header'));
            final poster =
                find.byKey(const ValueKey('watch-plan-movie-poster'));
            expect(t.getBottomRight(poster).dy,
                greaterThan(t.getBottomRight(header).dy - 100),
                reason: 'film details stay just above Shared viewing');
            final footer = find.text('Cancel plan');
            expect(t.getBottomRight(footer).dy, greaterThan(size.height - 90),
                reason:
                    'spare height belongs above the cards, not below the footer');
          }
        } else {
          expect(page, findsNothing,
              reason: 'phone layout keeps its natural header');
        }
        final action = find.text('Plan another film');
        await t.ensureVisible(action);
        await t.tap(action);
        await t.pumpAndSettle();
        expect(newPlans, 1);
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'long diary content scrolls without shrinking the header or losing actions',
      (t) async {
    await mountBackdrop(t, const Size(820, 1180), 2, longNote: true);
    final scroll =
        t.state<ScrollableState>(find.byType(Scrollable).first).position;
    expect(scroll.maxScrollExtent, greaterThan(0));
    final header = find.byKey(const ValueKey('watch-plan-backdrop-header'));
    expect(t.getSize(header).height, greaterThanOrEqualTo(160));
    await t.ensureVisible(find.text('Cancel plan'));
    expect(
        t
            .getRect(find.text('Cancel plan'))
            .overlaps(Offset.zero & const Size(820, 1180)),
        isTrue);
    expect(t.takeException(), isNull);
  });
  testWidgets('missing artwork retains the existing compact header', (t) async {
    await mountBackdrop(t, const Size(820, 1180), 1, backdrop: false);
    expect(find.byType(WatchPlanBackdropPage), findsNothing);
    expect(t.takeException(), isNull);
  });
}
