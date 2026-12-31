import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/profile/presentation/widgets/friend_profile_favourites.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_poster_rail.dart';

User profileFixture({Map<String, int>? chosen}) => User.fromJson({
      'id': 'fictional-robin',
      'username': 'robin',
      'favoriteMovies': [
        {
          'id': 'alien-fav',
          'userId': 'fictional-robin',
          'movieId': 348,
          'rank': 2,
          'movie': {'title': 'Alien'}
        },
        {
          'id': 'interstellar-fav',
          'userId': 'fictional-robin',
          'movieId': 157336,
          'rank': 1,
          'movie': {'title': 'Interstellar'}
        },
        {
          'id': 'removed-fav',
          'userId': 'fictional-robin',
          'movieId': 1,
          'rank': 3,
          'removed': true,
          'movie': {'title': 'Removed film'}
        },
      ],
      'favoriteShows': [
        {
          'showId': 1399,
          'rank': 2,
          'show': {'name': 'Game of Thrones'}
        },
        {
          'showId': 1429,
          'rank': 1,
          'show': {'name': 'Attack on Titan'}
        },
        {
          'showId': 1,
          'removed': true,
          'show': {'name': 'Removed show'}
        },
      ],
      'favoritePeople': [
        {
          'personId': 525,
          'person': {'id': 525, 'name': 'Christopher Nolan'}
        },
        {'id': 500, 'name': 'Tom Cruise'},
        {
          'person': {'id': 10205, 'name': 'Sigourney Weaver'}
        },
        {'id': 139, 'name': 'Uma Thurman'},
        {
          'removed': true,
          'person': {'id': 999, 'name': 'Removed person'}
        },
      ],
      'featuredPeople':
          chosen ?? {'director': 525, 'actor': 500, 'actress': 10205},
    });

void main() {
  test('only chosen active people are shown, deduplicated in role order', () {
    final items = featuredProfilePeople(profileFixture(
        chosen: {'director': 525, 'actor': 525, 'actress': 999}));
    expect(items.map((item) => item.title), ['Christopher Nolan']);
    expect(items.single.featuredRoles, ['Director', 'Actor']);
    expect(featuredProfilePeople(profileFixture(chosen: {'director': 12345})),
        isEmpty);
  });

  for (final count in [9, 10]) {
    testWidgets(
        'all $count posters fit in two rows with View ranking flush right',
        (tester) async {
      final isFilm = count == 10;
      final section = isFilm ? 'films' : 'shows';
      final path = isFilm ? 'movies' : 'shows';
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(
                body: SingleChildScrollView(
                    child: FavouritePosterRail(
                        title: 'Favourite $section',
                        items: List.generate(
                            count,
                            (i) => FavouriteDisplayItem(
                                title: 'Title ${i + 1}',
                                imagePath: '/poster-${i + 1}.jpg',
                                route: '/$path/${i + 1}')))))),
        GoRoute(
            path: '/$path/:id',
            builder: (_, state) => Scaffold(body: Text(state.uri.path))),
      ]);
      addTearDown(router.dispose);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1;
      for (final width in [280.0, 362.0, 780.0]) {
        tester.view.physicalSize = Size(width, 800);
        await tester.pumpWidget(MaterialApp.router(
            theme: AppTheme.darkTheme, routerConfig: router));
        await tester.pumpAndSettle();
        final posters = find.byType(AspectRatio);
        expect(posters, findsNWidgets(count));
        Rect poster(int i) => tester.getRect(posters.at(i));
        final action = tester.getRect(find.text('View ranking'));
        expect(find.text('See all $count'), findsNothing);
        expect(action.right, closeTo(width, 0.1));
        expect(action.right, closeTo(poster(4).right, 0.1));
        expect(poster(0).width, greaterThanOrEqualTo(48));
        expect(poster(0).width / poster(0).height, closeTo(2 / 3, 0.001));
        expect(poster(0).top, poster(4).top);
        expect(poster(5).top, greaterThan(poster(0).bottom));
        expect(poster(count - 1).top, poster(5).top);
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byType(AspectRatio).last);
      await tester.pumpAndSettle();
      expect(find.text('/$path/$count'), findsOneWidget);
    });
  }

  for (final size in [
    const Size(320, 750),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('ranked profile favourites reflow at $size text $scale',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: FriendProfileFavourites(
                            user: profileFixture()))))));
        await tester.pumpAndSettle();
        final rails = tester
            .widgetList<FavouritePosterRail>(find.byType(FavouritePosterRail))
            .toList();
        expect(rails[0].items.map((item) => item.title),
            ['Interstellar', 'Alien']);
        expect(rails[1].items.map((item) => item.title),
            ['Attack on Titan', 'Game of Thrones']);
        final films = find.byType(FavouritePosterRail).first;
        expect(find.descendant(of: films, matching: find.text('1')),
            findsOneWidget);
        expect(find.descendant(of: films, matching: find.text('2')),
            findsOneWidget);
        expect(find.text('Christopher Nolan'), findsOneWidget);
        expect(find.text('Tom Cruise'), findsOneWidget);
        expect(find.text('Sigourney Weaver'), findsOneWidget);
        expect(find.text('Uma Thurman'), findsNothing);
        expect(find.text('Director'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('ranked gallery and chosen people open the correct detail',
      (tester) async {
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
              body: SingleChildScrollView(
                  child: FriendProfileFavourites(user: profileFixture())))),
      for (final route in ['movies', 'shows', 'people'])
        GoRoute(
            path: '/$route/:id',
            builder: (_, state) => Scaffold(
                body: Text('$route detail ${state.pathParameters['id']}'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('View ranking'), findsNWidgets(2));
    await tester.tap(find.text('View ranking').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(BottomSheet), matching: find.text('Alien')));
    await tester.pumpAndSettle();
    expect(find.text('movies detail 348'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Attack on Titan'));
    await tester.tap(find.text('Attack on Titan'));
    await tester.pumpAndSettle();
    expect(find.text('shows detail 1429'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Christopher Nolan'));
    await tester.tap(find.text('Christopher Nolan'));
    await tester.pumpAndSettle();
    expect(find.text('people detail 525'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no chosen people means no people section or suggested defaults',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: FriendProfileFavourites(
                    user: profileFixture(chosen: {}))))));
    expect(find.text('Favourite people'), findsNothing);
    expect(find.text('Christopher Nolan'), findsNothing);
  });
}
