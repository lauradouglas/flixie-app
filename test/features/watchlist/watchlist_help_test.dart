import '../../support/watchlist_controls.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/settings/presentation/widgets/watch_providers_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/pages/watchlist_screen.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/filter_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_help_sheet.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/tonight_filters_panel.dart';

import '../../watchlist_screen_states_test.dart' show ScreenAuth, handle;
import '../../support/watchlist_opportunity_fixture.dart';

class _SwitchingAuth extends ScreenAuth {
  String owner = 'viewer';

  @override
  User get dbUser => super.dbUser.copyWith(id: owner);
}

void main() {
  setUpAll(() async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  Future<void> pumpWatchlist(WidgetTester tester, ScreenAuth auth) async {
    final client = MockClient((request) async =>
        watchlistOpportunityFixtureResponse(request) ?? handle(request));
    ApiClient.useClientForTesting(client);
    addTearDown(() => ApiClient.useClientForTesting(null));
    addTearDown(client.close);
    addTearDown(auth.dispose);
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child:
          MaterialApp(theme: AppTheme.darkTheme, home: const WatchlistScreen()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('help opens, dismisses and replays without changing the library',
      (tester) async {
    final auth = ScreenAuth();
    await pumpWatchlist(tester, auth);
    expect(find.byType(WatchlistHelpSheet), findsNothing);
    for (var attempt = 0; attempt < 2; attempt++) {
      await watchlistOption(tester, 'Watchlist guide');
      await tester.pumpAndSettle();
      expect(find.text('Your next watch is already here.'), findsOneWidget);
      expect(find.text('Find what’s on your services'), findsOneWidget);
      await tester.tap(find.byTooltip('Close watchlist guide'));
      await tester.pumpAndSettle();
      expect(find.byType(WatchlistHelpSheet), findsNothing);
    }
    expect(auth.dbUser.movieWatchlist, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('services action filters existing titles using included offers',
      (tester) async {
    final auth = ScreenAuth();
    await pumpWatchlist(tester, auth);
    await watchlistOption(tester, 'Watchlist guide');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Show my services').first);
    await tester.tap(find.text('Show my services').first);
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistHelpSheet), findsNothing);
    expect(find.byType(WatchProvidersSheet), findsNothing);
    final filters =
        tester.widget<TonightFiltersPanel>(find.byType(TonightFiltersPanel));
    expect(filters.servicesOnly, isTrue);
    expect(filters.selectedProviders, {1});
    expect(filters.rentals, isFalse);
    await tester.scrollUntilVisible(
        find.text('A title with an included offer'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('A rental on the same service'), findsNothing);
    expect(auth.dbUser.movieWatchlist, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'guide opens the real provider selector without popping Watchlist',
      (tester) async {
    final auth = ScreenAuth()..services = {};
    await pumpWatchlist(tester, auth);
    await watchlistOption(tester, 'Watchlist guide');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add my services').first);
    await tester.tap(find.text('Add my services').first);
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistHelpSheet), findsNothing);
    expect(find.byType(WatchProvidersSheet), findsOneWidget);
    expect(find.byType(WatchlistScreen, skipOffstage: false), findsOneWidget);
    // Close the selector without saving. Opening help must not change settings.
    Navigator.of(tester.element(find.byType(WatchProvidersSheet))).pop();
    await tester.pumpAndSettle();
    expect(auth.services, isEmpty);
    expect(find.byTooltip('Watchlist options'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guide filter action opens the existing filter sheet',
      (tester) async {
    await pumpWatchlist(tester, ScreenAuth());
    await watchlistOption(tester, 'Watchlist guide');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Try the filters'));
    await tester.tap(find.text('Try the filters'));
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistHelpSheet), findsNothing);
    expect(find.byType(WatchlistFilterSheet), findsOneWidget);
    expect(find.text('Show 3 titles'), findsOneWidget);
    await chooseWatchlistFilter(tester, 'Up to 90 min');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 0 titles'));
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistFilterSheet), findsNothing);
    final panel =
        tester.widget<TonightFiltersPanel>(find.byType(TonightFiltersPanel));
    expect(panel.minutes, 90);
    expect(panel.count, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a guide action cannot carry into another account',
      (tester) async {
    final auth = _SwitchingAuth();
    await pumpWatchlist(tester, auth);
    await watchlistOption(tester, 'Watchlist guide');
    await tester.pumpAndSettle();
    auth.owner = 'other-fictional-viewer';
    auth.notifyListeners();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Show my services').first);
    await tester.tap(find.text('Show my services').first);
    await tester.pumpAndSettle();
    expect(find.byType(WatchlistHelpSheet), findsNothing);
    expect(find.byType(WatchProvidersSheet), findsNothing);
    expect(
        tester
            .widget<TonightFiltersPanel>(find.byType(TonightFiltersPanel))
            .servicesOnly,
        isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final spec in [
    (name: 'small-phone', size: const Size(320, 568), scale: 1.0, light: false),
    (name: 'phone', size: const Size(390, 844), scale: 1.0, light: false),
    (name: 'large-phone', size: const Size(430, 932), scale: 1.0, light: false),
    (name: 'large-text', size: const Size(320, 568), scale: 2.0, light: false),
    (name: 'landscape', size: const Size(844, 390), scale: 2.0, light: false),
    (name: 'tablet', size: const Size(834, 1194), scale: 1.0, light: false),
    (name: 'light', size: const Size(390, 844), scale: 1.0, light: true),
  ]) {
    testWidgets('guide stays scrollable and usable on ${spec.name}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = spec.size;
      tester.platformDispatcher.textScaleFactorTestValue = spec.scale;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final captureKey = GlobalKey();
      WatchlistHelpAction? result;
      await tester.pumpWidget(RepaintBoundary(
        key: captureKey,
        child: MaterialApp(
          theme: spec.light ? AppTheme.lightTheme : AppTheme.darkTheme,
          home: Scaffold(
            appBar: AppBar(title: const Text('Watchlist')),
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () async => result =
                          await showWatchlistHelpSheet(context,
                              hasSavedTitles: true, hasServices: false),
                      child: const Text('Open guide'),
                    )),
          ),
        ),
      ));
      await tester.tap(find.text('Open guide'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final sheetRect = tester.getRect(find.byType(WatchlistHelpSheet));
      expect(sheetRect.left, greaterThanOrEqualTo(0));
      expect(sheetRect.right, lessThanOrEqualTo(spec.size.width));
      if (Platform.environment['WATCHLIST_HELP_CAPTURE'] == '1') {
        final boundary = captureKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('output/watchlist-help/${spec.name}.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(data!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.ensureVisible(find.text('More ways to narrow it down'));
      await tester.tap(find.text('More ways to narrow it down'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Back to everything'));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Explore my watchlist'));
      await tester.tap(find.text('Explore my watchlist'));
      await tester.pumpAndSettle();
      expect(result, isNull);
      expect(find.byType(WatchlistHelpSheet), findsNothing);
    });
  }

  testWidgets('empty guide leads to saving rather than promising matches',
      (tester) async {
    WatchlistHelpAction? result;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () async => result =
                        await showWatchlistHelpSheet(context,
                            hasSavedTitles: false, hasServices: false),
                    child: const Text('Open guide'),
                  ))),
    ));
    await tester.tap(find.text('Open guide'));
    await tester.pumpAndSettle();
    expect(find.text('Start with something you want to see.'), findsOneWidget);
    expect(find.text('Try the filters'), findsNothing);
    await tester.ensureVisible(find.text('Add a film'));
    await tester.tap(find.text('Add a film'));
    await tester.pumpAndSettle();
    expect(result, WatchlistHelpAction.addFilm);
    expect(tester.takeException(), isNull);
  });
}
