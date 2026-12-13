import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/features/social/presentation/utils/friend_selection.dart';
import 'package:flixie_app/features/social/data/starred_people.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'movie_social_opinions.dart';

enum FriendActivityTab { all, watched, watchlist, ratings, reviews, lists }

class MovieFriendsSection extends StatelessWidget {
  const MovieFriendsSection(
      {super.key,
      required this.movieId,
      this.isShow = false,
      required this.activities,
      required this.signedIn,
      required this.loading,
      required this.summaryLoaded,
      required this.hasSummary,
      required this.hasError,
      required this.onReload});
  final int movieId;
  final bool isShow;
  final List<MovieFriendActivity> activities;
  final bool signedIn;
  final bool loading;
  final bool summaryLoaded;
  final bool hasSummary;
  final bool hasError;
  final VoidCallback onReload;
  @override
  Widget build(BuildContext context) {
    if (!signedIn) return const SizedBox.shrink();
    if (loading && activities.isEmpty && !summaryLoaded) {
      return const ContentPlaceholder(
          label: 'Loading friend activity', rows: 1);
    }
    if (activities.isEmpty && hasSummary) {
      return const SizedBox.shrink();
    }
    if (activities.isEmpty && hasError) {
      return TextButton.icon(
        onPressed: onReload,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reload friend activity'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Friends',
                style: TextStyle(
                  color: context.colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (activities.isNotEmpty)
              TextButton.icon(
                onPressed: () => _showAllFriendsActivity(context, activities),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.chevron_right_rounded, size: 17),
                label: const Text('View all'),
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.primaryText,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
          ],
        ),
        MovieFriendsRatingSummary(
            activities: activities, movieId: movieId, isShow: isShow),
        const SizedBox(height: 12),
        OpinionGroup(
            children: activities
                .take(5)
                .map((activity) => _compactFriendRow(context, activity))
                .toList()),
      ],
    );
  }

  Widget _buildFriendsSummaryPanel(
      BuildContext context, List<MovieFriendActivity> activities) {
    final ratings = activities
        .map((a) => a.rating)
        .whereType<int>()
        .where((r) => r >= 1 && r <= 10)
        .toList();
    final recommended = activities.where((a) => a.recommended == true).length;
    final watchlisted = activities.where((a) => a.onWatchlist).length;
    final favourites = activities.where((a) => a.favorited).length;
    final stats = <Widget>[
      if (ratings.isNotEmpty &&
          !hideMovieRatings(context, movieId, isShow: isShow))
        _summaryStat(context, Icons.star_rounded, context.colors.warning,
            '${(ratings.reduce((a, b) => a + b) / ratings.length).toStringAsFixed(1)} average'),
      if (recommended > 0)
        _summaryStat(context, Icons.thumb_up_rounded, context.colors.success,
            '$recommended recommend'),
      if (watchlisted > 0)
        _summaryStat(context, Icons.bookmark_rounded, context.colors.warning,
            '$watchlisted watchlisted'),
      if (favourites > 0)
        _summaryStat(context, Icons.favorite_rounded, context.colors.danger,
            '$favourites ${favourites == 1 ? context.l10n.favouriteLowercase : context.l10n.favouritesLowercase}'),
    ];
    if (stats.isEmpty) return const SizedBox.shrink();
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: context.colors.surfaceElevated.withValues(alpha: .5),
            borderRadius: BorderRadius.circular(12)),
        child: LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth >= 280 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18
              ? 2
              : 1;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < stats.length; i += columns) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child:
                        Divider(height: 1, color: context.colors.tabBarBorder),
                  ),
                Row(children: [
                  Expanded(child: stats[i]),
                  if (columns == 2 && i + 1 < stats.length) ...[
                    Container(
                      key: i == 0
                          ? const ValueKey('friends-summary-divider')
                          : null,
                      width: 1,
                      height: 26,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: context.colors.tabBarBorder,
                    ),
                    Expanded(child: stats[i + 1]),
                  ],
                  if (columns == 2 && i + 1 == stats.length)
                    const Expanded(child: SizedBox()),
                ]),
              ],
            ],
          );
        }));
  }

  Widget _summaryStat(
          BuildContext context, IconData icon, Color color, String text) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 21),
        const SizedBox(width: 8),
        Flexible(
            child: Text(text,
                style: TextStyle(fontSize: 14, color: context.colors.light))),
      ]);

  Widget _compactFriendRow(
          BuildContext context, MovieFriendActivity activity) =>
      MovieFriendOpinionRow(
          movieId: movieId,
          isShow: isShow,
          activity: activity,
          onTap: () => context.push('/friends/${activity.userId}'));

  Future<void> _showAllFriendsActivity(
    BuildContext context,
    List<MovieFriendActivity> activities,
  ) {
    var selectedTab = FriendActivityTab.all;
    var query = '';
    final watchedCount = activities.where((item) => item.watched).length;
    final ratedCount = activities.where((item) => item.rating != null).length;
    final recommendCount =
        activities.where((item) => item.recommended == true).length;
    final watchlistCount = activities.where((item) => item.onWatchlist).length;

    return showModalBottomSheet<void>(
      useRootNavigator: true,
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final visible = selectFriends(activities.where((activity) {
            final matchesTab = switch (selectedTab) {
              FriendActivityTab.all => true,
              FriendActivityTab.watched => activity.watched,
              FriendActivityTab.watchlist => activity.onWatchlist,
              FriendActivityTab.ratings => activity.rating != null,
              FriendActivityTab.reviews => activity.recommended == true,
              FriendActivityTab.lists => true,
            };
            return matchesTab;
          }),
              userOf: (f) => FriendshipUser(
                  id: f.userId, username: f.username, firstName: f.firstName),
              starred: StarredPeople.instance.ids,
              query: query);
          final tabs = <(FriendActivityTab, String, int)>[
            (FriendActivityTab.all, 'All', activities.length),
            (FriendActivityTab.watched, 'Watched', watchedCount),
            (FriendActivityTab.ratings, 'Rated', ratedCount),
            (FriendActivityTab.reviews, 'Recommend', recommendCount),
            (FriendActivityTab.watchlist, 'Watchlist', watchlistCount),
          ];

          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(sheetContext).height * .9 -
                        MediaQuery.viewInsetsOf(sheetContext).bottom),
                child: Container(
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                  child: SingleChildScrollView(
                      child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: context.colors.medium,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Friends',
                                style: TextStyle(
                                  color: context.colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            ratedCount == activities.length
                                ? '$ratedCount ${ratedCount == 1 ? 'friend rated' : 'friends rated'} this ${isShow ? 'show' : 'film'}'
                                : '${activities.length} ${activities.length == 1 ? 'friend' : 'friends'} interacted with this ${isShow ? 'show' : 'film'}',
                            style: TextStyle(
                              color: context.colors.medium,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: _buildFriendsSummaryPanel(context, activities),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          onChanged: (value) => setSheetState(
                            () => query = value.trim().toLowerCase(),
                          ),
                          style: TextStyle(
                              color: context.colors.white, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Search friends',
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            prefixIcon: const Icon(Icons.search_rounded),
                            isDense: true,
                            filled: true,
                            fillColor: context.colors.surfaceElevated,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          itemCount: tabs.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 7),
                          itemBuilder: (_, index) {
                            final tab = tabs[index];
                            final selected = selectedTab == tab.$1;
                            return FlixiePill.choice(
                                selected: selected,
                                showCheckmark: false,
                                label: Text('${tab.$2}  ${tab.$3}'),
                                onSelected: (_) =>
                                    setSheetState(() => selectedTab = tab.$1));
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
                        child: visible.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text('No matching friends',
                                    style: TextStyle(
                                        color: context.colors.medium)))
                            : OpinionGroup(
                                framed: false,
                                children: visible
                                    .map((activity) =>
                                        _compactFriendRow(context, activity))
                                    .toList()),
                      ),
                    ],
                  )),
                )),
          );
        },
      ),
    );
  }
}
