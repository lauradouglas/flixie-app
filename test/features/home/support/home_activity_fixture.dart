import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/review.dart';

ActivityListItem activityFixture(ActivityListType type,
    {bool spoilers = false,
    bool longName = false,
    double? rating,
    bool rewatch = false,
    bool watchLogged = false,
    bool removed = false,
    List<String> posters = const [],
    String createdAt = '2026-11-11T18:00:00Z',
    String? listDescription,
    String? reviewBody,
    int? commentCount,
    List<String> badges = const ['EARLY_ADOPTER']}) {
  final isShow = {
    ActivityListType.showReview,
    ActivityListType.showRating,
    ActivityListType.showWatched,
    ActivityListType.showWatchlist,
    ActivityListType.favoriteShow
  }.contains(type);
  final isReview = type == ActivityListType.movieReview ||
      type == ActivityListType.showReview;
  final isPerson = type == ActivityListType.favoritePerson;
  final isList = type == ActivityListType.movieListAdded;
  return ActivityListItem(
      id: 'fixture-${type.value}',
      userId: 'fictional-robin',
      username: longName ? 'Robin_with_a_long_film_night_username' : 'Robin',
      firstName: 'Robin',
      lastName: 'Demo',
      removed: removed,
      createdAt: createdAt,
      updatedAt: '2026-11-11T18:00:00Z',
      type: type,
      movieId: isShow || isPerson || isList ? null : 348,
      showId: isShow ? 15621 : null,
      personId: isPerson ? 1 : null,
      mediaTitle: isPerson
          ? 'Cillian Murphy'
          : isShow
              ? 'The Newsroom'
              : 'Alien',
      mediaRating: rating,
      watchedAt: rewatch ? '2026-04-03T12:00:00Z' : null,
      watchCount: rewatch ? 3 : null,
      isRewatch: rewatch,
      watchLogged: watchLogged,
      notes: 'PRIVATE DIARY NOTE',
      profileBadges: badges,
      listId: isList ? 'fictional-list' : null,
      listOwnerId: isList ? 'fictional-robin' : null,
      listName: isList ? 'Rainy-night rewatches' : null,
      listDescription: listDescription,
      commentCount: commentCount,
      listAdditionCount: isList ? 2 : null,
      listPreviewPosterPaths: posters,
      reviewData: !isReview
          ? null
          : Review(
              id: 'review',
              userId: 'fictional-robin',
              movieId: isShow ? null : 348,
              showId: isShow ? 15621 : null,
              rating: 9,
              title: 'An unforgettable watch',
              body: reviewBody ??
                  'The atmosphere stays with you. There is so much more to discuss in the full review.',
              upvotes: 0,
              downvotes: 0,
              containsSpoilers: spoilers,
              language: 'en',
              recommended: true,
              createdAt: '2026-11-11',
              updatedAt: '2026-11-11'));
}
