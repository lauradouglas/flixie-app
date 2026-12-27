import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/curated_lists/models/curated_list.dart';
import 'package:flixie_app/features/curated_lists/presentation/widgets/curated_list_intro.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/features/pip/models/pip_collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

const id = 'ac040000-0000-4000-a000-000000000001';
const invitation = {
  'id': id,
  'joinDescription': 'Watch and rate four films to unlock Red Carpet Pip.',
  'challengeEndsAt': '2099-01-01T00:00:00Z',
  'rewardPipKey': 'redCarpet2026',
};

class _Catalog extends FlixiePicksCatalog {
  @override
  Future<List<FlixiePick>> load({String? slug, int page = 1}) async => [
        FlixiePick.fromJson({
          'slug': 'favourites',
          'title': 'Our favourites',
          'deck': 'Nine films we loved.',
          'byline': 'Flixie',
          'readMinutes': 4,
          'spoilerFree': true,
          'coverFilmIds': ['hoppers'],
          'intro': ['Favourites of 2026'],
          'films': [
            {
              'id': 'hoppers',
              'title': 'Hoppers',
              'mediaId': 1327819,
              'paragraphs': ['A favourite.'],
              'cue': '',
              'source': ''
            }
          ],
          'closingTitle': 'Still on our watchlist',
          'closing': 'Wild Horse Nine',
          'challenge': invitation,
        })
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('unsupported, expired or unsafe links leave the article readable', () {
    expect(PickChallenge.parse(null), isNull);
    expect(PickChallenge.parse({...invitation, 'id': '../settings'}), isNull);
    expect(
        PickChallenge.parse({...invitation, 'challengeEndsAt': '2000-01-01'}),
        isNull);
    expect(CuratedList.fromJson({'id': id, 'pickSlug': '../settings'}).pickSlug,
        isNull);
  });

  test('only an earned Red Carpet Pip can be selected and retained', () async {
    const key = 'redCarpet2026';
    expect(PipCollection.fromJson({'activePip': key}).activePip, 'classic');
    final earned = PipCollection.fromJson({
      'activePip': key,
      'unlockedPips': [
        {'key': key, 'celebrationPending': true},
        {'key': 'unknown'}
      ]
    });
    expect(earned.unlockedPips.single.celebrationPending, isTrue);
    expect(PipCollection.fromJson(earned.toJson()).activePip, key);
    expect(PipCollection.label(key), 'Red Carpet Pip');
    final reward = CuratedReward.fromJson({
      'pipKey': key,
      'pip': {'displayName': 'Red Carpet Pip'}
    });
    expect(reward.asset, PipCollection.asset(key));
    expect(
        (await rootBundle.load(reward.asset!)).lengthInBytes, greaterThan(0));
  });

  testWidgets(
      'a reader can open the exact challenge and return to the Pick at large text',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(initialLocation: '/picks/favourites', routes: [
      GoRoute(
          path: '/picks/:slug',
          builder: (_, state) =>
              FlixiePickPage(slug: state.pathParameters['slug']!)),
      GoRoute(
          path: '/flixie-lists/:id',
          builder: (_, state) => Scaffold(
                  body: SingleChildScrollView(
                      child: CuratedListIntro(
                          list: CuratedList.fromJson({
                'id': state.pathParameters['id'],
                'pickSlug': 'favourites',
                'completionTarget': 4,
                '_count': {'items': 9},
                'description': 'A short reason. ' * 30,
              }))))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(Provider<FlixiePicksCatalog>.value(
        value: _Catalog(),
        child: MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!))));
    await tester.pumpAndSettle();
    expect(find.text(invitation['joinDescription']!), findsOneWidget);
    await tester.ensureVisible(find.text('View challenge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View challenge'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<CuratedListIntro>(find.byType(CuratedListIntro)).list.id,
        id);
    expect(find.text('Choose any 4 from 9 films.'), findsOneWidget);
    await tester.tap(find.text('Why we picked these films'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A short reason.'), findsOneWidget);
    await tester.tap(find.text('Read the full Flixie Pick'));
    await tester.pumpAndSettle();
    expect(tester.widget<FlixiePickPage>(find.byType(FlixiePickPage)).slug,
        'favourites');
    expect(find.text('Our favourites'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
