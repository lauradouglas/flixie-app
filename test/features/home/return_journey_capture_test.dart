// Run with `flutter test test/features/home/return_journey_capture_test.dart` for review images.
// Uses genuine widgets and bundled fonts, with fictional account data only.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../support/film_guidance_fixture.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    for (final family in ['Roboto', '.SF Pro Display']) {
      final font = File(family == 'Roboto'
          ? '/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf'
          : '/System/Library/Fonts/SFNS.ttf');
      if (font.existsSync()) {
        await (FontLoader(family)
              ..addFont(
                  Future.value(ByteData.sublistView(font.readAsBytesSync()))))
            .load();
      }
    }
    final georgia = File('/System/Library/Fonts/Supplemental/Georgia.ttf');
    if (georgia.existsSync()) {
      await (FontLoader('Georgia')
            ..addFont(
                Future.value(ByteData.sublistView(georgia.readAsBytesSync()))))
          .load();
    }
  });
  for (final scene in ['save', 'log', 'home-diary', 'home-saved']) {
    testWidgets('capture $scene', (t) async {
      SharedPreferences.setMockInitialValues({});
      AccountGuidanceStore.resetSession();
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth();
      final soon = WatchSoonController(service: GuidanceSoonService())
        ..syncUser(auth.dbUser!.id, 0);
      final entry = MovieWatchEntry(
          id: 'fictional-entry',
          userId: auth.dbUser!.id,
          movieId: 348,
          movie: guideAlien,
          removed: false,
          watchedAt: '2026-04-03',
          rating: 8,
          notes: 'Still holds up. A film night worth remembering.');
      final key = GlobalKey();
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
                backgroundColor: context.colors.background,
                appBar: AppBar(title: const FlixieWordmark(fontSize: 29)),
                body: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      const Padding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Text('Good evening, Casey',
                              style: TextStyle(
                                  fontSize: 23, fontWeight: FontWeight.w700))),
                      if (scene == 'save' || scene == 'log')
                        TextButton(
                            onPressed: () => scene == 'save'
                                ? showWatchlistSaveFeedback(context,
                                    owner: auth.dbUser!.id,
                                    movie: guideAlien,
                                    isCurrent: () => true)
                                : showWatchLogFeedback(context,
                                    entry: entry, isCurrent: () => true),
                            child: const Text('Show confirmation')),
                      HomePersonalSection(
                          latestDiary: scene == 'home-diary' ? entry : null,
                          onLog: (_) {}),
                      FindTonightsFilmSection(onPick: () {}),
                      const HomeSavedFilmRail(),
                    ]))))
      ]);
      await t.pumpWidget(RepaintBoundary(
          key: key,
          child: guidanceApp(auth: auth, router: router, soon: soon)));
      await t.pumpAndSettle();
      if (scene == 'save' || scene == 'log') {
        await t.runAsync(() => precacheImage(
            const AssetImage('assets/splash/pip/ticket.png'),
            key.currentContext!));
        await t.tap(find.text('Show confirmation'));
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        final file = File('output/ui/return-journey/$scene.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes);
        image.dispose();
      });
      await t.pumpWidget(const SizedBox());
      router.dispose();
      soon.dispose();
      auth.dispose();
    });
  }
}
