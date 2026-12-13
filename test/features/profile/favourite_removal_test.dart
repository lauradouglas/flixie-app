import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_ranking_sheet.dart';
import '../../../patrol_test/support/fixture_app.dart';
import '../../support/api_fixture.dart';

class RemovalAuth extends FixtureAuth {
  RemovalAuth({super.count});
  User? other;
  @override
  User get dbUser => other ?? super.dbUser;
  void switchAccount() {
    other = super.dbUser.copyWith(id: 'other-viewer');
    notifyListeners();
  }
}

Widget removalApp(FixtureAuth auth, bool shows, {double scale = 1}) =>
    fixtureApp(
        auth,
        Scaffold(
            body: Builder(
                builder: (context) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: TextButton(
                          onPressed: () =>
                              showFavouriteRankingSheet(context, shows: shows),
                          child: const Text('Edit favourites')),
                    ))),
        dark: shows,
        textScale: scale);

Future<void> favouriteRemovalJourney(WidgetTester tester,
    {required bool shows}) async {
  final auth = RemovalAuth(count: 3);
  final requests = <http.Request>[];
  var fail = true;
  useApiFixture(MockClient((request) async {
    requests.add(request);
    return http.Response('{}', fail ? 404 : 200);
  }));
  await tester.pumpWidget(removalApp(auth, shows));
  await tester.tap(find.text('Edit favourites'));
  await tester.pumpAndSettle();
  final title = shows ? 'Show 1' : 'Film 1';
  final button = find.byTooltip('Remove $title from favourites');
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Cancel'));
  await tester.pumpAndSettle();
  expect(requests, isEmpty);
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Remove'));
  await tester.pumpAndSettle();
  expect(
      find.text('Couldn’t remove $title. Please try again.'), findsOneWidget);
  expect(
      shows
          ? auth.dbUser.favoriteShows!.length
          : auth.dbUser.favoriteMovies!.length,
      3);
  fail = false;
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Remove'));
  await tester.pumpAndSettle();
  expect(find.text(title), findsNothing);
  expect(
      shows
          ? auth.dbUser.favoriteShows!.length
          : auth.dbUser.favoriteMovies!.length,
      2);
  expect(
      shows
          ? auth.dbUser.favoriteMovies!.length
          : auth.dbUser.favoriteShows!.length,
      3);
  expect(
      requests.every((r) =>
          r.method == 'DELETE' &&
          r.url.path ==
              '/users/patrol-viewer/${shows ? 'show' : 'movie'}/favorite/${shows ? 101 : 1}'),
      isTrue);
  expect(auth.activityVersion, 1);
  await tester.tap(find.byIcon(Icons.close));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit favourites'));
  await tester.pumpAndSettle();
  expect(find.text(title), findsNothing);
  expect(find.text(shows ? 'Show 2' : 'Film 2'), findsOneWidget);
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
  auth.dispose();
}

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 768)
  ]) {
    testWidgets('favourite editor fits $size at doubled text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = RemovalAuth(count: 3);
      addTearDown(auth.dispose);
      await tester.pumpWidget(removalApp(auth, false, scale: 2));
      await tester.tap(find.text('Edit favourites'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
          find.byTooltip('Remove Film 1 from favourites'), 160,
          scrollable: find
              .descendant(
                  of: find.byType(ReorderableListView),
                  matching: find.byType(Scrollable))
              .first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove Film 1 from favourites'));
      await tester.pumpAndSettle();
      expect(find.text('Remove from favourites?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final shows in [false, true]) {
    testWidgets(
        'profile ${shows ? 'show' : 'film'} removal cancels, retries and persists on reopening',
        (tester) => favouriteRemovalJourney(tester, shows: shows));
    testWidgets(
        'ranking saves the remaining ${shows ? 'shows' : 'films'} after removal',
        (tester) async {
      final auth = RemovalAuth(count: 3);
      addTearDown(auth.dispose);
      List<dynamic>? submitted;
      useApiFixture(MockClient((request) async {
        if (request.method == 'DELETE') return http.Response('{}', 200);
        expect(request.method, 'PUT');
        submitted =
            jsonDecode(request.body)[shows ? 'shows' : 'movies'] as List;
        final Iterable<Map> originals = shows
            ? auth.dbUser.favoriteShows!.cast<Map>()
            : auth.dbUser.favoriteMovies!.map((e) => e.toJson());
        return http.Response(
            jsonEncode([
              for (var i = 0; i < submitted!.length; i++)
                {
                  ...originals
                      .firstWhere((e) => e['id'] == submitted![i]['id']),
                  'rank': i + 1
                }
            ]),
            200);
      }));
      await tester.pumpWidget(removalApp(auth, shows));
      await tester.tap(find.text('Edit favourites'));
      await tester.pumpAndSettle();
      await tester.tap(find
          .byTooltip('Remove ${shows ? 'Show' : 'Film'} 1 from favourites'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Move down').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save ranking'));
      await tester.pumpAndSettle();
      expect(submitted, [
        {'id': '${shows ? 'show' : 'movie'}-fav-2'},
        {'id': '${shows ? 'show' : 'movie'}-fav-1'}
      ]);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
          shows
              ? auth.dbUser.favoriteShows!.first['showId']
              : auth.dbUser.favoriteMovies!.first.movieId,
          shows ? 103 : 3);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('removing the last favourite leaves a usable Done action',
      (tester) async {
    final auth = RemovalAuth(count: 1);
    addTearDown(auth.dispose);
    useApiFixture(MockClient((_) async => http.Response('{}', 200)));
    await tester.pumpWidget(removalApp(auth, false));
    await tester.tap(find.text('Edit favourites'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove Film 1 from favourites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(auth.dbUser.favoriteMovies, isEmpty);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
  testWidgets('late removal response cannot update another account',
      (tester) async {
    final auth = RemovalAuth(count: 3);
    addTearDown(auth.dispose);
    final gate = Completer<http.Response>();
    useApiFixture(MockClient((_) => gate.future));
    await tester.pumpWidget(removalApp(auth, true));
    await tester.tap(find.text('Edit favourites'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove Show 1 from favourites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pump();
    auth.switchAccount();
    await tester.pumpAndSettle();
    gate.complete(http.Response('{}', 200));
    await tester.pumpAndSettle();
    expect(auth.dbUser.favoriteShows, hasLength(3));
    expect(auth.activityVersion, 0);
    expect(find.text('Account changed'), findsOneWidget);
    expect(find.text('Show 1'), findsNothing);
  });
}
