import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/presentation/models/home_activity_presentation.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_community_preview.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'support/home_activity_fixture.dart';

void main() {
  for (final view in [
    ('phone', const Size(430, 932), 1.0),
    ('small-large-text', const Size(320, 568), 2.0),
    ('tablet', const Size(834, 1194), 1.3),
  ]) {
    testWidgets(
        'review body fills three lines and title/score align below the avatar: ${view.$1}',
        (t) async {
      t.view.physicalSize = view.$2;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final body =
          'The atmosphere stays with you. The next sentence is part of the review too. '
          '${List.filled(24, 'There is much more to discuss in the full review.').join(' ')}';
      final item =
          activityFixture(ActivityListType.showReview, reviewBody: body);
      var opens = 0;
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(view.$3)),
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: HomeCommunityPreview(
                              item: item,
                              onOpen: () => opens++,
                              onProfile: () {})))))));
      await t.pumpAndSettle();
      final preview = find.byKey(ValueKey('home-story-review-body-${item.id}'));
      final text = t.widget<Text>(preview);
      expect(HomeActivityPresentation(item).reviewExcerpt, body);
      expect(text.data, body);
      expect(text.maxLines, 3);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(
          t.renderObject<RenderParagraph>(preview).didExceedMaxLines, isTrue);
      final left = t.getTopLeft(preview).dx;
      expect(t.getTopLeft(find.text('The Newsroom')).dx, closeTo(left, .01));
      expect(
          t.getTopLeft(find.byIcon(Icons.star_rounded)).dx, closeTo(left, .01));
      expect(t.getTopLeft(find.text('The Newsroom')).dy,
          greaterThan(t.getBottomLeft(find.byType(ProfileAvatarView)).dy));
      final art = t.getSize(find.byKey(ValueKey('home-story-art-${item.id}')));
      expect(art.height / art.width, 1.5);
      await t.ensureVisible(find.text('Read review'));
      await t.tap(find.text('Read review'));
      expect(opens, 1);
      expect(t.takeException(), isNull);
    });
  }
}
