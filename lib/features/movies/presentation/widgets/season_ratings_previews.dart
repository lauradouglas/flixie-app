import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/season_rating.dart';
import 'season_rating_sheet.dart';
import 'season_ratings_section.dart';

const seasonRatingsPreviewData = SeasonRatings(showId: 15621, seasons: [
  SeasonRating(
      seasonId: 1,
      seasonNumber: 1,
      name: 'Season 1',
      canRate: true,
      community: SeasonScore(average: 8.9, count: 124),
      friends: SeasonScore(average: 9, count: 6),
      userRating: 8.5),
  SeasonRating(
      seasonId: 2,
      seasonNumber: 2,
      name: 'Season 2',
      canRate: true,
      community: SeasonScore(average: 7.8, count: 96),
      friends: SeasonScore(average: 8, count: 5),
      userRating: 7.5),
  SeasonRating(
      seasonId: 3,
      seasonNumber: 3,
      name: 'Season 3',
      canRate: true,
      community: SeasonScore(average: 6.2, count: 42),
      friends: SeasonScore(average: 6.5, count: 3)),
]);

@Preview(
    name: 'Season curve · phone', group: 'TV ratings', size: Size(390, 844))
@Preview(
    name: 'Season curve · tablet', group: 'TV ratings', size: Size(820, 1000))
@Preview(
    name: 'Season curve · large text',
    group: 'TV ratings',
    size: Size(320, 760),
    textScaleFactor: 2)
Widget seasonRatingsPreview() => const SeasonRatingsPreview();

/// Fictional ratings and counts, with local-only saves. No accounts or network.
class SeasonRatingsPreview extends StatefulWidget {
  const SeasonRatingsPreview({super.key});
  @override
  State<SeasonRatingsPreview> createState() => _SeasonRatingsPreviewState();
}

class _SeasonRatingsPreviewState extends State<SeasonRatingsPreview> {
  SeasonRatings _data = seasonRatingsPreviewData;
  Future<void> _rate(SeasonRating season) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => SeasonRatingSheet(
          showTitle: 'The Newsroom',
          seasonNumber: season.seasonNumber,
          initialRating: season.userRating,
          overallRating: 8,
          onSave: (value) async => setState(
              () => _data = _data.withRating(season.seasonNumber, value))));
  @override
  Widget build(BuildContext context) => Theme(
      data: Theme.of(context).brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: AppBar(title: const Text('The Newsroom')),
          body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Overall FlixiScore · 8.1',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Text('Your show rating · 8 / 10'),
                    const SizedBox(height: 24),
                    SeasonRatingsSection(
                        data: _data,
                        loading: false,
                        failed: false,
                        signedIn: true,
                        onRetry: () {},
                        onRate: _rate),
                    const SizedBox(height: 20),
                    const Text('Illustrative season ratings · offline preview'),
                  ]))));
}
