import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/models/season_rating_reminder.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_reminder_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import '../../support/season_rating_reminder_fixture.dart';
import '../../support/season_rating_reminder_journey.dart';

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
  testWidgets('Home reminder saves/retries a season and remembers Not now',
      seasonRatingReminderJourney);
  testWidgets('account switch removes its own season editor and private card',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final auth = ReminderAuth(),
        store =
            SeasonRatingReminderStore(scope: 'http://switch-fixture.invalid'),
        service = ReminderService();
    await store.observe(
        auth.dbUser!.id, reminderShow(complete: false), reminderShow(),
        isCurrent: () => true);
    await t.pumpWidget(reminderApp(auth, store, service));
    await t.pumpAndSettle();
    await t.tap(find.text('Rate Season 1'));
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsOneWidget);
    auth.select('fictional-season-jamie');
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsNothing);
    expect(find.byType(SeasonRatingReminderCard), findsNothing);
    expect(service.saves, isEmpty);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    store.dispose();
    auth.dispose();
  });
  for (final view in [
    ('phone', const Size(430, 932), 1.0),
    ('small-large-text', const Size(320, 568), 2.0),
    ('landscape', const Size(844, 390), 1.5),
    ('tablet', const Size(834, 1194), 1.3),
  ]) {
    testWidgets('season reminder stays readable and actionable at ${view.$1}',
        (t) async {
      t.view.physicalSize = view.$2;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      var rated = 0, dismissed = 0;
      final value =
          newlyCompletedSeason(reminderShow(complete: false), reminderShow())!;
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
              data: MediaQueryData(
                  size: view.$2, textScaler: TextScaler.linear(view.$3)),
              child: RepaintBoundary(
                  key: key,
                  child: Scaffold(
                      body: SafeArea(
                          child: SingleChildScrollView(
                              child: Align(
                                  alignment: Alignment.topCenter,
                                  child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 560),
                                      child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: SeasonRatingReminderCard(
                                              reminder: value,
                                              posterImage: const AssetImage(
                                                  'assets/images/welcome/severance.jpg'),
                                              onRate: () => rated++,
                                              onDismiss: () =>
                                                  dismissed++)))))))))));
      await t.runAsync(() => precacheImage(
          const AssetImage('assets/images/welcome/severance.jpg'),
          key.currentContext!));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final image = find.byType(Image);
      expect(t.getSize(image).aspectRatio, closeTo(2 / 3, .001));
      expect(t.widget<Image>(image).fit, BoxFit.contain);
      for (final label in ['Rate Season 1', 'Not now']) {
        await t.ensureVisible(find.text(label));
        await t.tap(find.text(label));
        await t.pump();
      }
      expect(rated, 1);
      expect(dismissed, 1);
      await t.ensureVisible(find.byTooltip('Dismiss season rating reminder'));
      await t.tap(find.byTooltip('Dismiss season rating reminder'));
      await t.pump();
      expect(dismissed, 2);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(SingleChildScrollView), const Offset(0, 1500));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file =
            File('build/verification/season-reminder-20261210/${view.$1}.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    });
  }
}
