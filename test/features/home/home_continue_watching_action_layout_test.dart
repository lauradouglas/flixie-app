import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/show.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_episode_fixture.dart';
import 'support/home_episode_quick_actions_journey.dart' show cue;

class LayoutEpisodeService extends HomeEpisodeServiceFixture {
  final Map<int, TvShow> _shows = {};
  TvShow _state(int showId) => _shows.putIfAbsent(
      showId,
      () => TvShow(
          id: showId,
          name: 'Fictional layout fixture',
          episodes: episodeFixture().episodes));
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int showId) async {
    await readGate?.future;
    return HomeEpisodeSnapshot(_state(showId), supportsQuickActions: true);
  }

  @override
  Future<String> log(String owner, int showId, int episodeId,
      {DateTime? watchedAt}) async {
    show = _state(showId);
    final revision =
        await super.log(owner, showId, episodeId, watchedAt: watchedAt);
    _shows[showId] = show;
    return revision;
  }
}

Widget continueActionLayoutApp(GuidanceAuth auth, LayoutEpisodeService service,
        {double scale = 1,
        bool light = false,
        ValueChanged<ContinueWatchingShow> onOpen = _ignoreOpen}) =>
    MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          Provider<HomeContinueWatchingDataService>.value(value: service),
        ],
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: ContinueWatchingCarousel(shows: const [
              cue,
              ContinueWatchingShow(
                  showId: 15622,
                  name: 'A show with a much longer title to wrap',
                  watchedEpisodes: 2,
                  totalEpisodes: 10,
                  completionPercent: 20),
            ], onTap: onOpen)))));

void _ignoreOpen(ContinueWatchingShow show) {}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  for (final spec in [
    (const Size(390, 844), 1.0, true),
    (const Size(430, 932), 1.0, true),
    (const Size(320, 568), 1.0, false),
    (const Size(320, 568), 2.0, false),
    (const Size(430, 932), 2.0, false),
    (const Size(844, 390), 1.0, true),
    (const Size(834, 1194), 2.0, false),
  ]) {
    for (final light in [false, true]) {
      testWidgets('actions and first-line menu align at $spec/light=$light',
          (t) async {
        t.view.physicalSize = spec.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final auth = GuidanceAuth(), service = LayoutEpisodeService();
        addTearDown(auth.dispose);
        await t.pumpWidget(continueActionLayoutApp(auth, service,
            scale: spec.$2, light: light));
        await t.pumpAndSettle();
        final next = find.byKey(const ValueKey('continue-next-15621'));
        final more = find.byKey(const ValueKey('continue-more-15621'));
        if (spec.$3) {
          expect(t.getRect(next).center.dy,
              closeTo(t.getRect(more).center.dy, .1));
          expect(t.getRect(next).right, lessThan(t.getRect(more).left));
        } else {
          expect(t.getRect(more).top, greaterThan(t.getRect(next).bottom));
        }
        expect(t.getSize(next).height, greaterThanOrEqualTo(48));
        expect(t.getSize(more).height, greaterThanOrEqualTo(48));
        final title = find.byKey(const ValueKey('continue-title-15621'));
        final summary = find.byKey(const ValueKey('continue-summary-15621'));
        final menu = find.byKey(const ValueKey('continue-options-15621'));
        expect(t.getRect(summary).top - t.getRect(title).bottom,
            inInclusiveRange(0, 8));
        final paragraph = t.renderObject<RenderParagraph>(title);
        final firstLetter = paragraph
            .getBoxesForSelection(
                const TextSelection(baseOffset: 0, extentOffset: 1))
            .first;
        final firstLineCenter =
            t.getRect(title).top + (firstLetter.top + firstLetter.bottom) / 2;
        final icon = find.descendant(of: menu, matching: find.byType(Icon));
        expect(t.getRect(icon).center.dy, closeTo(firstLineCenter, 2));
        expect(t.getSize(menu).height, greaterThanOrEqualTo(44));
        expect(t.getSize(menu).width, greaterThanOrEqualTo(44));
        expect(service.writes, isEmpty);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('inline actions stay in place and disabled while logging',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final auth = GuidanceAuth();
    final gate = Completer<void>();
    final service = LayoutEpisodeService()..writeGate = gate;
    addTearDown(auth.dispose);
    await t.pumpWidget(continueActionLayoutApp(auth, service));
    await t.pumpAndSettle();
    final next = find.byKey(const ValueKey('continue-next-15621'));
    final more = find.byKey(const ValueKey('continue-more-15621'));
    final beforeNext = t.getRect(next), beforeMore = t.getRect(more);
    await t.tap(next);
    await t.pump(const Duration(milliseconds: 250));
    expect(find.text('Saving…'), findsOneWidget);
    expect(
        find.descendant(
            of: next, matching: find.byType(CircularProgressIndicator)),
        findsOneWidget);
    expect(t.widget<FilledButton>(next).onPressed, isNull);
    expect(t.widget<ButtonStyleButton>(more).onPressed, isNull);
    expect(t.getRect(next), beforeNext);
    expect(t.getRect(more), beforeMore);
    await t.tap(next);
    expect(service.writes, [3]);
    gate.complete();
    await t.pumpAndSettle();
    expect(find.text('Up next · S1 E4'), findsOneWidget);
    expect(find.text('Up next · S1 E3'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final spec in [
    (const Size(320, 568), 2.0, false),
    (const Size(390, 844), 1.0, true),
    (const Size(844, 390), 2.0, false),
    (const Size(834, 1194), 2.0, true),
    (const Size(1194, 834), 1.0, false),
  ]) {
    testWidgets('quiet loading keeps episode management usable at $spec',
        (t) async {
      t.view.physicalSize = spec.$1;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final auth = GuidanceAuth();
      final gate = Completer<void>();
      final service = LayoutEpisodeService()..readGate = gate;
      final opened = <ContinueWatchingShow>[];
      addTearDown(auth.dispose);
      await t.pumpWidget(continueActionLayoutApp(auth, service,
          scale: spec.$2, light: spec.$3, onOpen: opened.add));
      await t.pump();
      expect(find.text('Checking progress…'), findsWidgets);
      expect(
          find.byWidgetPredicate((widget) =>
              widget is LinearProgressIndicator && widget.value == null),
          findsNothing);
      final manage = find.byKey(const ValueKey('continue-manage-15621'));
      expect(t.widget<TextButton>(manage).onPressed, isNotNull);
      expect(t.getSize(manage).height, greaterThanOrEqualTo(48));
      await t.ensureVisible(manage);
      await t.tap(manage);
      expect(opened.single.showId, 15621);
      expect(gate.isCompleted, false);
      expect(service.writes, isEmpty);
      gate.complete();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('continue-next-15621')), findsOneWidget);
      expect(find.text('Checking progress…'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
