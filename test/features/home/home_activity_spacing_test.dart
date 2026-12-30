import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_friends_section.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/features/social/data/activity_state_batch.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../../support/film_guidance_fixture.dart' show GuidanceAuth;

final _items = [
  for (final (id, name) in [
    (287, 'Brad Pitt'),
    (3291, 'Hugh Laurie'),
    (10657, 'Tilda Swinton'),
  ])
    ActivityListItem(
        id: 'fictional-favourite-$id',
        userId: 'fictional-robin',
        username: 'Robin',
        firstName: 'Robin',
        removed: false,
        createdAt: DateTime.now()
            .subtract(const Duration(hours: 4))
            .toUtc()
            .toIso8601String(),
        updatedAt: '2026-11-28',
        type: ActivityListType.favoritePerson,
        personId: id,
        mediaTitle: name,
        profileBadges: const ['FOUNDER']),
];

class _Community extends CommunityService {
  @override
  Future<CommunityPage> load(
          {String? cursor,
          String filter = 'all',
          String sort = 'latest',
          String? owner,
          bool saved = false,
          int? limit}) async =>
      CommunityPage(_items, null);
}

void main() {
  setUp(() {
    ActivityStateBatch.clear();
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.method != 'POST' ||
          request.url.path != '/community/activity-state') {
        throw StateError('Unexpected fixture request: ${request.url}');
      }
      return http.Response(
          jsonEncode({
            'items': [
              for (final target in jsonDecode(request.body)['targets'] as List)
                {
                  ...target,
                  'reactions': {'counts': {}, 'mine': null},
                  'commentCount': 0,
                },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'});
    }));
  });
  tearDown(() {
    ActivityStateBatch.clear();
    ApiClient.useClientForTesting(null);
  });
  setUpAll(() async {
    for (final family in ['Manrope', 'MaterialIcons']) {
      await (FontLoader(family)
            ..addFont(rootBundle.load(family == 'MaterialIcons'
                ? 'fonts/MaterialIcons-Regular.otf'
                : 'assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
  });

  for (final spec in [
    (size: const Size(320, 740), scale: 1.0, light: false),
    (size: const Size(402, 874), scale: 1.0, light: false),
    (size: const Size(430, 932), scale: 1.0, light: true),
    (size: const Size(844, 390), scale: 1.0, light: false),
    (size: const Size(820, 1180), scale: 1.0, light: true),
    (size: const Size(320, 740), scale: 2.0, light: false),
  ]) {
    for (final community in [false, true]) {
      testWidgets(
          '${community ? 'public' : 'friend'} activities keep compact spacing at ${spec.size}/${spec.scale}',
          (tester) async {
        tester.view.physicalSize = spec.size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final capture = GlobalKey();
        final auth = GuidanceAuth();
        addTearDown(auth.dispose);
        await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
          value: auth,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: spec.light ? AppTheme.lightTheme : AppTheme.darkTheme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(spec.scale)),
                  child: child!),
              home: Builder(
                  builder: (context) => Scaffold(
                      body: SingleChildScrollView(
                          child: RepaintBoundary(
                              key: capture,
                              child: ColoredBox(
                                  color: context.colors.background,
                                  child: community
                                      ? HomeCommunitySection(
                                          userId: auth.dbUser!.id,
                                          service: _Community())
                                      : HomeFriendsSection(
                                          userId: auth.dbUser!.id,
                                          load: (_) async => _items))))))),
        ));
        await tester.pumpAndSettle();
        final stories = find.byType(HomeCommunityPreview);
        final count = community ? 3 : 2;
        expect(stories, findsNWidgets(count));
        for (var i = 0; i < count; i++) {
          final item = _items[i];
          final media = tester
              .getRect(find.byKey(ValueKey('home-story-media-${item.id}')));
          final actions = tester
              .getRect(find.byKey(ValueKey('home-story-actions-${item.id}')));
          final story = tester.getRect(stories.at(i));
          expect(actions.top - media.bottom, closeTo(8, .01));
          expect(story.bottom - actions.bottom, closeTo(4, .01));
          final artwork =
              tester.getSize(find.byKey(ValueKey('home-story-art-${item.id}')));
          expect(artwork, const Size(72, 108));
          if (i + 1 < count) {
            expect(tester.getRect(stories.at(i + 1)).top - story.bottom,
                closeTo(16, .01));
          }
        }
        for (final avatar in tester
            .widgetList<ProfileAvatarView>(find.byType(ProfileAvatarView))) {
          expect(avatar.profileBadges, ['FOUNDER']);
          expect(avatar.contentSize, 40);
        }
        // Only the public preview has a section boundary. Neither has a trailing divider.
        final dividers = find.byType(Divider);
        expect(dividers, findsNWidgets(community ? 3 : 1));
        expect(tester.getRect(dividers.last).bottom,
            closeTo(tester.getRect(stories.last).top, .01));
        for (final button in find.byType(TextButton).evaluate()) {
          final size = tester.getSize(find.byWidget(button.widget));
          expect(size.height, greaterThanOrEqualTo(44));
          expect(size.width, greaterThanOrEqualTo(44));
        }
        expect(tester.takeException(), isNull);

        if (Platform.environment['FLIXIE_CAPTURE_ACTIVITY_SPACING'] == '1') {
          await tester.runAsync(() async {
            final boundary = capture.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes =
                await image.toByteData(format: ui.ImageByteFormat.png);
            image.dispose();
            final path =
                'design/qa/activity-spacing-2026-11-28/${community ? 'public' : 'friends'}-${spec.size.width.toInt()}-${spec.scale}-${spec.light ? 'light' : 'dark'}.png';
            final file = File(path);
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
          });
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
