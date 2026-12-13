import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_personal_section.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/film_guidance_fixture.dart';
import 'continue_watching_summary_test.dart' show quickShow, CountingEpisodes;

class HeldWatchSoon extends WatchSoonService {
  final response = Completer<List<WatchlistMovieDetails>>();
  @override
  Future<List<WatchlistMovieDetails>> load() => response.future;
}

void main() {
  for (final cached in [false, true]) {
    for (final outcome in ['empty', 'film', 'failure']) {
      testWidgets(
          'ready ${cached ? 'cached' : 'fresh'} TV precedes $outcome priority response',
          (t) async {
        SharedPreferences.setMockInitialValues({});
        final auth = GuidanceAuth(), episodes = CountingEpisodes();
        final priority = HeldWatchSoon();
        final soon = WatchSoonController(service: priority)
          ..syncUser(auth.dbUser!.id, 0);
        final start = t.binding.clock.now();
        try {
          await t.pumpWidget(MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthProvider>.value(value: auth),
                ChangeNotifierProvider<WatchSoonController>.value(value: soon),
                Provider<HomeContinueWatchingDataService>.value(
                    value: episodes),
              ],
              child: MaterialApp(
                  theme: AppTheme.darkTheme,
                  builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(disableAnimations: true),
                      child: child!),
                  home: Scaffold(
                      body: SingleChildScrollView(
                          child: HomePersonalSection(
                              latestDiary: null,
                              loading: true,
                              continueWatching: [
                                cached ? quickShow.asCached() : quickShow
                              ],
                              onContinue: (_) {},
                              onLog: (_) {}))))));
          await t.pump();
          expect(soon.loaded, isFalse);
          expect(find.text('The Newsroom'), findsOneWidget);
          final visibleAfter =
              t.binding.clock.now().difference(start).inMilliseconds;
          expect(visibleAfter, 0);
          expect(episodes.reads, 0);
          expect(find.text('Watched S1 E3'),
              cached ? findsNothing : findsOneWidget);

          await t.pump(const Duration(seconds: 4));
          expect(find.text('The Newsroom'), findsOneWidget);
          if (outcome == 'failure') {
            priority.response
                .completeError(StateError('Fictional offline priority'));
          } else {
            priority.response.complete(outcome == 'film' ? [guideAlien] : []);
          }
          await t.pump();
          await t.pump();
          if (outcome == 'film') {
            expect(find.text('You wanted to watch'), findsOneWidget);
            expect(find.text('Alien'), findsOneWidget);
            expect(find.text('The Newsroom'), findsNothing,
                reason:
                    'The personal slot belongs to the explicit film priority');
          } else {
            expect(find.text('The Newsroom'), findsOneWidget);
            expect(find.text('You wanted to watch'), findsNothing);
          }
          expect(episodes.reads, 0);
          expect(t.takeException(), isNull);
          // Timing evidence uses the actual production widgets/controllers and
          // a controlled request delay; it is not a production latency claim.
          debugPrint(jsonEncode({
            'source': cached ? 'cache' : 'network',
            'priorityOutcome': outcome,
            'priorityDelayMs': 4000,
            'tvVisibleAfterMs': visibleAfter,
            'catalogueReads': episodes.reads
          }));
        } finally {
          if (!priority.response.isCompleted) priority.response.complete([]);
          await t.pumpWidget(const SizedBox.shrink());
          soon.dispose();
          auth.dispose();
        }
      });
    }
  }
}
