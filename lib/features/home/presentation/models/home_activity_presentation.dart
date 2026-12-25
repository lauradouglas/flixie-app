import 'package:flixie_app/models/activity_list_item.dart';
import 'package:intl/intl.dart';

enum HomeActivityKind {
  review,
  rating,
  watch,
  watchlist,
  favourite,
  list,
  plan,
  update
}

/// Presentation of supplied activity evidence; never turns a save into a watch.
class HomeActivityPresentation {
  const HomeActivityPresentation(this.item);
  final ActivityListItem item;
  HomeActivityKind get kind => switch (item.type) {
        ActivityListType.movieReview ||
        ActivityListType.showReview =>
          HomeActivityKind.review,
        ActivityListType.movieRating ||
        ActivityListType.showRating =>
          HomeActivityKind.rating,
        ActivityListType.movieWatched ||
        ActivityListType.showProgress ||
        ActivityListType.showWatched =>
          HomeActivityKind.watch,
        ActivityListType.movieWatchlist ||
        ActivityListType.showWatchlist =>
          HomeActivityKind.watchlist,
        ActivityListType.favoriteMovie ||
        ActivityListType.favoriteShow ||
        ActivityListType.favoritePerson =>
          HomeActivityKind.favourite,
        ActivityListType.movieListAdded => HomeActivityKind.list,
        ActivityListType.watchRequest ||
        ActivityListType.watchRequestSent ||
        ActivityListType.watchRequestAccepted =>
          HomeActivityKind.plan,
        ActivityListType.unknown => HomeActivityKind.update,
      };
  bool get isShow =>
      item.showId != null ||
      const {
        ActivityListType.showReview,
        ActivityListType.showRating,
        ActivityListType.showProgress,
        ActivityListType.showWatched,
        ActivityListType.showWatchlist,
        ActivityListType.favoriteShow,
      }.contains(item.type);
  bool get isPerson => item.type == ActivityListType.favoritePerson;
  String get title => kind == HomeActivityKind.list
      ? _text(item.listName) ?? 'Film list'
      : _text(item.mediaTitle) ??
          (isPerson
              ? 'Person'
              : kind == HomeActivityKind.update
                  ? 'Activity update'
                  : 'View title');
  String? get mediaKind => kind == HomeActivityKind.list
      ? 'Film list'
      : isPerson
          ? 'Person'
          : isShow
              ? 'TV show'
              : item.movieId != null
                  ? 'Film'
                  : null;
  double? get rating {
    if (!const {
      HomeActivityKind.review,
      HomeActivityKind.rating,
      HomeActivityKind.watch
    }.contains(kind)) {
      return null;
    }
    final value = item.mediaRating ??
        (kind == HomeActivityKind.review
            ? item.reviewData?.rating.toDouble()
            : null);
    return value != null && value.isFinite && value >= 0 && value <= 10
        ? value
        : null;
  }

  String get label => switch (kind) {
        HomeActivityKind.review =>
          isShow ? 'Reviewed a show' : 'Reviewed a film',
        HomeActivityKind.rating when item.watchLogged =>
          item.isRewatch ? 'Watched again and rated' : 'Watched and rated',
        HomeActivityKind.rating => isShow ? 'Rated a show' : 'Rated a film',
        HomeActivityKind.watch
            when item.type == ActivityListType.showProgress =>
          item.progressLabel,
        HomeActivityKind.watch when rating != null =>
          item.isRewatch ? 'Watched again and rated' : 'Watched and rated',
        HomeActivityKind.watch => item.isRewatch
            ? 'Watched again'
            : isShow
                ? 'Marked a show watched'
                : 'Logged a watch',
        HomeActivityKind.watchlist => 'Added to watchlist',
        HomeActivityKind.favourite => 'Added to favourites',
        HomeActivityKind.list => item.listAdditionCount == null
            ? 'Added to a list'
            : 'Added ${item.listAdditionCount} ${item.listAdditionCount == 1 ? 'title' : 'titles'} to a list',
        HomeActivityKind.plan => switch (item.type) {
            ActivityListType.watchRequestSent => 'Sent a Watch Plan invitation',
            ActivityListType.watchRequestAccepted => 'Accepted a Watch Plan',
            _ => 'Shared a Watch Plan',
          },
        HomeActivityKind.update => 'Shared an update',
      };
  String get openLabel => switch (kind) {
        HomeActivityKind.review => 'Read review',
        HomeActivityKind.list => 'Open list',
        HomeActivityKind.plan => 'View plan',
        HomeActivityKind.update => 'View update',
        _ => 'View post',
      };
  String? get listPath => kind != HomeActivityKind.list ||
          item.listId == null ||
          item.listOwnerId == null
      ? null
      : Uri(path: '/movie-lists/${item.listId}', queryParameters: {
          'name': item.listName ?? 'List',
          'owner': item.listOwnerId!,
          'isOwner': 'false',
          'canEdit': 'false',
        }).toString();
  bool get hasSpoilers => item.reviewData?.containsSpoilers == true;
  int? get commentCount =>
      (item.commentCount ?? 0) > 0 ? item.commentCount : null;
  String? get listDescription =>
      kind == HomeActivityKind.list ? _excerpt(item.listDescription) : null;

  /// Posting time is separate from the supplied watch date.
  String? postedAgo(DateTime now) {
    final raw = item.createdAt.trim();
    final date = DateTime.tryParse(raw);
    if (date == null || date.isAfter(now.add(const Duration(minutes: 1)))) {
      return null;
    }
    final local = date.toLocal();
    if (raw.length <= 10) return DateFormat('d MMM y').format(local);
    final age = now.difference(date);
    if (age.inMinutes < 1) return 'Just now';
    if (age.inHours < 1) return '${age.inMinutes}m ago';
    if (age.inDays < 1) return '${age.inHours}h ago';
    if (age.inDays < 7) return '${age.inDays}d ago';
    return DateFormat(local.year == now.year ? 'd MMM' : 'd MMM y')
        .format(local);
  }

  String? get reviewTitle => hasSpoilers ? null : _text(item.reviewData?.title);
  String? get reviewExcerpt {
    if (hasSpoilers) return null;
    // The preview's three-line layout handles truncation at the actual width.
    return _text(item.reviewData?.body)?.replaceAll(RegExp(r'\s+'), ' ');
  }

  static String? _excerpt(String? value) {
    final body = _text(value)?.replaceAll(RegExp(r'\s+'), ' ');
    if (body == null) return null;
    final sentenceEnd = RegExp(r'[.!?](?:\s|$)').firstMatch(body)?.end;
    final sentence = sentenceEnd != null && sentenceEnd <= 180
        ? body.substring(0, sentenceEnd).trim()
        : body;
    if (sentence.length <= 180) return sentence;
    final words = sentence.substring(0, 180).lastIndexOf(' ');
    return '${sentence.substring(0, words > 0 ? words : 180).trim()}…';
  }

  List<String> get listPosters => item.listPreviewPosterPaths
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toSet()
      .take(4)
      .toList(growable: false);
  static String? _text(String? value) =>
      value?.trim().isNotEmpty == true ? value!.trim() : null;
}
