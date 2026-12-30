import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_home_card.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watch_soon_section.dart';
import 'package:flixie_app/features/watchlist/presentation/widgets/watchlist_providers_inline.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../support/film_guidance_fixture.dart';

const _film = WatchlistMovieDetails(
    id: 634649, title: 'Spider-Man: No Way Home', releaseDate: '2021-12-15');

WatchProvider _offer(String name, String type, {int id = 1}) =>
    WatchProvider.fromJson({
      'id': id,
      'providerName': name,
      'availabilityType': type,
    });

Widget _availability(List<WatchProvider> offers,
        {Set<int> selected = const {1}}) =>
    WatchlistProvidersInline(
        providers: offers,
        userWatchProviderIds: selected,
        userWatchProviderMatchKeys: const {},
        isLoading: false,
        compact: true);

void main() {
  for (final light in [false, true]) {
    for (final size in [
      const Size(320, 568),
      const Size(430, 932),
      const Size(844, 390),
      const Size(834, 1194),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Classic split actions reflow at $size/$scale/light=$light',
            (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          var opens = 0, logs = 0, removes = 0;
          await tester.pumpWidget(MaterialApp(
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!),
              home: Scaffold(
                  body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: WatchSoonHomeCard(
                          movie: _film,
                          availability: _availability([
                            _offer('Amazon Prime Video', 'flatrate'),
                          ]),
                          onOpen: () => opens++,
                          onLog: () => logs++,
                          onRemove: () => removes++)))));
          await tester.pumpAndSettle();
          expect(find.text(_film.title), findsOneWidget);
          expect(find.text('Included with Amazon Prime Video'), findsOneWidget);
          final poster = find.byKey(const ValueKey('watch-soon-poster-634649'));
          expect(tester.getSize(poster), const Size(88, 132));
          await tester.tap(poster);
          expect(opens, 1);
          final more = find.byTooltip('Watch soon options for ${_film.title}');
          await tester.ensureVisible(more);
          await tester.tap(more);
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Watch options'));
          await tester.tap(find.text('Watch options'));
          await tester.pumpAndSettle();
          expect(opens, 2);
          await tester.ensureVisible(find.text('Log film'));
          await tester.tap(find.text('Log film'));
          expect(logs, 1);
          final menu = find.byTooltip('Watch soon options for ${_film.title}');
          await tester.ensureVisible(menu);
          await tester.tap(menu);
          await tester.pumpAndSettle();
          expect(removes, 0);
          expect(
              find.text('The film stays in your watchlist.'), findsOneWidget);
          await tester.ensureVisible(find.text('Remove from Watch soon'));
          await tester.tap(find.text('Remove from Watch soon'));
          await tester.pumpAndSettle();
          expect(removes, 1);
          expect(opens, 2);
          expect(logs, 1);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets(
      'pending removal disables the priority menu, keeping logging usable',
      (tester) async {
    var removes = 0, logs = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: WatchSoonHomeCard(
                movie: _film,
                busy: true,
                onOpen: () {},
                onRemove: () => removes++,
                onLog: () => logs++))));
    await tester.pump();
    await tester.tap(find.byTooltip('Watch soon options for ${_film.title}'));
    await tester.tap(find.text('Log film'));
    expect(removes, 0);
    expect(logs, 1);
    expect(find.text('Remove from Watch soon'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final spec in [
    ('flatrate', true, 'Included with Disney+'),
    ('flatrate', false, 'See where to watch'),
    ('rent', true, 'Rental options available'),
    ('buy', true, 'Available to buy'),
    ('ads', false, 'Free with ads on Disney+'),
    ('', true, 'See where to watch'),
  ]) {
    testWidgets('compact availability is truthful for ${spec.$1}/${spec.$2}',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
              body: _availability([_offer('Disney+', spec.$1)],
                  selected: spec.$2 ? {1} : {}))));
      await tester.pumpAndSettle();
      expect(find.text(spec.$3), findsOneWidget);
      await tester.tap(find.text(spec.$3));
      await tester.pumpAndSettle();
      expect(find.text('Where to watch'), findsOneWidget);
      expect(find.text('Disney+'), findsOneWidget);
      expect(find.byType(Divider), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'compact summary retains all provider offers and between-item dividers',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: _availability([
          _offer('Disney+', 'flatrate'),
          _offer('Apple TV', 'rent', id: 2),
          _offer('Amazon Video', 'buy', id: 3),
        ]))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Included with Disney+'));
    await tester.pumpAndSettle();
    expect(find.text('Disney+'), findsOneWidget);
    expect(find.text('Apple TV'), findsOneWidget);
    expect(find.text('Amazon Video'), findsOneWidget);
    expect(find.text('Included'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);
    expect(find.byType(Divider), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final switchAccount in [false, true]) {
    testWidgets(
        'priority menu preserves state on failure/account switch=$switchAccount',
        (tester) async {
      final auth = GuidanceAuth();
      final service = GuidanceSoonService()..rows = [guideAlien];
      final controller = WatchSoonController(service: service)
        ..syncUser(auth.dbUser!.id, 0);
      await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<WatchSoonController>.value(
                value: controller),
          ],
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                  body: SingleChildScrollView(
                      child: WatchSoonSection(home: true))))));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Watch soon options for Alien'));
      await tester.pumpAndSettle();
      if (switchAccount) {
        auth.select(guideUser('another-viewer'));
        controller.syncUser('another-viewer', 0);
        await tester.pumpAndSettle();
      } else {
        service.fail = true;
      }
      await tester.tap(find.text('Remove from Watch soon'));
      await tester.pumpAndSettle();
      expect(service.writes, switchAccount ? 0 : 1);
      expect(controller.contains(348), isTrue);
      expect(find.text('Watch soon'), findsOneWidget);
      if (!switchAccount) {
        expect(find.textContaining('Couldn’t save Watch soon'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      auth.dispose();
    });
  }
}
