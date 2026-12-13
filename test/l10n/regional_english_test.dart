import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/features/movies/presentation/widgets/media_detail_action.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_poster_rail.dart';
import 'package:flixie_app/features/social/presentation/widgets/activity_filter_bar.dart';

Widget app(Widget child) => MaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeListResolutionCallback: resolveEnglishLocale,
      home: Scaffold(body: child),
    );

void main() {
  test('English preference order and British fallback are explicit', () {
    for (final (preferences, country) in [
      ([const Locale('en', 'US')], 'US'),
      ([const Locale('en', 'GB')], 'GB'),
      ([const Locale('en', 'AU')], 'GB'),
      ([const Locale('en', 'CA')], 'GB'),
      ([const Locale('en')], 'GB'),
      ([const Locale('fr', 'FR'), const Locale('en', 'US')], 'US'),
      ([const Locale('en', 'GB'), const Locale('en', 'US')], 'GB'),
      ([const Locale('es', 'US')], 'GB'),
      (<Locale>[], 'GB'),
    ]) {
      expect(
          resolveEnglishLocale(preferences, AppLocalizations.supportedLocales),
          Locale('en', country));
    }
  });

  testWidgets('device locale changes rebuild copy without changing user text',
      (tester) async {
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    tester.binding.platformDispatcher.localesTestValue = [
      const Locale('en', 'GB')
    ];
    await tester.pumpWidget(app(Builder(
        builder: (context) => Column(children: [
              Text(context.l10n.customiseAvatar),
              Text(context.l10n.personalisation),
              Text(context.l10n.avatarColour),
              Text(context.l10n.cancelled),
              Text(context.l10n.favouriteFilms),
              Text(context.l10n.finaliseFilm),
              Text(context.l10n.addToFavourites('The Favourite')),
              const Text('My favourite colour is grey'),
            ]))));
    await tester.pumpAndSettle();
    expect(find.text('Customise avatar'), findsOneWidget);
    tester.binding.platformDispatcher.localesTestValue = [
      const Locale('en', 'US')
    ];
    await tester.pumpAndSettle();
    expect(find.text('Customize avatar'), findsOneWidget);
    expect(find.text('Personalization'), findsOneWidget);
    expect(find.text('Avatar Color'), findsOneWidget);
    expect(find.text('Canceled'), findsOneWidget);
    expect(find.text('Favorite films'), findsOneWidget);
    expect(find.text('Finalize film'), findsOneWidget);
    expect(find.textContaining('Favorite movies'), findsNothing);
    expect(find.text('Add The Favourite to favorites'), findsOneWidget);
    expect(find.text('My favourite colour is grey'), findsOneWidget);
  });

  for (final (region, label) in [('GB', 'Favourite'), ('US', 'Favorite')]) {
    testWidgets('$region favourite action toggles and filters retain identity',
        (tester) async {
      tester.binding.platformDispatcher.localesTestValue = [
        Locale('en', region)
      ];
      addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
      var active = false;
      ActivityFeedFilter selected = ActivityFeedFilter.all;
      await tester.pumpWidget(app(StatefulBuilder(
          builder: (context, setState) => Column(children: [
                MediaDetailAction(
                    icon: Icons.favorite,
                    label: context.l10n.favourite,
                    isActive: active,
                    isLoading: false,
                    onTap: () => setState(() => active = !active)),
                ActivityFilterBar(
                    selected: selected,
                    onChanged: (filter) => setState(() => selected = filter)),
                FavouritePosterRail(
                    title: context.l10n.favouriteShows,
                    items: const [],
                    onRank: () {}),
              ]))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pump();
      expect(active, isTrue);
      final semantics = tester.widget<Semantics>(find
          .ancestor(
              of: find.byType(Tooltip).first, matching: find.byType(Semantics))
          .first);
      expect(semantics.properties.toggled, isTrue);
      expect(
          find.byTooltip(
              region == 'US' ? 'Edit favorite shows' : 'Edit favourite shows'),
          findsOneWidget);
      await tester.scrollUntilVisible(find.text('${label}s'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('${label}s'));
      await tester.pump();
      expect(selected, ActivityFeedFilter.favourites);
    });
  }
}
