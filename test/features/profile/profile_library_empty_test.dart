import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/presentation/widgets/lists_preview_section.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_library_tab.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../support/watchlist_auth.dart';

/// Fictional local data for the empty Profile library and its creation journey.
class EmptyLibraryFixture {
  final auth = EmptyLibraryAuth();
  final scrollController = ScrollController();
  bool created = false;
  int listReads = 0;
  int providerOpens = 0;
  String? createQuery;
  late final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
            body: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  ProfileLibraryTab(
                      userId: auth.dbUser.id,
                      favoriteMovies: const [],
                      favoritePeople: const [],
                      favoriteShows: const [],
                      activity: const [],
                      continueWatching: const [],
                      watchProviders: const [],
                      loadingExtras: false,
                      failedExtras: false,
                      loadingActivity: false,
                      onRemoveShow: (_) {},
                      onManageProviders: () => providerOpens++,
                      onRatings: () {},
                      onRetryExtras: () {}),
                  // Leave room to inspect the complete target section at the top.
                  const SizedBox(height: 500),
                ])))),
    GoRoute(
        path: '/movie-lists',
        builder: (context, state) {
          createQuery = state.uri.queryParameters['create'];
          return Scaffold(
              body: TextButton(
                  onPressed: () {
                    created = true;
                    context.pop();
                  },
                  child: const Text('Save Friday films')));
        }),
    GoRoute(
        path: '/search',
        builder: (_, __) => const Scaffold(body: Text('Search destination'))),
  ]);

  late final client = MockClient((_) async {
    listReads++;
    return http.Response(
        jsonEncode(created
            ? [
                {
                  'id': 'fixture-friday-films',
                  'userId': auth.dbUser.id,
                  'name': 'Friday films',
                  'visibility': 'PRIVATE',
                  'itemCount': 0,
                }
              ]
            : []),
        200);
  });

  Widget app({double scale = 1, bool light = false}) =>
      ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
              routerConfig: router,
              builder: (context, child) => ColoredBox(
                  color: context.colors.background,
                  child: MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!))));

  void dispose() {
    router.dispose();
    scrollController.dispose();
    client.close();
    auth.dispose();
  }
}

class EmptyLibraryAuth extends TestAuth {
  List<MovieList>? _lists;
  @override
  List<MovieList>? get cachedMovieLists => _lists;
  @override
  void updateCachedMovieLists(List<MovieList> lists) {
    _lists = lists;
    notifyListeners();
  }
}

void main() {
  testWidgets('compact create action opens creation and shows the saved list',
      (tester) async {
    final fixture = EmptyLibraryFixture();
    addTearDown(fixture.dispose);
    await http.runWithClient(() async {
      await tester.pumpWidget(fixture.app());
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create a list'));
      await tester.tap(find.text('Create a list'));
      await tester.pumpAndSettle();
      expect(fixture.createQuery, 'true');
      await tester.tap(find.text('Save Friday films'));
      await tester.pumpAndSettle();
      expect(find.text('Friday films'), findsOneWidget);
      expect(find.text('Create a list'), findsNothing);
      expect(fixture.listReads, 2);
      expect(fixture.auth.cachedMovieLists!.single.name, 'Friday films');
      expect(tester.takeException(), isNull);
    }, () => fixture.client);
  });

  for (final spec in [
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(320, 760), scale: 2.0),
    (size: const Size(844, 390), scale: 2.0),
    (size: const Size(1194, 834), scale: 1.0),
  ]) {
    testWidgets(
        'empty library reflows and whole search row opens Search '
        '${spec.size} at ${spec.scale}x text', (tester) async {
      tester.view.physicalSize = spec.size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = EmptyLibraryFixture();
      addTearDown(fixture.dispose);
      await http.runWithClient(() async {
        await tester.pumpWidget(fixture.app(scale: spec.scale));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Create a list'));
        final button =
            tester.getSize(find.widgetWithText(FilledButton, 'Create a list'));
        expect(button.height, greaterThanOrEqualTo(44));
        expect(button.width, lessThanOrEqualTo(spec.size.width - 40));
        await tester.ensureVisible(find.text('Manage'));
        await tester.tap(find.text('Manage'));
        await tester.pumpAndSettle();
        expect(fixture.providerOpens, 1);
        await tester.ensureVisible(
            find.byKey(const ValueKey('profile-find-next-watch')));
        expect(tester.takeException(), isNull);
        // The text itself is now part of the action, not only the arrow.
        await tester
            .tap(find.text('Search films and shows, or log a past watch.'));
        await tester.pumpAndSettle();
        expect(find.text('Search destination'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => fixture.client);
    });
  }

  testWidgets('public list preview has no create action', (tester) async {
    final auth = EmptyLibraryAuth();
    addTearDown(auth.dispose);
    await http.runWithClient(() async {
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                  body: ListsPreviewSection(
                      userId: 'fictional-friend',
                      title: 'Lists',
                      emptyMessage: 'No public lists yet.',
                      allowManage: true,
                      publicOnly: true)))));
      await tester.pumpAndSettle();
      expect(find.text('No public lists yet.'), findsOneWidget);
      expect(find.text('Create a list'), findsNothing);
      expect(tester.takeException(), isNull);
    }, () => MockClient((_) async => http.Response('[]', 200)));
  });
}
