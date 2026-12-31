import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_favourites_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../patrol_test/support/fixture_app.dart';

void main() {
  for (final shows in [false, true]) {
    final kind = shows ? 'shows' : 'films';
    final title = shows ? 'Show' : 'Film';
    testWidgets('owner can edit $kind in one tap and still add a favourite',
        (tester) async {
      final auth = FixtureAuth(count: 3);
      addTearDown(auth.dispose);
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: SingleChildScrollView(
              child: ProfileFavouritesLibrary(
                movies: auth.dbUser.favoriteMovies!,
                shows: auth.dbUser.favoriteShows!,
                people: const [],
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/search',
          builder: (_, __) => const Scaffold(body: Text('Find a title')),
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
      expect(find.text('View ranking'), findsNothing);
      expect(find.text('Edit ranking'), findsNWidgets(2));
      final action = find.text('Edit ranking').at(shows ? 1 : 0);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(find.text('Edit favourite $kind'), findsOneWidget);
      expect(find.byTooltip('Remove $title 1 from favourites'), findsOneWidget);
      expect(find.text('Save ranking'), findsOneWidget);
      await tester.tap(find.byTooltip('Move down').first);
      await tester.pumpAndSettle();
      Finder row(int i) =>
          find.descendant(of: sheet, matching: find.text('$title $i'));
      expect(
          tester.getTopLeft(row(2)).dy, lessThan(tester.getTopLeft(row(1)).dy));
      expect(find.text('Save your ranking before adding a favourite.'),
          findsOneWidget);
      await tester.tap(find.byTooltip('Move down').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a favourite'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(find.text('Find a title'), findsOneWidget);
    });
  }
}
