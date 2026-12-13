import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/home/data/home_continue_watching_data_service.dart';
import 'package:flixie_app/features/home/models/home_episode_progress.dart';
import 'package:flixie_app/models/show.dart';
import 'home_episode_fixture.dart';
import 'home_recommendation_context_fixture.dart';
import 'startup_handoff_fixture.dart';

class _SpacingEpisodes extends HomeContinueWatchingDataService {
  @override
  Future<HomeEpisodeSnapshot> load(String owner, int id) async =>
      HomeEpisodeSnapshot(
          TvShow(
              id: id,
              name: 'Fictional show $id',
              episodes: episodeFixture().episodes),
          supportsQuickActions: true);
}

Future<StartupHandoffFixture> installHomeSectionSpacing(WidgetTester t,
    {double scale = 1,
    bool light = false,
    Widget Function(Widget)? wrap}) async {
  final f = StartupHandoffFixture()
    ..personalisedPicks = true
    ..continuingShows = [
      for (var i = 0; i < 10; i++)
        {
          'showId': 15621 + i,
          'name': i == 0 ? 'The Newsroom' : 'Fictional show ${i + 1}',
          'watchedEpisodes': 2,
          'totalEpisodes': 10,
          'completionPercent': 20,
        }
    ];
  await f.install();
  f.recommendationPicks = [
    {...recommendationWithFriends(3).toJson(), 'posterPath': f.poster('alien')},
    {'id': 666277, 'title': 'Past Lives', 'posterPath': f.poster('past-lives')},
    {
      'id': 120467,
      'title': 'The Grand Budapest Hotel',
      'posterPath': f.poster('grand-budapest')
    },
  ];
  f.diaryEntries = [
    {
      'id': 'fictional-spacing-diary',
      'userId': f.session.identity.uid,
      'movieId': 348,
      'removed': false,
      'watchedAt': DateTime.now().toIso8601String(),
      'rating': 8,
      'notes': 'Still holds up. A film night worth remembering.',
      'movie': {'id': 348, 'title': 'Alien', 'posterPath': f.poster('alien')},
    }
  ];
  final app = Provider<HomeContinueWatchingDataService>(
      create: (_) => _SpacingEpisodes(),
      child: f.app(textScale: scale, light: light, reduced: true));
  await t.pumpWidget(wrap?.call(app) ?? app);
  f.resolveSession();
  f.releaseLibrary();
  f.releaseTrending();
  f.releasePlans();
  for (var i = 0; i < 25; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  final forYou = find.byKey(const ValueKey('home-discovery-forYou'));
  await t.ensureVisible(forYou);
  await t.pumpAndSettle();
  await t.tap(forYou);
  await t.pumpAndSettle();
  return f;
}
