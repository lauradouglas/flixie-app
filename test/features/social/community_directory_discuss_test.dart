import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/social/data/genre_community_service.dart';
import 'package:flixie_app/features/social/presentation/pages/community_discussion_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/community_space_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/genre_communities_screen.dart';
import 'package:flixie_app/features/social/presentation/widgets/community_shortcuts.dart';
import 'package:flixie_app/features/social/presentation/widgets/discussion/community_poll_artwork.dart';
import 'package:flixie_app/features/social/presentation/widgets/discussion/discussion_preview.dart';
import '../../community_space_test.dart' show SpaceFixture, showSpace, tapSpace;
import '../../genre_communities_test.dart' show FakeGenres;
import 'community_poll_test.dart' show PollFixture, PagedPollFixture;

class _Directory extends FakeGenres {
  @override
  Future<List<GenreCommunity>> list() async => [
        const GenreCommunity(id: 37, name: 'Western', joined: true),
        horror,
        const GenreCommunity(id: -6, name: 'Studio Ghibli', joined: true),
        const GenreCommunity(id: -1, name: 'Anime', joined: true),
        const GenreCommunity(id: 28, name: 'Action', joined: false),
        const GenreCommunity(id: 878, name: 'Science Fiction', joined: true)
      ];
}

class _LongDiscussion extends SpaceFixture {
  @override
  Map<String, dynamic> thread(bool reveal) => {
        ...super.thread(reveal),
        'spoiler': 'none',
        'title': 'Favourite detail?',
        'body': '${'The scenery feels alive. ' * 10}My favourite is the train.'
      };
}

class _DelayedLatest extends SpaceFixture {
  final latest = Completer<Map<String, dynamic>>();
  @override
  Future<Map<String, dynamic>> get(int id, String path,
      [Map<String, String> query = const {}]) async {
    if (path == '/discussions' && query['filter'] == null) return latest.future;
    return {'items': []};
  }
}

Widget _discussions(SpaceFixture data) => Scaffold(
    body: SpaceCollection(
        section: 'discussions', communityId: -1, service: data, joined: true));

