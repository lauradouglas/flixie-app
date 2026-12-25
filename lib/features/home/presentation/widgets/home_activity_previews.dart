import 'package:flixie_app/models/show_episode_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/review.dart';
import 'package:flixie_app/models/activity_reaction.dart';
import 'package:flixie_app/features/profile/presentation/widgets/activity_reaction_controls.dart';
import 'home_community_preview.dart';

/// Offline examples of every activity type; no live identity or network artwork.
@Preview(
    name: 'Story cards · all activities',
    group: 'Home activity',
    size: Size(390, 844))
@Preview(
    name: 'Story cards · small phone, doubled text',
    group: 'Home activity',
    size: Size(320, 568),
    textScaleFactor: 2)
@Preview(
    name: 'Story cards · light',
    group: 'Home activity',
    size: Size(390, 844),
    brightness: Brightness.light)
Widget homePeopleActivityPreview() => Builder(
    builder: (context) => Theme(
          data: Theme.of(context).brightness == Brightness.light
              ? AppTheme.lightTheme
              : AppTheme.darkTheme,
          child: Scaffold(
              body: SafeArea(
                  child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              for (final type in ActivityListType.values)
                HomeCommunityPreview(
                    item: _example(type),
                    onOpen: () {},
                    onProfile: () {},
                    onComments: () {},
                    reactionControls: ActivityReactionControls(
                        reactions: const ActivityReactionSummary(
                            counts: {'❤️': 3, '😂': 1}),
                        busy: false,
                        onReact: (_) {},
                        onSelected: (_) {})),
            ]),
          ))),
        ));

ActivityListItem _example(ActivityListType type) {
  final show = {
    ActivityListType.showReview,
    ActivityListType.showRating,
    ActivityListType.showProgress,
    ActivityListType.showWatched,
    ActivityListType.showWatchlist,
    ActivityListType.favoriteShow
  }.contains(type);
  final review = type == ActivityListType.movieReview ||
      type == ActivityListType.showReview;
  final person = type == ActivityListType.favoritePerson;
  return ActivityListItem(
    id: 'fictional-${type.name}',
    userId: 'fictional-jamie',
    username: 'Jamie',
    firstName: 'Jamie',
    lastName: 'Demo',
    removed: false,
    createdAt: '2026-11-12',
    updatedAt: '2026-11-12',
    type: type,
    episodeProgress: type == ActivityListType.showProgress
        ? const ShowEpisodeProgress(2, 4)
        : null,
    profileBadges: const ['EARLY_ADOPTER'],
    movieId: show || person ? null : 348,
    showId: show ? 15621 : null,
    personId: person ? 1 : null,
    mediaTitle: person
        ? 'Cillian Murphy'
        : show
            ? 'The Newsroom'
            : 'Alien',
    mediaRating: type == ActivityListType.movieRating ||
            type == ActivityListType.showRating
        ? 8
        : null,
    watchedAt: '2026-11-11',
    listName: 'Rainy-night rewatches',
    listDescription: 'For quiet evenings with a familiar favourite.',
    commentCount: review ? 2 : null,
    listAdditionCount: 4,
    reviewData: review
        ? Review(
            id: 'fictional-review',
            userId: 'fictional-jamie',
            movieId: show ? null : 348,
            showId: show ? 15621 : null,
            rating: 9,
            title: 'An unforgettable watch',
            body: 'The atmosphere stays with you. More in the full review.',
            upvotes: 0,
            downvotes: 0,
            containsSpoilers: show,
            language: 'en',
            recommended: true,
            createdAt: '2026-11-12',
            updatedAt: '2026-11-12')
        : null,
  );
}
