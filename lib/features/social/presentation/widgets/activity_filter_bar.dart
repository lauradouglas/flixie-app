import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/models/activity_list_item.dart';

enum ActivityFeedFilter {
  all('All'),
  watched('Watched'),
  rated('Rated'),
  reviews('Reviews'),
  watchlists('Watchlists'),
  favourites('Favourites');

  const ActivityFeedFilter(this.label);
  final String label;

  bool matches(ActivityListItem item) => switch (this) {
        ActivityFeedFilter.all => true,
        ActivityFeedFilter.watched =>
          item.type == ActivityListType.movieWatched ||
              item.type == ActivityListType.showWatched ||
              item.type == ActivityListType.showProgress ||
              item.watchLogged,
        ActivityFeedFilter.rated => item.type == ActivityListType.movieRating ||
            item.type == ActivityListType.showRating ||
            item.mediaRating != null,
        ActivityFeedFilter.reviews =>
          item.type == ActivityListType.movieReview ||
              item.type == ActivityListType.showReview ||
              item.reviewData != null,
        ActivityFeedFilter.watchlists =>
          item.type == ActivityListType.movieWatchlist ||
              item.type == ActivityListType.showWatchlist,
        ActivityFeedFilter.favourites =>
          item.type == ActivityListType.favoriteMovie ||
              item.type == ActivityListType.favoriteShow ||
              item.type == ActivityListType.favoritePerson,
      };
}

class ActivityFilterBar extends StatelessWidget {
  const ActivityFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ActivityFeedFilter selected;
  final ValueChanged<ActivityFeedFilter> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 42,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: ActivityFeedFilter.values.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final filter = ActivityFeedFilter.values[index];
            final active = selected == filter;
            return FlixiePill.choice(
                selected: active,
                onSelected: (_) => onChanged(filter),
                showCheckmark: false,
                label: Text(filter == ActivityFeedFilter.favourites
                    ? context.l10n.favourites
                    : filter.label));
          },
        ),
      );
}
