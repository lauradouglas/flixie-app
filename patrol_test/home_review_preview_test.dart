import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../test/features/home/support/home_activity_fixture.dart';
import '../test/features/home/support/home_people_activity_journey.dart';

Future<void> _capture(WidgetTester tester) async {
  if (!const bool.fromEnvironment('CAPTURE_HOME_REVIEW_BODY')) return;
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final directory =
        Directory('${Directory.systemTemp.path}/home-review-preview');
    await directory.create(recursive: true);
    final done = File('${directory.path}/review-preview.done');
    if (await done.exists()) await done.delete();
    await File('${directory.path}/review-preview.ready').writeAsString('ready');
    for (var i = 0; i < 100; i++) {
      if (await done.exists()) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('Screenshot host did not capture the review preview');
  });
}

void main() {
  patrolTest(
      'review previews show three body lines with left-aligned title and score',
      ($) async {
    final tester = $.tester;
    final body =
        'The atmosphere stays with you. The performances and the quiet moments '
        'left me thinking long after the credits. ${List.filled(12, 'There is more to discuss in the full review.').join(' ')}';
    final item = activityFixture(ActivityListType.showReview, reviewBody: body);
    var opens = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            backgroundColor: FlixieColors.background,
            appBar: AppBar(title: const Text('Around Flixie')),
            body: SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: HomeCommunityPreview(
                        item: item,
                        onOpen: () => opens++,
                        onProfile: () {}))))));
    await tester.pumpAndSettle();
    final preview = find.byKey(ValueKey('home-story-review-body-${item.id}'));
    expect(tester.widget<Text>(preview).data, body);
    expect(tester.renderObject<RenderParagraph>(preview).didExceedMaxLines,
        isTrue);
    final left = tester.getTopLeft(preview).dx;
    expect(tester.getTopLeft(find.text('The Newsroom')).dx, closeTo(left, .01));
    expect(tester.getTopLeft(find.byIcon(Icons.star_rounded)).dx,
        closeTo(left, .01));
    await _capture(tester);
    await tester.ensureVisible(find.text('Read review'));
    await tester.tap(find.text('Read review'));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  patrolTest(
      'review actions retain spoiler reveal, reactions, comments and profiles',
      ($) => runHomePeopleActivityJourney($.tester));
}
