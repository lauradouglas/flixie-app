import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/authentication/presentation/widgets/signup_purpose_choices.dart';
import 'package:flixie_app/features/discovery/presentation/pages/discovery_screen.dart';
import 'package:flixie_app/features/guides/models/walkthrough.dart';
import 'package:flixie_app/features/guides/presentation/widgets/guide_intro.dart';
import 'package:flixie_app/features/guides/presentation/widgets/how_to_guides.dart';
import 'package:flixie_app/features/settings/presentation/pages/help_support_screen.dart';
import 'package:flixie_app/features/whats_new/data/whats_new_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/context_sheet_capture.dart';
import '../authentication/signup_journey_test.dart'
    show JourneyAuth, JourneyData, pumpJourney;

void viewport(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

Future<void> tap(WidgetTester t, Finder item) async {
  await t.ensureVisible(item);
  await t.pumpAndSettle();
  await t.tap(item);
  await t.pumpAndSettle();
}

Future<void> label(WidgetTester t, String name) => tap(t, find.text(name));
Finder item(Walkthrough guide) => find.byKey(ValueKey(guide));

Future<void> open(WidgetTester t, Walkthrough guide) async {
  await tap(t, item(guide));
  expect(t.widget<GuideIntro>(find.byType(GuideIntro)).guide, guide);
  expect(find.byType(Slider), findsNothing);
}

Future<void> help(WidgetTester t,
    {Size size = const Size(390, 844), double scale = 1}) async {
  viewport(t, size);
  await t.pumpWidget(MaterialApp(
      theme: scale == 1 ? AppTheme.darkTheme : AppTheme.lightTheme,
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: const HelpSupportScreen()));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(loadSheetFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'signup jumps to all guides, practice leaves account and setup untouched',
      (t) async {
    viewport(t, const Size(390, 844));
    final auth = JourneyAuth(), data = JourneyData();
    final router = await pumpJourney(t, 'home', data, auth);
    addTearDown(router.dispose);
    await t.pumpAndSettle();
    await t.tap(find.text('Guides'));
    await t.pumpAndSettle();
    expect(item(Walkthrough.rateAndLog).hitTestable(), findsOneWidget);
    for (final guide in Walkthrough.values) {
      expect(item(guide), findsOneWidget);
    }
    await open(t, Walkthrough.rateAndLog);
    for (final s in [
      'Try it yourself',
      'Rate & log',
      'Date unsure',
      '8',
      'Save watch'
    ]) {
      await label(t, s);
    }
    expect(find.text('Date unsure · 8/10'), findsOneWidget);
    await tap(t, find.byType(CloseButton));
    expect(data.logs, isEmpty);
    expect(data.ratings, 0);
    expect(auth.finishes, 0);
    expect(
        t
            .widget<SignupPurposeChoices>(find.byType(SignupPurposeChoices))
            .logComplete,
        isFalse);
    await label(t, 'I’ll explore now');
    expect(auth.finishes, 1);
  });

  testWidgets(
      'Explore guides are optional and independent of update eligibility',
      (t) async {
    final store = WhatsNewStore(await SharedPreferences.getInstance(),
        existingInstall: true);
    final pending = store.pending;
    expect(pending, isNotNull);
    await t.pumpWidget(Provider.value(
        value: store,
        child: MaterialApp(
            theme: AppTheme.darkTheme, home: const DiscoveryScreen())));
    expect(find.byType(HowToGuides), findsNothing);
    await label(t, 'How-to guides');
    await open(t, Walkthrough.episodeCatchUp);
    expect(find.text('Through S2 E5 · 14 episodes'), findsOneWidget);
    await tap(t, find.byType(CloseButton));
    expect(store.pending, pending);
  });

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.5),
    (const Size(820, 1120), 1.0)
  ]) {
    testWidgets('Help can play and close all six guides at $size x$scale',
        (t) async {
      await help(t, size: size, scale: scale);
      expect(Walkthrough.values, hasLength(6));
      for (final guide in Walkthrough.values) {
        expect(guide.steps, hasLength(4));
        await open(t, guide);
        await label(t, 'Watch trailer · 15s');
        for (final seconds in [3, 4, 3, 5]) {
          await t.pump(Duration(seconds: seconds));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: guide.name);
        }
        expect(find.text('Trailer complete'), findsOneWidget);
        expect(find.text('Replay trailer'), findsOneWidget);
        await tap(t, find.byType(CloseButton));
      }
    });
  }

  testWidgets('a rewatch keeps its earlier score and allows an unrated entry',
      (t) async {
    await help(t);
    await open(t, Walkthrough.rewatch);
    for (final s in [
      'Try it yourself',
      'Log again',
      'Yesterday',
      'Skip rating',
      'Save watch'
    ]) {
      await label(t, s);
    }
    expect(find.text('Yesterday · Unrated'), findsOneWidget);
    expect(find.text('12 June · 7/10'), findsOneWidget);
  });

  testWidgets('favourite practice follows the heart into Profile and Taste',
      (t) async {
    await help(t);
    await open(t, Walkthrough.addFavourite);
    for (final s in [
      'Try it yourself',
      'Favourite',
      'Profile',
      'Taste',
      'All (3)'
    ]) {
      await label(t, s);
    }
    expect(find.text('Alien is in your favourites'), findsOneWidget);
    await label(t, 'Try it yourself');
    expect(find.text('Give it a heart'), findsOneWidget);
  });

  testWidgets('take over ranking, change the order and replay a fresh example',
      (t) async {
    await help(t);
    await open(t, Walkthrough.rankFavourites);
    await label(t, 'Watch trailer · 15s');
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('Move Alien up'));
    expect(find.byType(Slider), findsNothing);
    await tap(t, find.byTooltip('Move Alien up'));
    await label(t, 'Save ranking');
    expect(find.text('1. Alien'), findsOneWidget);
    await label(t, 'Try it yourself');
    await label(t, 'Taste');
    await tap(t, find.byTooltip('Edit favourite films'));
    expect(t.getTopLeft(find.text('Alien')).dy,
        greaterThan(t.getTopLeft(find.text('Arrival')).dy));
  });

  testWidgets('dragging a handle saves a new first favourite', (t) async {
    await help(t);
    await open(t, Walkthrough.rankFavourites);
    await label(t, 'Try it yourself');
    await label(t, 'Taste');
    await tap(t, find.byTooltip('Edit favourite films'));
    final handles = find.byIcon(Icons.drag_handle_rounded);
    final start = t.getCenter(handles.last);
    final first = t.getCenter(handles.first);
    await t.timedDragFrom(start, first - start - const Offset(0, 16),
        const Duration(milliseconds: 680));
    await t.pumpAndSettle();
    await label(t, 'Save ranking');
    expect(find.text('1. Alien'), findsOneWidget);
  });

  testWidgets(
      'ranking trailer shows each move and lets the viewer save halfway',
      (t) async {
    await help(t);
    await open(t, Walkthrough.rankFavourites);
    await label(t, 'Watch trailer · 15s');
    await t.pump(const Duration(seconds: 9));
    expect(t.getCenter(find.text('Alien')).dy,
        greaterThan(t.getCenter(find.text('Arrival')).dy));
    expect(t.getCenter(find.text('Alien')).dy,
        lessThan(t.getCenter(find.text('Get Out')).dy));
    await t.tap(find.byTooltip('Move Alien up'));
    await t.pumpAndSettle();
    await label(t, 'Save ranking');
    expect(find.text('1. Alien'), findsOneWidget);
  });

  testWidgets(
      'filter practice updates the matches and includes rentals only on request',
      (t) async {
    await help(t);
    await open(t, Walkthrough.services);
    for (final s in [
      'Try it yourself',
      'Services',
      'Disney+',
      'Use for this search'
    ]) {
      await label(t, s);
    }
    expect(find.text('Included with Disney+ · Example'), findsOneWidget);
    expect(find.text('Get Out'), findsNothing);
    await tap(t, find.byTooltip('Previous step'));
    await label(t, 'Include paid rentals');
    await label(t, 'Use for this search');
    expect(find.text('Get Out'), findsOneWidget);
    await label(t, 'Pick one');
    expect(find.text('Tonight’s pick'), findsOneWidget);
  });
}
