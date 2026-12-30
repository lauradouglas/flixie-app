import 'package:flixie_app/features/movies/presentation/widgets/person_detail/person_biography.dart';
import 'package:flixie_app/features/movies/presentation/widgets/person_detail/person_detail_hero.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/cast_navigation_fixture.dart';

/// Exercise the user's touch gesture and the actual adaptive Copy action.
Future<void> copyWord(WidgetTester tester, Finder text, String word,
    {Future<void> Function()? beforeCopy}) async {
  final widget = tester.widget<Text>(text);
  final value = widget.data ?? widget.textSpan!.toPlainText();
  final offset = value.indexOf(word);
  expect(offset, greaterThanOrEqualTo(0));
  final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: text, matching: find.byType(RichText)).first);
  final box = paragraph
      .getBoxesForSelection(
          TextSelection(baseOffset: offset, extentOffset: offset + word.length))
      .first;
  final context = tester.element(text);
  final safeTop = MediaQuery.paddingOf(context).top + 48;
  final center = paragraph.localToGlobal(box.toRect().center);
  final scrollable = Scrollable.maybeOf(context);
  if (center.dy < safeTop && scrollable != null) {
    final position = scrollable.position;
    position.jumpTo((position.pixels - (safeTop - center.dy))
        .clamp(position.minScrollExtent, position.maxScrollExtent));
    await tester.pumpAndSettle();
  }
  await tester.longPressAt(paragraph.localToGlobal(box.toRect().center));
  await tester.pumpAndSettle();
  expect(find.text('Copy'), findsOneWidget);
  await beforeCopy?.call();
  await tester.tap(find.text('Copy'));
  await tester.pumpAndSettle();
  final copied =
      await tester.runAsync(() => Clipboard.getData(Clipboard.kTextPlain));
  expect(copied?.text, word);
  expect(tester.takeException(), isNull);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    String? clipboard;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          clipboard = (call.arguments as Map)['text'] as String?;
          return null;
        case 'Clipboard.getData':
          return {'text': clipboard};
        case 'Clipboard.hasStrings':
          return {'value': clipboard?.isNotEmpty ?? false};
        default:
          return null;
      }
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 568), 2.0),
      (const Size(1024, 768), 2.0),
      (const Size(844, 390), 1.0),
    ]) {
      testWidgets('$platform copies person name and biography at $size/$scale',
          (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final fixture = CastNavigationFixture()..install();
        addTearDown(fixture.dispose);
        fixture.router.go('/people/42');
        await tester.pumpWidget(fixture.app(scale: scale));
        await tester.pumpAndSettle();
        final name = find.descendant(
            of: find.byType(PersonDetailHero),
            matching: find.text('Casey Fixture 42'));
        await copyWord(tester, name, 'Casey');

        final biography = find.byType(PersonBiography);
        await tester.scrollUntilVisible(biography, 250,
            scrollable: find.byType(Scrollable).first);
        await tester.ensureVisible(find.text('Read more'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Read more'));
        await tester.pumpAndSettle();
        expect(find.text('Show less'), findsOneWidget);
        final paragraph = find
            .descendant(
                of: biography,
                matching: find.byWidgetPredicate((widget) =>
                    widget is Text &&
                    widget.data?.startsWith('A fictional actor') == true))
            .last;
        await tester.ensureVisible(paragraph);
        await tester.pumpAndSettle();
        await copyWord(tester, paragraph, 'fictional');
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      });
    }

    for (final type in ['movies', 'shows']) {
      testWidgets(
          '$platform copies a $type title through the production router',
          (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        final fixture = CastNavigationFixture()..install();
        addTearDown(fixture.dispose);
        fixture.router.go('/$type/101');
        await tester.pumpWidget(fixture.app());
        await tester.pumpAndSettle();
        await copyWord(
            tester,
            find.text(type == 'movies' ? 'Alien' : 'Alien: Earth').first,
            'Alien');
        await tester.pumpWidget(const SizedBox.shrink());
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('$platform copies a tab heading and preserves input and Back',
        (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final fixture = CastNavigationFixture()..install();
      addTearDown(fixture.dispose);
      fixture.router.go('/search');
      await tester.pumpWidget(fixture.app());
      await tester.pumpAndSettle();
      await copyWord(tester, find.text('What are you looking for?'), 'What');
      await tester.enterText(find.byType(TextField).first, 'Alien');
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text,
          'Alien');
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      await copyWord(tester, find.text('Who worked together?'), 'Who');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text,
          'Alien');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
