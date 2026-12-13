import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import '../../../tool/reaction_group_preview.dart';

void main() {
  testWidgets('reel capture selects three viewers and respects the joke setup',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(440, 956);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.binding.setSurfaceSize(const Size(440, 956));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(prepareReactionGroupArtwork);
    final service = ReactionGroupService();
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        debugShowCheckedModeBanner: false,
        home: PickForUsScreen(userId: reactionViewerId, service: service)));
    Future<void> press(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await press('Have a laugh');
    await press('Continue');
    await press('Group');
    await press(reactionGroupName);
    expect(find.text('3 accepted members'), findsOneWidget);
    await press('2 hours');
    await press('Find our film');

    expect(service.selectedGroup, reactionGroupId);
    expect(service.selectedMinutes, 120);
    expect(service.selectedRewatches, isFalse);
    expect(service.selectedMood, 'laugh');
    expect(find.text('Pick together'), findsOneWidget);
    expect(find.text('Pick for me'), findsNothing);
    expect(find.textContaining('Just me'), findsNothing);
    expect(find.text('Your pick together'), findsOneWidget);
    expect(find.text('The Grand Budapest Hotel'), findsOneWidget);
    expect(find.text('2014 · 1h 39m'), findsOneWidget);
    expect(find.text('View everyone (3)'), findsOneWidget);
    for (final reason in [
      'Under your 2-hour limit',
      'A comedy for your Have a laugh mood',
      'New to all three of you',
    ]) {
      await tester.ensureVisible(find.text(reason));
      await tester.pumpAndSettle();
      expect(find.text(reason).hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
