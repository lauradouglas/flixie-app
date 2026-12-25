import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/whats_new/models/app_update.dart';
import 'package:flixie_app/features/whats_new/presentation/widgets/whats_new_prompt.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> open(WidgetTester t,
    {Size size = const Size(390, 844), double scale = 1}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(MaterialApp(
      theme: scale == 1 ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: scale > 1),
          child: child!),
      home: Builder(
          builder: (context) => Scaffold(
              body: Center(
                  child: TextButton(
                      onPressed: () => showUpdate(context, appUpdates.first),
                      child: const Text('Open')))))));
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label);
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });

  testWidgets(
      'the written guide waits for a choice and can be read again mid-trailer',
      (t) async {
    await open(t);
    final instructions = find.textContaining(
        'Mark watched up to… above the episode list',
        findRichText: true);
    expect(instructions, findsOneWidget);
    expect(find.textContaining('Tap Undo', findRichText: true), findsOneWidget);
    await t.pump(const Duration(seconds: 20));
    expect(instructions, findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    await tap(t, 'Watch trailer · 15s');
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Back to guide'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 20));
    expect(instructions, findsOneWidget);
    expect(find.byType(Slider), findsNothing);
    await tap(t, 'Try it yourself');
    expect(find.text('Practice · 1 of 4'), findsOneWidget);
  });

  testWidgets(
      'large type keeps the trailer targets and playback controls visible',
      (t) async {
    await open(t, size: const Size(320, 568), scale: 2);
    await tap(t, 'Watch trailer · 15s');
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Mark watched up to…').hitTestable(), findsOneWidget);
    expect(find.byType(Slider).hitTestable(), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 20));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(find.text('Mark watched up to…').hitTestable(), findsOneWidget);
    await t.tap(find.byTooltip('Resume'));
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    expect(find.text('Mark 14 episodes watched').hitTestable(), findsOneWidget);
    await t.tap(find.text('Let me try'));
    await t.pumpAndSettle();
    expect(find.byType(Slider), findsNothing);
  });

  testWidgets('seek while paused, rewind and take over the selected sample',
      (t) async {
    await open(t);
    await tap(t, 'Watch trailer · 15s');
    await t.tap(find.byTooltip('Pause'));
    await t.pumpAndSettle();
    Future<void> seek(double fraction) async {
      final bar = t.getRect(find.byType(Slider));
      await t.tapAt(Offset(bar.left + bar.width * fraction, bar.center.dy));
      await t.pumpAndSettle();
    }

    await seek(.8);
    expect(find.text('Mark 14 episodes watched'), findsOneWidget);
    await seek(.33);
    expect(find.text('Find the double tick'), findsOneWidget);
    await t.pump(const Duration(seconds: 20));
    expect(find.byTooltip('Resume'), findsOneWidget);
    await seek(.8);
    await tap(t, 'Let me try');
    expect(find.byType(Slider), findsNothing);
    await tap(t, '6');
    await tap(t, 'Mark 15 episodes watched');
    expect(find.text('Up next · S2 E7'), findsOneWidget);
  });

  testWidgets(
      'trailer pauses, resumes, offers takeover, replays and cancels on dismissal',
      (t) async {
    await open(t);
    await tap(t, 'Watch trailer · 15s');
    final back = t.getCenter(find.byTooltip('Back to guide'));
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Find the double tick'), findsOneWidget);
    expect(t.getCenter(find.byTooltip('Back to guide')), back);
    await t.tap(find.byTooltip('Pause'));
    await t.pump(const Duration(seconds: 20));
    expect(find.text('Find the double tick'), findsOneWidget);
    await t.tap(find.byTooltip('Resume'));
    await t.pump(const Duration(seconds: 4));
    expect(find.text('Last episode watched'), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Mark 14 episodes watched'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Up next · S2 E6'), findsOneWidget);
    await tap(t, 'Replay trailer');
    await tap(t, 'Let me try');
    await t.pump(const Duration(seconds: 20));
    expect(find.text('Practice · 1 of 4'), findsOneWidget);
    await t.tap(find.byTooltip('Previous step'));
    await t.pumpAndSettle();
    await tap(t, 'Watch trailer · 15s');
    await t.tap(find.byType(CloseButton));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 16));
    expect(find.text('Trailer complete'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'the sample keeps ticks in both seasons and recalculates a changed range',
      (t) async {
    await open(t);
    await tap(t, 'Try it yourself');
    await tap(t, 'Episodes');
    for (final season in ['Season 1', 'Season 2']) {
      await tap(t, season);
      await t.tap(find.byType(Checkbox));
      await t.pumpAndSettle();
    }
    await tap(t, 'Mark watched up to…');
    await tap(t, '5');
    expect(
        find.textContaining('2 episodes are already marked.'), findsOneWidget);
    expect(find.text('Mark 12 episodes watched'), findsOneWidget);
    await t.tap(find.byType(DropdownButton<int>));
    await t.pumpAndSettle();
    await t.tap(find.text('1').last);
    await t.pumpAndSettle();
    expect(find.text('Choose an episode'), findsOneWidget);
    await tap(t, '9');
    expect(find.text('Up next · S2 E1'), findsOneWidget);
    await tap(t, 'Mark 8 episodes watched');
    await tap(t, 'Undo');
    expect(find.text('1 of 9'), findsOneWidget);
    expect(find.text('1 of 10'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(390, 844), 1.0),
    (const Size(844, 390), 1.5),
    (const Size(834, 1194), 1.0),
  ]) {
    testWidgets('practice preserves individual ticks on Undo at $size x$scale',
        (t) async {
      await open(t, size: size, scale: scale);
      await tap(t, 'Try it yourself');
      await tap(t, 'Episodes');
      await t.ensureVisible(find.byType(Checkbox));
      await t.pumpAndSettle();
      await t.tap(find.byType(Checkbox));
      await t.pumpAndSettle();
      expect(find.text('Episode 5 watched'), findsOneWidget);
      await tap(t, 'Mark watched up to…');
      await tap(t, '5');
      expect(
          find.text('Season 1 and episodes 1–5 of season 2'), findsOneWidget);
      await tap(t, 'Mark 13 episodes watched');
      expect(find.text('5 of 10'), findsOneWidget);
      expect(find.text('9 of 9'), findsOneWidget);
      await tap(t, 'Undo');
      expect(find.text('1 of 10'), findsOneWidget);
      expect(find.text('0 of 9'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
