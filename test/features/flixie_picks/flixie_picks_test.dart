import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/navigation/current_route.dart';
import 'package:flixie_app/features/flixie_picks/data/flixie_picks_catalog.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_pick_page.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/flixie_picks_page.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_pick_card.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_picks_builder.dart';
import 'package:flixie_app/features/guest/data/first_open_store.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import '../discovery/support/discovery_fixture.dart';

const slug = 'films-that-hit-differently-the-second-time';

Future<void> prepareAssets(WidgetTester tester) async {
  // Resolve real bundled-file I/O outside the widget test's fake clock.
  await tester.runAsync(() async {
    await FlixiePicksCatalog(bundle: rootBundle).load();
  });
}

GoRouter readerRouter({String initial = '/picks'}) =>
    GoRouter(initialLocation: initial, routes: [
      GoRoute(path: '/picks', builder: (_, __) => const FlixiePicksPage()),
      GoRoute(
          path: '/picks/:slug',
          builder: (_, state) =>
              FlixiePickPage(slug: state.pathParameters['slug']!)),
      GoRoute(
          path: '/movies/:id',
          builder: (_, state) => Scaffold(
              appBar: AppBar(),
              body: Text('Film ${state.pathParameters['id']}'))),
    ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues(
        {FirstOpenStore.welcomeSeenKey: true});
    GuestAccess.clear();
  });

  test(
      'the bundled rewatch post has eight distinct film destinations and complete artwork',
      () async {
    final posts = await FlixiePicksCatalog(bundle: rootBundle).load();
    final post = posts.single;
    expect(post.slug, slug);
    expect(post.coverFilms.length, 4);
    expect(post.films.map((film) => film.mediaId).toList(),
        [329865, 11324, 419430, 77, 38, 10494, 290098, 965150]);
    expect(post.films.map((film) => film.posterAsset).toSet().length, 8);
    expect(post.spoilerFree, isTrue);
    for (final film in post.films) {
      expect((await rootBundle.load(film.posterAsset)).lengthInBytes,
          greaterThan(1000));
    }
    expect(post.films.singleWhere((film) => film.id == 'perfect-blue').yearNote,
        contains('1998'));
  });

  testWidgets(
      'the real production router allows guests to read Picks and return without signing up',
      (tester) async {
    final fixture = DiscoveryFixture()..install();
    await prepareAssets(tester);
    addTearDown(fixture.dispose);
    fixture.router.go('/picks');
    await tester.pumpWidget(_fixture(fixture.app()));
    await tester.pumpAndSettle();
    expect(find.byType(FlixiePicksPage), findsOneWidget);
    await tester.ensureVisible(find.text('Read the picks'));
    await tester.tap(find.text('Read the picks'));
    await tester.pumpAndSettle();
    expect(find.byType(FlixiePickPage), findsOneWidget);
    expect(currentRouterUri(fixture.router).path, '/picks/$slug');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FlixiePicksPage), findsOneWidget);
    expect(GuestAccess.awaitingAccount, isFalse);
    expect(fixture.requests, isEmpty,
        reason: 'Reading public bundled content needs no API or account');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a guest saves Arrival from the article into the existing local Watchlist',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      FirstOpenStore.welcomeSeenKey: true,
      'guest_watchlist_explained_v1': true
    });
    final fixture = DiscoveryFixture()..install();
    await prepareAssets(tester);
    addTearDown(fixture.dispose);
    fixture.router.go('/picks/$slug');
    await tester.pumpWidget(_fixture(fixture.app()));
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('picks-save-arrival'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(GuestWatchlistStore.instance.homeKeys, contains(329865));
    expect(currentRouterUri(fixture.router).path, '/picks/$slug');
    expect(find.text('Saved'), findsOneWidget);
    expect(fixture.requests, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'the article poster ribbon opens the real film and preserves the reading route',
      (tester) async {
    final router = readerRouter(initial: '/picks/$slug');
    await prepareAssets(tester);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
        builder: _catalogBuilder,
        theme: AppTheme.darkTheme,
        routerConfig: router));
    await tester.pumpAndSettle();
    final poster = find
        .byWidgetPredicate((widget) =>
            widget is Semantics &&
            widget.properties.button == true &&
            widget.properties.label == 'View Arrival')
        .first;
    await tester.ensureVisible(poster);
    await tester.tap(poster);
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).path, '/movies/329865');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(currentRouterUri(router).path, '/picks/$slug');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a reader jumps to Aftersun, opens the correct film, and returns to the article',
      (tester) async {
    final router = readerRouter(initial: '/picks/$slug');
    await prepareAssets(tester);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
        builder: _catalogBuilder,
        theme: AppTheme.darkTheme,
        routerConfig: router));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(const ValueKey('picks-jump-to-film')));
    await tester.tap(find.byKey(const ValueKey('picks-jump-to-film')));
    await tester.pumpAndSettle();
    final choice = find.widgetWithText(ListTile, 'Aftersun');
    await tester.scrollUntilVisible(choice, 160,
        scrollable: find.descendant(
            of: find.byKey(const ValueKey('picks-film-choices')),
            matching: find.byType(Scrollable)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('picks-film-choices')), findsNothing);
    expect(find.widgetWithText(ListTile, 'Aftersun'), findsNothing);
    final film = find.byKey(const ValueKey('picks-view-film-aftersun'));
    await tester.ensureVisible(film);
    await tester.tap(film);
    await tester.pumpAndSettle();
    expect(find.text('Film 965150'), findsOneWidget);
    expect(currentRouterUri(router).queryParameters['source'], 'list');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(FlixiePickPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'an unknown article gives the reader a working route back to Picks',
      (tester) async {
    final router = readerRouter(initial: '/picks/missing-article');
    await prepareAssets(tester);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
        builder: _catalogBuilder,
        theme: AppTheme.lightTheme,
        routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('This pick couldn’t be found.'), findsOneWidget);
    await tester.tap(find.text('See all Flixie Picks'));
    await tester.pumpAndSettle();
    expect(find.byType(FlixiePicksPage), findsOneWidget);
  });

  for (final scale in [1.0, 1.4]) {
    testWidgets(
        'tablet prose stays readable beside full artwork at text $scale',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 1366));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await prepareAssets(tester);
      final pick = (await FlixiePicksCatalog(bundle: rootBundle).load()).single;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: _fixture(child!)),
          home: const FlixiePickPage(slug: slug)));
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
          of: find.text(pick.intro.first), matching: find.byType(RichText)));
      final firstGlyph = paragraph
          .getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: 1))
          .single;
      final lineEnd = paragraph.getPositionForOffset(Offset(
          paragraph.size.width, (firstGlyph.top + firstGlyph.bottom) / 2));
      expect(lineEnd.offset, inInclusiveRange(60, 85),
          reason: 'Tablet prose should have a comfortable reading measure');
      expect(tester.getSize(find.byType(FlixiePickPosters)).width,
          greaterThan(paragraph.size.width));
      expect(find.byType(FlixiePickPoster), findsNWidgets(16));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(430, 932), 1.0),
    (const Size(844, 390), 1.0),
    (const Size(1024, 768), 1.4)
  ]) {
    testWidgets(
        'article and film choices remain reachable at $size with text $scale',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = readerRouter();
      await prepareAssets(tester);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: _fixture(child!))));
      await tester.pumpAndSettle();
      expect(find.byType(FlixiePickPoster), findsNWidgets(4));
      await tester.ensureVisible(find.text('Read the picks'));
      await tester.tap(find.text('Read the picks'));
      await tester.pumpAndSettle();
      await tester
          .ensureVisible(find.byKey(const ValueKey('picks-jump-to-film')));
      await tester.tap(find.byKey(const ValueKey('picks-jump-to-film')));
      await tester.pumpAndSettle();
      final choice = find.widgetWithText(
          ListTile, 'Eternal Sunshine of the Spotless Mind');
      await tester.scrollUntilVisible(choice, 160,
          scrollable: find.descendant(
              of: find.byKey(const ValueKey('picks-film-choices')),
              matching: find.byType(Scrollable)));
      await tester.pumpAndSettle();
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      expect(choice.hitTestable(), findsOneWidget);
      await tester.tap(choice);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('picks-film-choices')), findsNothing);
      await tester.ensureVisible(
          find.byKey(const ValueKey('picks-view-film-eternal-sunshine')));
      expect(tester.takeException(), isNull);
      expect(
          tester
              .widgetList<Image>(find.byType(Image))
              .every((image) => image.fit == BoxFit.contain),
          isTrue);
    });
  }

  testWidgets('Refresh post reads the newly published version', (tester) async {
    final original = (await tester
            .runAsync(() => FlixiePicksCatalog(bundle: rootBundle).load()))!
        .single;
    final json = jsonDecode((await tester.runAsync(
            () => File('assets/editorial/flixie_picks.json').readAsString()))!)
        as Map<String, dynamic>;
    final edited = FlixiePick.fromJson({
      ...Map<String, dynamic>.from((json['posts'] as List).single as Map),
      'title': 'A headline saved in admin'
    });
    final catalog = _ChangingCatalog([original, edited]);
    await tester.pumpWidget(Provider<FlixiePicksCatalog>.value(
        value: catalog,
        child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const FlixiePickPage(slug: slug))));
    await tester.pumpAndSettle();
    expect(find.text(original.title), findsOneWidget);
    await tester.tap(find.byTooltip('Refresh post'));
    await tester.pumpAndSettle();
    expect(find.text('A headline saved in admin'), findsOneWidget);
    expect(catalog.reads, 2);
  });

  testWidgets('a temporary asset read failure can be retried', (tester) async {
    final posts = (await tester
        .runAsync(() => FlixiePicksCatalog(bundle: rootBundle).load()))!;
    await tester.pumpWidget(MaterialApp(
        home: FlixiePicksBuilder(
            catalog: _RetryCatalog(posts),
            builder: (_, items) => Text(items.single.title))));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t load Flixie Picks.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(posts.single.title), findsOneWidget);
  });

  testWidgets(
      'a quick resume keeps a Pick on screen and explicit refresh reloads',
      (tester) async {
    final posts = (await tester
        .runAsync(() => FlixiePicksCatalog(bundle: rootBundle).load()))!;
    final catalog = _ChangingCatalog([posts.single, posts.single]);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: FlixiePicksBuilder(
      catalog: catalog,
      pagination: true,
      builder: (_, values) => Text(values.single.title),
    ))));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(catalog.reads, 1);
    expect(find.text(posts.single.title), findsOneWidget);
    await tester.tap(find.text('Refresh picks'));
    await tester.pumpAndSettle();
    expect(catalog.reads, 2);
  });

  test('malformed bundled content cannot route a film to a different entity',
      () async {
    final json = jsonDecode(
            await File('assets/editorial/flixie_picks.json').readAsString())
        as Map<String, dynamic>;
    final post = (json['posts'] as List).single as Map<String, dynamic>;
    ((post['films'] as List).first as Map<String, dynamic>)['movieId'] = 0;
    expect(() => FlixiePick.fromJson(post), throwsFormatException);
  });
}

class _RetryCatalog extends FlixiePicksCatalog {
  _RetryCatalog(this.posts);
  final List<FlixiePick> posts;
  var reads = 0;
  @override
  Future<List<FlixiePick>> load({String? slug, int page = 1}) async {
    if (reads++ == 0) throw const FormatException('Fixture read failure');
    return posts;
  }
}

Widget _fixture(Widget child) => Provider<FlixiePicksCatalog>.value(
    value: FlixiePicksCatalog(bundle: rootBundle), child: child);
Widget _catalogBuilder(BuildContext context, Widget? child) => _fixture(child!);

class _ChangingCatalog extends FlixiePicksCatalog {
  _ChangingCatalog(this.versions);
  final List<FlixiePick> versions;
  int reads = 0;
  @override
  Future<List<FlixiePick>> load({String? slug, int page = 1}) async =>
      [versions[reads++ == 0 ? 0 : 1]];
}
