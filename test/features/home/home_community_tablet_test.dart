import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_tablet_layout.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'support/home_activity_fixture.dart';

class _Service extends CommunityService {
  final rating = const ActivityListItem(
      id: 'fixture-obsession-rating',
      userId: 'fictional-robin',
      username: 'Robin',
      firstName: 'Robin',
      removed: false,
      createdAt: '2026-11-11T18:00:00Z',
      updatedAt: '2026-11-11T18:00:00Z',
      type: ActivityListType.movieRating,
      movieId: 1,
      mediaTitle: 'Obsession',
      commentCount: 3,
      mediaRating: 9,
      profileBadges: ['EARLY_ADOPTER']);
  final review = activityFixture(ActivityListType.movieReview, spoilers: true);
  @override
  Future<CommunityPage> load(
          {String? cursor,
          String filter = 'all',
          String sort = 'latest',
          String? owner,
          bool saved = false,
          int? limit}) async =>
      CommunityPage([rating, review], null);
}

void main() {
  setUpAll(() async {
    for (final family in [
      'Manrope',
      '.SF Pro Display',
      'Roboto',
      'MaterialIcons'
    ]) {
      await (FontLoader(family)
            ..addFont(rootBundle.load(family == 'MaterialIcons'
                ? 'fonts/MaterialIcons-Regular.otf'
                : 'assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
  });
  for (final light in [false, true]) {
    testWidgets(
        'portrait tablet aligns mixed activity footers, dividers and links light=$light',
        (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _Service();
      final capture = GlobalKey();
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, __) => Scaffold(
                body: SingleChildScrollView(
                    child: RepaintBoundary(
                        key: capture,
                        child: ColoredBox(
                            color: context.colors.background,
                            child: HomeTabletScope(
                                portrait: true,
                                child: HomeCommunitySection(
                                    userId: 'fictional-viewer',
                                    service: service))))))),
        GoRoute(
            path: service.postPath(service.rating),
            builder: (_, __) =>
                const Scaffold(body: Text('Rating destination'))),
        GoRoute(
            path: service.postPath(service.review),
            builder: (_, __) =>
                const Scaffold(body: Text('Review destination'))),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
          routerConfig: router));
      await tester.pumpAndSettle();
      final stories = find.byType(HomeCommunityPreview);
      expect(stories, findsNWidgets(2));
      expect(find.text('3 comments'), findsNothing);
      expect(find.byIcon(Icons.mode_comment_outlined), findsNothing);
      expect(tester.getSize(stories.first).height,
          closeTo(tester.getSize(stories.last).height, .01));
      final ratingAction =
          find.byKey(ValueKey('home-story-actions-${service.rating.id}'));
      final reviewAction =
          find.byKey(ValueKey('home-story-actions-${service.review.id}'));
      expect(tester.getRect(ratingAction).bottom,
          closeTo(tester.getRect(reviewAction).bottom, .01));
      final table = tester
          .widget<Table>(find.byKey(const ValueKey('home-community-pair-0')));
      expect(table.border!.verticalInside.width, 1);
      expect(table.border!.top, BorderSide.none);
      expect(table.border!.bottom, BorderSide.none);
      final sectionDivider = tester.widget<Divider>(
          find.byKey(const ValueKey('home-community-section-divider')));
      expect(sectionDivider.thickness, 1);
      expect(find.text('Contains spoilers'), findsOneWidget);
      expect(find.textContaining('The atmosphere'), findsNothing);
      for (final avatar in tester
          .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))) {
        expect(avatar.profileBadges, ['EARLY_ADOPTER']);
      }
      if (Platform.environment['FLIXIE_CAPTURE_HOME_ACTIVITY'] == '1') {
        await tester.runAsync(() async {
          final image = await (capture.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          image.dispose();
          final file = File(
              'design/qa/library-readiness-2026-11-24/activity-${light ? 'light' : 'dark'}-fixture.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
        });
      }
      await tester.tap(find.text('Read review'));
      await tester.pumpAndSettle();
      expect(find.text('Review destination'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('View post'));
      await tester.pumpAndSettle();
      expect(find.text('Rating destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'large tablet text keeps readable stacked activity with no final divider',
      (tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: HomeTabletLayout(
                    greeting: const SizedBox.shrink(),
                    discovery: const SizedBox.shrink(),
                    cinemas: const SizedBox.shrink(),
                    plans: const SizedBox.shrink(),
                    community: HomeCommunitySection(
                        userId: 'fictional-viewer', service: _Service()))))));
    await tester.pumpAndSettle();
    expect(find.byType(Table), findsNothing);
    final stories = find.byType(HomeCommunityPreview);
    expect(tester.getRect(stories.last).top,
        greaterThan(tester.getRect(stories.first).bottom));
    final section = find.byType(HomeCommunitySection);
    final dividers =
        find.descendant(of: section, matching: find.byType(Divider));
    // One section boundary and one between posts; no internal or final rule.
    expect(dividers, findsNWidgets(2));
    for (final story in stories.evaluate()) {
      expect(
          find.descendant(
              of: find.byWidget(story.widget), matching: find.byType(Divider)),
          findsNothing);
    }
    expect(tester.getRect(dividers.last).top,
        greaterThanOrEqualTo(tester.getRect(stories.first).bottom));
    expect(tester.getRect(dividers.last).bottom,
        closeTo(tester.getRect(stories.last).top, .01));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
