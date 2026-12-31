import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/core/storage/movie_cache_service.dart';
import 'package:flixie_app/features/close_friends/data/close_friends_service.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommend_title_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_friends_section.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../patrol_test/support/store_screenshot_fixture.dart';
import '../../support/api_fixture.dart';
import 'show_detail_screen_test.dart'
    show TvDetailFixture, tvDetailApp, scrollTvControlIntoView;

class _EmptyRecipients extends CloseFriendsService {
  @override
  Future<List<FriendshipUser>> recipients() async => [];
}

Widget _withFriends(AuthProvider auth, Widget page) => ChangeNotifierProvider(
    create: (_) =>
        CloseFriendsController(service: _EmptyRecipients())..sync(auth),
    child: page);

void main() {
  for (final show in [true, false]) {
    testWidgets(
        'Recommend beside Friends opens the current ${show ? "show" : "film"} for an invite',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      if (show) {
        final fixture = TvDetailFixture()..install();
        addTearDown(fixture.dispose);
        await t.pumpWidget(_withFriends(fixture.auth, tvDetailApp(fixture)));
      } else {
        SharedPreferences.setMockInitialValues({});
        AccountGuidanceStore.resetSession();
        final cache = MovieCacheService()..clearCache();
        addTearDown(cache.clearCache);
        final fixture = StoreScreenshotFixture();
        useApiFixture(fixture.client);
        final auth = StoreScreenshotAuth();
        final router = storeScreenshotRouter()..go('/movies/157336');
        addTearDown(auth.dispose);
        addTearDown(router.dispose);
        await t
            .pumpWidget(_withFriends(auth, storeScreenshotApp(auth, router)));
      }
      await t.pumpAndSettle();
      final action = find.descendant(
          of: find.byType(FriendsHeading), matching: find.text('Recommend'));
      await scrollTvControlIntoView(t, action);
      expect(find.byType(RecommendTitleAction), findsOneWidget);
      final media = t
          .widget<RecommendTitleAction>(find.byType(RecommendTitleAction))
          .media;
      expect(media.id, show ? 101 : 157336);
      expect(media.isShow, show);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(find.text('Recommend to a Close Friend'), findsOneWidget);
      expect(find.text('Add a Close Friend'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 16));
    });
  }
}
