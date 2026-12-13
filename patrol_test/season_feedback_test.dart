import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_ratings_section.dart';
import '../test/features/home/support/home_season_completion_journey.dart';
import '../test/features/movies/season_ratings_saved_score_test.dart'
    show sharpObjects;
import '../test/support/season_ratings_journey.dart';

/// Optional host-controlled simulator captures of fictional fixture screens.
Future<void> captureStage(WidgetTester tester, String stage) async {
  if (!const bool.fromEnvironment('CAPTURE_SEASON_FEEDBACK')) return;
  // ignore: invalid_use_of_protected_member
  (tester.binding as LiveTestWidgetsFlutterBinding).setLabel('');
  if (stage == 'home-completed') {
    await tester.ensureVisible(find.text('You finished Season 1'));
  }
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final directory = Directory('${Directory.systemTemp.path}/season-feedback');
    await directory.create(recursive: true);
    final done = File('${directory.path}/$stage.done');
    if (await done.exists()) await done.delete();
    await File('${directory.path}/$stage.ready').writeAsString(stage);
    for (var i = 0; i < 100; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Screenshot host did not capture $stage');
  });
}

void main() {
  patrolTest(
      'Home completion retains a visible invitation after the show leaves',
      ($) => homeSeasonCompletionJourney($.tester,
          onStage: (stage) => captureStage($.tester, stage)));
  patrolTest('season saves retry and show the saved personal graph point',
      ($) => seasonRatingsJourney($.tester));
  patrolTest('one saved rating plots while the community average is pending',
      ($) async {
    final tester = $.tester;
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: Scaffold(
            backgroundColor: FlixieColors.background,
            appBar: AppBar(title: const Text('Sharp Objects')),
            body: SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SeasonRatingsSection(
                        data: sharpObjects(own: 9),
                        loading: false,
                        failed: false,
                        signedIn: true,
                        onRetry: () {},
                        onRate: (_) {}))))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
    expect(find.text('9.0 / 10'), findsOneWidget);
    await captureStage(tester, 'personal-score');
    await tester.tap(find.widgetWithText(FlixiePill, 'Community'));
    await tester.pumpAndSettle();
    expect(find.text('Score pending'), findsOneWidget);
    expect(find.text('Unrated'), findsNothing);
    expect(find.text('No community scores to show yet.'), findsOneWidget);
    await captureStage(tester, 'community-pending');
    await tester.tap(find.text('View your ratings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('season-point-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
