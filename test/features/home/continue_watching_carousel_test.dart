import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import '../../support/film_guidance_fixture.dart';
import 'support/home_episode_fixture.dart';

import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/models/continue_watching_show.dart';

void main() {
  testWidgets('confirms before removing a show without deleting progress',
      (tester) async {
    const show = ContinueWatchingShow(
      showId: 15621,
      name: 'A Great Show',
      watchedEpisodes: 3,
      totalEpisodes: 10,
      completionPercent: 30,
    );
    ContinueWatchingShow? removed;

    final auth = GuidanceAuth();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            Provider<HomeContinueWatchingDataService>(
                create: (_) => HomeEpisodeServiceFixture()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ContinueWatchingCarousel(
                shows: const [show],
                onTap: (_) {},
                onRemove: (value) => removed = value,
              ),
            ),
          )),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Continue Watching options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from Continue Watching'));
    await tester.pumpAndSettle();

    expect(find.text('Remove from Continue Watching?'), findsOneWidget);
    expect(find.textContaining('progress will stay saved'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();

    expect(removed?.showId, 15621);
  });
}
