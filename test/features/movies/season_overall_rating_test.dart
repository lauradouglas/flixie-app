import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/movies/data/overall_show_rating_service.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import '../../support/season_rating_reminder_fixture.dart';
import '../../support/season_rating_reminder_journey.dart';

Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label).first;
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
}

class _Fixture {
  final auth = ReminderAuth();
  final store =
      SeasonRatingReminderStore(scope: 'http://optional-overall.invalid');
  final seasons = ReminderService();
  final overall = ReminderOverallService();
  Future<void> open(WidgetTester t,
      {GlobalKey? capture, double scale = 1}) async {
    SharedPreferences.setMockInitialValues({});
    await store.observe(
        auth.dbUser!.id, reminderShow(complete: false), reminderShow(),
        isCurrent: () => true);
    await t.pumpWidget(RepaintBoundary(
        key: capture,
        child: reminderApp(auth, store, seasons,
            overallService: overall, scale: scale)));
    await t.pumpAndSettle();
    expect(overall.reads, 0);
    await tap(t, 'Rate Season 1');
    expect(overall.reads, 1);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    store.dispose();
    auth.dispose();
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  testWidgets(
      'overall can be rated alone without saving or retiring the season',
      (t) async {
    final f = _Fixture();
    f.overall.value = const OverallShowRating();
    await f.open(t);
    expect(find.text('Not rated yet'), findsOneWidget);
    await tap(t, 'Rate the show overall');
    await tap(t, '7');
    await tap(t, 'Save overall rating');
    expect(f.overall.saves.single, (95396, f.auth.dbUser!.id, 7, null));
    expect(f.seasons.saves, isEmpty);
    expect(await f.store.pending(f.auth.dbUser!.id), isNotNull);
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsNothing);
    expect(find.text('Rate Season 1'), findsOneWidget);
    await f.close(t);
  });
  testWidgets('unavailable overall read never blocks saving a season',
      (t) async {
    final f = _Fixture();
    f.overall.failLoad = true;
    await f.open(t);
    expect(find.text('Not rated yet'), findsNothing);
    expect(
        find.text(
            'Your overall rating couldn’t load. You can still rate this season.'),
        findsOneWidget);
    final slider = find.byType(Slider);
    await t.ensureVisible(slider);
    await t.drag(slider, const Offset(50, 0));
    await t.pump();
    final score = t.widget<Slider>(slider).value;
    await tap(t, 'Save season rating');
    expect(f.seasons.saves.single.$4, score);
    expect(f.overall.saves, isEmpty);
    await f.close(t);
  });
  testWidgets(
      'pending overall read stays unknown; Retry resolves genuine unrated state',
      (t) async {
    final f = _Fixture();
    f.overall.readGate = Completer<OverallShowRating>();
    await f.open(t);
    expect(find.text('Loading overall rating…'), findsOneWidget);
    expect(find.text('Not rated yet'), findsNothing);
    f.overall.readGate!.completeError(StateError('Fictional offline'));
    await t.pumpAndSettle();
    expect(find.text('Retry overall rating'), findsOneWidget);
    f.overall.readGate = null;
    f.overall.value = const OverallShowRating();
    await tap(t, 'Retry overall rating');
    expect(find.text('Not rated yet'), findsOneWidget);
    expect(f.seasons.saves, isEmpty);
    await f.close(t);
  });
  testWidgets(
      'overall draft is protected; Cancel preserves the separate season draft',
      (t) async {
    final f = _Fixture();
    await f.open(t);
    final slider = find.byType(Slider);
    await t.ensureVisible(slider);
    await t.drag(slider, const Offset(60, 0));
    await t.pump();
    final score = t.widget<Slider>(slider).value;
    await tap(t, 'Update overall rating');
    await tap(t, '9');
    await t.tap(find.byTooltip('Close'));
    await t.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tap(t, 'Keep editing');
    await tap(t, 'Cancel overall edit');
    expect(t.widget<Slider>(slider).value, score);
    expect(f.overall.saves, isEmpty);
    await tap(t, 'Save season rating');
    expect(f.seasons.saves.single.$4, score);
    expect(f.overall.saves, isEmpty);
    await f.close(t);
  });
  for (final operation in ['read', 'save']) {
    testWidgets('late overall $operation cannot cross an account change',
        (t) async {
      final f = _Fixture();
      if (operation == 'read') {
        f.overall.readGate = Completer<OverallShowRating>();
      }
      await f.open(t);
      if (operation == 'save') {
        await tap(t, 'Update overall rating');
        await tap(t, '9');
        f.overall.saveGate = Completer<void>();
        await tap(t, 'Save overall rating');
      }
      f.auth.select('fictional-season-jamie');
      await t.pumpAndSettle();
      expect(find.byType(SeasonRatingSheet), findsNothing);
      if (operation == 'read') {
        f.overall.readGate!.complete(const OverallShowRating(score: 8));
      } else {
        f.overall.saveGate!.complete();
      }
      await t.pumpAndSettle();
      expect(f.seasons.saves, isEmpty);
      expect(
          f.overall.saves.every((save) => save.$2 == 'fictional-season-casey'),
          isTrue);
      expect(f.auth.changes, 0);
      expect(t.takeException(), isNull);
      await f.close(t);
    });
  }
  for (final view in [
    ('phone', const Size(430, 932), 1.0),
    ('small-large-text', const Size(320, 568), 2.0),
    ('landscape', const Size(844, 390), 1.5),
    ('tablet', const Size(834, 1194), 1.3),
  ]) {
    testWidgets('optional overall editor scrolls and saves at ${view.$1}',
        (t) async {
      t.view.physicalSize = view.$2;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final f = _Fixture();
      final capture = GlobalKey();
      await f.open(t, capture: capture, scale: view.$3);
      await tap(t, 'Update overall rating');
      await tap(t, '9');
      await t.ensureVisible(find.text('Save overall rating'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final boundary = capture.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('build/verification/season-overall-20261210/${view.$1}.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tap(t, 'Save overall rating');
      expect(f.overall.saves.single.$3, 9);
      expect(f.seasons.saves, isEmpty);
      expect(t.takeException(), isNull);
      await f.close(t);
    });
  }
}
