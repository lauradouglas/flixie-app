import 'dart:ui' as ui;

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/navigation/instant_swipe_page.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_tile.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/features/social/data/friend_activity_service.dart';
import 'package:flixie_app/features/social/presentation/pages/community_post_screen.dart';
import 'package:flixie_app/features/social/presentation/pages/friend_activity_screen.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../home/support/home_activity_fixture.dart';

// Fictional, offline services: never initialize Firebase or contact an account.
class ActivityBackFixture extends CommunityService
    implements FriendActivityService {
  final postItem = activityFixture(ActivityListType.movieReview);

  @override
  Future<ActivityListItem> post(String owner, String type, String id) async =>
      postItem;
  @override
  Future<ActivityCommentPage> comments(ActivityListItem item,
          {String? cursor}) async =>
      const ActivityCommentPage([], null);
  @override
  Future<Map<String, dynamic>> replies(ActivityListItem item,
          {String? cursor, String? parent}) async =>
      {'items': [], 'nextCursor': null, 'repliesEnabled': true};
  @override
  Future<bool> isSaved(ActivityListItem item) async => false;
  @override
  Future<void> comment(ActivityListItem item,
          {required String id,
          required String body,
          required bool spoilers}) async =>
      throw StateError('Navigation fixture must not submit comments');
  @override
  Future<void> deleteComment(ActivityListItem item, String id) async =>
      throw StateError('Navigation fixture must not delete comments');
}

Future<void> _expectOpaque(
    WidgetTester tester, GlobalKey capture, Finder post, Color color) async {
  final boundary =
      capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  // Follow the page's blank left margin during the drag. A fixed screen x can
  // land on text after translation, especially on tablets with larger text.
  final x = (tester.getTopLeft(post).dx + 3).ceil();
  final samples = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final bytes =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
      return [
        for (final y in [2, image.height ~/ 2, image.height - 3])
          bytes.sublist(
              (y * image.width + x) * 4, (y * image.width + x) * 4 + 4),
      ];
    } finally {
      image.dispose();
    }
  });
  for (final sample in samples!) {
    expect(
        sample,
        [
          (color.r * 255).round(),
          (color.g * 255).round(),
          (color.b * 255).round(),
          255
        ],
        reason:
            'The moving Post page must cover the feed and canvas beneath it');
  }
}

Future<void> activityBackTransitionJourney(WidgetTester tester,
    {required bool community,
    required ThemeData theme,
    double textScale = 1,
    Future<void> Function(String stage)? onStage}) async {
  final fixture = ActivityBackFixture();
  final capture = GlobalKey();
  final scroll = ScrollController();
  final path = community
      ? '/community/posts/fictional-robin/movie-review/review'
      : '/friends/activity/fictional-robin/movie-review/review';
  final post = community
      ? find.byType(CommunityPostScreen)
      : find.byType(FriendActivityScreen);
  final router = GoRouter(routes: [
    GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
              backgroundColor: const Color(0xFFFF0000),
              appBar: AppBar(title: const Text('Around Flixie'), actions: [
                TextButton(
                    onPressed: () => context.push(path),
                    child: const Text('Open activity')),
              ]),
              body: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(20),
                children: [
                  for (var i = 0; i < 8; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: ActivityTile(item: fixture.postItem),
                    ),
                ],
              ),
            )),
    GoRoute(
        path: path,
        pageBuilder: (_, state) => InstantSwipePage<void>.quick(
            key: state.pageKey,
            child: community
                ? CommunityPostScreen(
                    ownerId: 'fictional-robin',
                    type: 'movie-review',
                    postId: 'review',
                    service: fixture)
                : FriendActivityScreen(
                    ownerId: 'fictional-robin',
                    type: 'movie-review',
                    postId: 'review',
                    service: fixture))),
  ]);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    scroll.dispose();
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(RepaintBoundary(
      key: capture,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: theme.copyWith(platform: TargetPlatform.iOS),
        routerConfig: router,
        builder: (context, child) => ColoredBox(
          // A contrasting canvas makes a transparent moving page observable,
          // even where Cupertino has translated the previous page offscreen.
          color: const Color(0xFFFF0000),
          child: MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    scroll.jumpTo(120);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open activity'));
    await tester.pumpAndSettle();
    expect(post, findsOneWidget);
    expect(
        find.descendant(
            of: post, matching: find.text(fixture.postItem.reviewData!.body)),
        findsOneWidget);
    final color = tester.element(post).colors.background;
    final size = tester.getSize(post);
    final left = tester.getTopLeft(post).dx;
    final partial = await tester.startGesture(Offset(1, size.height / 2));
    await partial.moveBy(const Offset(24, 0));
    await partial.moveBy(Offset(size.width * .22, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.getTopLeft(post).dx, greaterThan(left));
    await _expectOpaque(tester, capture, post, color);
    await onStage?.call('${community ? 'community' : 'friends'}-partial');
    await partial.up();
    await tester.pumpAndSettle();
    expect(post, findsOneWidget, reason: 'Cancelling must retain the post');
    expect(tester.getTopLeft(post).dx, closeTo(left, .01));
    expect(scroll.offset, 120);

    await tester.tap(find.byType(FlixieBackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getTopLeft(post).dx, greaterThan(left));
    await _expectOpaque(tester, capture, post, color);
    await tester.pumpAndSettle();
    expect(post, findsNothing);
    expect(scroll.offset, 120);

    await tester.tap(find.text('Open activity'));
    await tester.pumpAndSettle();
    final complete = await tester.startGesture(Offset(1, size.height / 2));
    await complete.moveBy(const Offset(24, 0));
    await complete.moveBy(Offset(size.width * .72, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(post).dx, greaterThan(size.width / 2));
    await _expectOpaque(tester, capture, post, color);
    await complete.up();
    await tester.pumpAndSettle();
    expect(post, findsNothing,
        reason: 'Completing the swipe must return to feed');
    expect(scroll.offset, 120, reason: 'Back must retain the feed position');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  },
      () => MockClient((_) async => http.Response(
          '{"counts":{},"mine":null,"reactions":{"counts":{},"mine":null}}',
          200)));
}
