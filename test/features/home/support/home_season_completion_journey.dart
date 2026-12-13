import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_continue_watching_cue.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/presentation/widgets/season_rating_sheet.dart';
import 'package:flixie_app/models/show.dart';
import 'startup_handoff_fixture.dart';

class _FinaleProgress extends HomeContinueWatchingDataService {
  _FinaleProgress(this.fixture);
  final StartupHandoffFixture fixture;
  final writes = <int>[];
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int showId) async =>
      HomeEpisodeSnapshot(TvShow.fromJson(fixture.showDetails!),
          supportsQuickActions: true);
  @override
  Future<String> log(String owner, int showId, int episodeId,
      {DateTime? watchedAt}) async {
    final season = (fixture.showDetails!['seasons'] as List).single as Map;
    final episodes = season['episodes'] as List;
    final episode =
        episodes.cast<Map>().singleWhere((e) => e['id'] == episodeId);
    episode['userState'] = {'watched': true};
    fixture.continuingShows = [];
    writes.add(episodeId);
    return '2026-12-11T12:00:00Z';
  }
}

/// Fictional Sharp Objects progress through the production router and Home.
Future<void> homeSeasonCompletionJourney(WidgetTester t,
    {Size? size,
    double scale = 1,
    bool lowerSection = false,
    Future<void> Function(String stage)? onStage}) async {
  if (size != null) {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }
  final fixture = StartupHandoffFixture()
    ..hasWatchSoon = lowerSection
    ..continuingShows = [
      {
        'showId': 70453,
        'name': 'Sharp Objects',
        'watchedEpisodes': 7,
        'totalEpisodes': 8,
        'completionPercent': 87.5,
      }
    ]
    ..showDetails = {
      'id': 70453,
      'title': 'Sharp Objects',
      'numberOfSeasons': 1,
      'numberOfEpisodes': 8,
      'seasons': [
        {
          'id': 85497,
          'seasonNumber': 1,
          'name': 'Season 1',
          'episodeCount': 8,
          'episodes': [
            for (var i = 1; i <= 8; i++)
              {
                'id': 7000 + i,
                'episodeNumber': i,
                'seasonNumber': 1,
                'name': 'Fictional episode $i',
                'airDate': '2018-08-26',
                'userState': {'watched': i < 8},
              },
          ],
        },
      ],
    }
    ..overallShowRating = {'rating': null, 'recommendation': null}
    ..seasonRatings = {
      'showId': 70453,
      'seasons': [
        {
          'seasonId': 85497,
          'seasonNumber': 1,
          'name': 'Season 1',
          'canRate': true,
          'community': {'average': null, 'count': 0},
          'friends': {'average': null, 'count': 0},
          'userRating': null,
        },
      ],
    };
  await fixture.install();
  final progress = _FinaleProgress(fixture);
  try {
    await t.pumpWidget(Provider<HomeContinueWatchingDataService>.value(
        value: progress, child: fixture.app(reduced: true, textScale: scale)));
    fixture.resolveSession();
    fixture.releaseLibrary();
    fixture.releaseTrending();
    fixture.releasePlans();
    await t.pumpAndSettle();
    final finale = find.text('Watched S1 E8');
    expect(finale, findsOneWidget);
    await t.ensureVisible(finale);
    await t.tap(finale);
    await t.pumpAndSettle();
    expect(progress.writes, [7008]);
    expect(find.byType(HomeContinueWatchingCue), findsNothing);
    final receipt =
        await SeasonRatingReminderStore.shared.pending(fixture.auth.dbUser!.id);
    expect(receipt?.showId, 70453);
    final invitation = find.text('Rate Season 1');
    expect(invitation, findsOneWidget);
    if (scale == 1 &&
        t.view.physicalSize.height / t.view.devicePixelRatio >= 700) {
      expect(invitation.hitTestable(), findsOneWidget,
          reason:
              'The invitation must be visible where Home progress just finished.');
    } else {
      await t.ensureVisible(invitation);
    }
    if (onStage != null) await onStage('home-completed');
    expect(find.byType(SeasonRatingSheet), findsNothing);
    await t.tap(invitation);
    await t.pumpAndSettle();
    expect(find.byType(SeasonRatingSheet), findsOneWidget);
    expect(find.text('Your overall show rating'), findsOneWidget);
    expect(find.text('Rate the show overall'), findsOneWidget);
    if (onStage != null) await onStage('home-editor');
    expect(t.takeException(), isNull);
  } finally {
    await t.pumpWidget(const SizedBox.shrink());
    await fixture.dispose();
    await t.pump();
  }
}
