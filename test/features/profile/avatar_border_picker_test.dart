import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/profile/models/avatar_border.dart';
import 'package:flixie_app/features/profile/presentation/widgets/avatar_border_picker.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';

void main() {
  testWidgets(
      'embedded border selection reports draft without its own save or title',
      (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: AvatarBorderPicker(
                    avatar: null,
                    name: 'Laura',
                    badges: const ['FOUNDER'],
                    save: (_) async {},
                    onSelected: (value) => selected = value)))));
    await tester.tap(find.text('No border'));
    await tester.pump();
    expect(selected, 'NONE');
    expect(find.text('Save border'), findsNothing);
    expect(find.text('Choose your border'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  test('preference changes the frame without granting or removing awards', () {
    expect(selectedAvatarBorder(['FOUNDER', 'EARLY_ADOPTER']), 'FOUNDER');
    expect(
        effectiveAvatarBorder(
            ['FOUNDER', 'EARLY_ADOPTER', 'FRAME:EARLY_ADOPTER']),
        ['EARLY_ADOPTER']);
    expect(effectiveAvatarBorder(['FOUNDER', 'FRAME:NONE']), isEmpty);
    expect(effectiveAvatarBorder(['FOUNDER', 'FRAME:VERIFIED']), ['FOUNDER']);
    expect(effectiveAvatarBorder(['FRAME:VERIFIED']), isEmpty);
    expect(
        effectiveAvatarBorder(
            ['FOUNDER', 'BORDER_CHRISTMAS_LIGHTS', 'FRAME:FOUNDER']),
        ['FOUNDER']);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('earned choices preview and save at text scale $scale',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? saved;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: SingleChildScrollView(
                      child: AvatarBorderPicker(
                          avatar: null,
                          name: 'Laura',
                          badges: const ['FOUNDER', 'EARLY_ADOPTER'],
                          save: (value) async {
                            saved = value;
                          }))))));
      expect(find.text('Verified'), findsNothing);
      expect(find.text('Lights & snow'), findsNothing);
      await tester.ensureVisible(find.text('Early adopter'));
      await tester.tap(find.text('Early adopter'));
      await tester.pump();
      final preview = tester
          .widget<ProfileAvatarView>(find.byType(ProfileAvatarView).first);
      expect(preview.profileBadges, contains('FRAME:EARLY_ADOPTER'));
      await tester.ensureVisible(find.text('Save border'));
      await tester.tap(find.text('Save border'));
      await tester.pumpAndSettle();
      expect(saved, 'EARLY_ADOPTER');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('failed save keeps selection and allows retry', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: AvatarBorderPicker(
                    avatar: null,
                    name: 'Laura',
                    badges: const ['FOUNDER'],
                    save: (_) async {
                      throw Exception('offline');
                    })))));
    await tester.tap(find.text('No border'));
    await tester.ensureVisible(find.text('Save border'));
    await tester.tap(find.text('Save border'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t save your border. Please try again.'),
        findsOneWidget);
    expect(
        tester
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView).first)
            .profileBadges,
        ['FRAME:NONE']);
  });
}
