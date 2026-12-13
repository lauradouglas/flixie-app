import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/pip_games/presentation/widgets/pip_games_home_entry.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'support/home_activity_fixture.dart';

class _StoryService extends CommunityService {
  @override
  Future<CommunityPage> load(
          {String? cursor,
          String filter = 'all',
          String sort = 'latest',
          String? owner,
          bool saved = false,
          int? limit}) async =>
      CommunityPage([
        activityFixture(ActivityListType.movieRating),
        activityFixture(ActivityListType.movieListAdded)
      ], null);
}

void main() {
  for (final width in [320.0, 430.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('last story and games keep one compact gap at $width/$scale',
          (t) async {
        t.view.physicalSize = Size(width, 932);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Column(children: [
              HomeCommunitySection(
                  userId: 'fictional-viewer', service: _StoryService()),
              const PipGamesHomeEntry(),
            ])))));
        await t.pumpAndSettle();
        final last = find.byType(HomeCommunityPreview).last;
        final card =
            find.descendant(of: last, matching: find.byType(Material)).first;
        final background = find
            .descendant(
                of: find.byType(PipGamesHomeEntry),
                matching: find.byType(DecoratedBox))
            .first;
        final gap = t.getRect(background).top - t.getRect(card).bottom;
        expect(gap, inInclusiveRange(16.0, 32.0));
        expect(t.takeException(), isNull);
      });
    }
  }
}