void main() {
  testWidgets(
      'shortcut opens the right community and rechecks membership on return',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final data = _Directory()..joined = true;
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (_, __) =>
              Scaffold(body: GenreCommunitiesView(service: data))),
      for (final path in [
        '/genre-communities/:id',
        '/plans',
        '/pick-for-us',
        '/private-communities'
      ])
        GoRoute(
            path: path,
            builder: (_, state) =>
                Scaffold(body: Center(child: Text(state.uri.toString())))),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(
        MaterialApp.router(theme: AppTheme.darkTheme, routerConfig: router));
    await t.pumpAndSettle();
    Finder shortcut(int id) => find.byKey(ValueKey('community-shortcut:$id'));
    expect(find.text('Joined · 5'), findsOneWidget);
    expect(shortcut(37), findsNothing);
    expect(shortcut(28), findsNothing);
    expect(shortcut(27), findsOneWidget);
    await t.tap(shortcut(27));
    await t.pumpAndSettle();
    expect(find.text('/genre-communities/27'), findsOneWidget);
    data.joined = false;
    router.pop();
    await t.pumpAndSettle();
    expect(shortcut(27), findsNothing);
    expect(shortcut(37), findsOneWidget);
    await t.enterText(find.byType(TextField), 'HOR');
    await t.pumpAndSettle();
    expect(find.byType(CommunityShortcuts), findsNothing);
    expect(find.text('Horror'), findsOneWidget);
    expect(find.text('Action'), findsNothing);
    await t.tap(find.byTooltip('Clear search'));
    await t.pumpAndSettle();
    Future<void> tapDirectory(String label) async {
      final field = find.text(label);
      await t.ensureVisible(field);
      await t.pumpAndSettle();
      await t.tap(field);
      await t.pumpAndSettle();
    }

    await tapDirectory('Joined · 4');
    expect(find.byType(CommunityShortcuts), findsNothing);
    expect(find.text('Horror'), findsNothing);
    expect(find.text('Anime'), findsOneWidget);
    await tapDirectory('All');
    for (final (label, path) in [
      ('Watch plans', '/plans'),
      ('Pick together', '/pick-for-us?company=friend'),
      ('Private', '/private-communities')
    ]) {
      await tapDirectory(label);
      expect(find.text(path), findsOneWidget);
      router.pop();
      await t.pumpAndSettle();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Polls filters mixed legacy pages and keeps its cursor separate from Latest',
      (t) async {
    final data = PagedPollFixture();
    await showSpace(t, _discussions(data));
    expect(find.text('Welcome'), findsOneWidget);
    await tapSpace(t, 'Latest');
    expect(find.text('Show discussions'), findsOneWidget);
    await tapSpace(t, 'Polls');
    expect(find.text('Welcome'), findsNothing);
    expect(find.text('No polls on this page. Load more to keep looking.'),
        findsOneWidget);
    await tapSpace(t, 'Load more');
    expect(data.queries.last,
        {'filter': 'polls', 'cursor': 'page-two', 'pollPreview': 'true','pollPosters':'true'});
    expect(find.text('40 votes'), findsOneWidget);
    expect(find.text('Your pick: Spirited Away'), findsOneWidget);
    await tapSpace(t, 'Polls');
    await tapSpace(t, 'Latest');
    expect(data.queries.last, {'pollPreview': 'true','pollPosters':'true'});
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('40 votes'), findsNothing);
  });

  testWidgets('a delayed Latest response cannot replace the Polls result',
      (t) async {
    final data = _DelayedLatest();
    await t.pumpWidget(
        MaterialApp(theme: AppTheme.darkTheme, home: _discussions(data)));
    // The first page is still loading. Let the user change the feed.
    await t.tap(find.text('Latest'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await tapSpace(t, 'Polls');
    data.latest.complete({
      'items': [data.thread(false)]
    });
    await t.pumpAndSettle();
    expect(find.text('No polls yet.'), findsOneWidget);
    expect(find.byType(DiscussionPreview), findsNothing);
  });

  testWidgets(
      'Read more opens the complete discussion and a single row has no divider',
      (t) async {
    await showSpace(t, _discussions(_LongDiscussion()));
    final preview = find.byType(DiscussionPreview);
    expect(find.descendant(of: preview, matching: find.byType(Divider)),
        findsNothing);
    final ending =
        find.textContaining('My favourite is the train.', findRichText: true);
    expect(ending, findsNothing);
    await t.tap(find.textContaining('Read more', findRichText: true));
    await t.pumpAndSettle();
    expect(ending, findsOneWidget);
  });

  testWidgets('spoiler preview hides even a previously revealed title and body',
      (t) async {
    final data = SpaceFixture();
    await showSpace(
        t,
        Scaffold(
            body: DiscussionPreview(
                row: data.thread(true),
                joined: true,
                divider: false,
                onOpen: () {})));
    expect(find.text('Spoilers through S1 E25'), findsOneWidget);
    expect(find.text('Spoiler discussion'), findsOneWidget);
    expect(find.text('An ending to remember'), findsNothing);
    expect(find.text('A thoughtful ending'), findsNothing);
  });

  testWidgets('visitors can inspect open polls before joining', (t) async {
    final data = PollFixture()..joined = false;
    await showSpace(
        t,
        Scaffold(
            body: SpaceCollection(
                section: 'discussions',
                communityId: -1,
                service: data,
                joined: false)));
    expect(find.text('Vote or add a title'), findsNothing);
    await tapSpace(t, 'View poll');
    expect(find.text('Join this community to vote or add a title.'),
        findsOneWidget);
    expect(data.posts, 0);
  });

  testWidgets('poster gallery opens the full poll without casting a vote',
      (t) async {
    final data = PollFixture();
    for (final option in data.options) {
      option['posterPath'] = '/poster.jpg';
    }
    await showSpace(t, _discussions(data));
    final posters = find.byType(CommunityPollPoster);
    expect(posters, findsNWidgets(2));
    expect(t.getTopLeft(posters.first).dy, t.getTopLeft(posters.last).dy);
    expect(t.getSize(posters.first), const Size(84, 126));
    await t.tap(posters.first);
    await t.pumpAndSettle();
    expect(find.byType(CommunityDiscussionScreen), findsOneWidget);
    expect(data.posts, 0);
    expect(data.selected, isNull);
  });

  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (const Size(844, 390), 1.3),
    (const Size(1024, 768), 1.0)
  ]) {
    testWidgets(
        'community shortcuts and poll choices reflow at $size, scale $scale',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      Widget scaled(Widget child) => MediaQuery(
          data:
              MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: child);
      await showSpace(
          t,
          scaled(Scaffold(
              body:
                  GenreCommunitiesView(service: _Directory()..joined = true))));
      final pip = find.byKey(const ValueKey('community-shortcut:-6'));
      await t.ensureVisible(pip);
      await t.pumpAndSettle();
      expect(pip.hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      final data = PollFixture();
      for (final option in data.options) {
        option['posterPath'] = '/poster.jpg';
      }
      await showSpace(t, scaled(_discussions(data)));
      await t.ensureVisible(find.text('Spirited Away'));
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      if (scale == 2) {
        final posters = find.byType(CommunityPollPoster);
        expect(t.getTopLeft(posters.first).dy,
            lessThan(t.getTopLeft(posters.last).dy));
      }
      expect(t.takeException(), isNull);
    });
  }
}
