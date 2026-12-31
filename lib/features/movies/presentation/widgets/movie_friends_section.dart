import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/features/social/presentation/utils/friend_selection.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/movies/domain/movie_friend_groups.dart';
import 'movie_friend_preview.dart';
import 'movie_social_opinions.dart';

export 'package:flixie_app/features/movies/domain/movie_friend_groups.dart'
    show FriendActivityTab;

class FriendsHeading extends StatelessWidget {
  const FriendsHeading({super.key, this.action});
  final Widget? action;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text('Friends',
              style: TextStyle(
                  color: context.colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          if (action != null) action!,
        ],
      ));
}

class MovieFriendsSection extends StatelessWidget {
  const MovieFriendsSection(
      {super.key,
      required this.movieId,
      this.movieTitle,
      this.showHeading = true,
      this.onRate,
      this.isShow = false,
      required this.activities,
      required this.signedIn,
      required this.loading,
      required this.summaryLoaded,
      required this.hasSummary,
      required this.hasError,
      required this.onReload});
  final int movieId;
  final String? movieTitle;
  final bool showHeading;
  final VoidCallback? onRate;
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

    final hidden = hideMovieRatings(context, movieId, isShow: isShow);
    final groups = MovieFriendGroups(activities, hideRatings: hidden);
    final people = groups.friends;
    final large = !isShow && people.length > 3;
    final viewAll = TextButton.icon(
      onPressed: () => _showAllFriendsActivity(context),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.chevron_right_rounded, size: 17),
      label: Text(large ? 'View all ${people.length}' : 'View all'),
      style: TextButton.styleFrom(
        foregroundColor: context.colors.primaryText,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, 48),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeading)
          FriendsHeading(action: people.isNotEmpty ? viewAll : null),
        if (large)
          MovieFriendPreview(
              groups: groups,
              onRate: onRate,
              onRatings: () => _showAllFriendsActivity(context, ratings: true),
              onActivity: (tab) =>
                  _showAllFriendsActivity(context, initial: tab))
        else ...[
          MovieFriendsRatingSummary(
              activities: people, movieId: movieId, isShow: isShow),
          const SizedBox(height: 12),
          OpinionGroup(
              children: people
                  .take(5)
                  .map((activity) => _compactFriendRow(context, activity))
                  .toList()),
        ],
        if (!showHeading && people.isNotEmpty)
          Align(alignment: AlignmentDirectional.centerEnd, child: viewAll),
      ],
    );
  }

  Widget _buildFriendsSummaryPanel(
      BuildContext context, MovieFriendGroups groups) {
    final recommended = groups.tabs[FriendActivityTab.recommend]!.length;
    final watchlisted = groups.tabs[FriendActivityTab.watchlist]!.length;
    final favourites = groups.tabs[FriendActivityTab.favourites]!.length;
    final stats = <Widget>[
      if (groups.average case final average?)
        _summaryStat(context, Icons.star_rounded, context.colors.warning,
            '${average.toStringAsFixed(1)} average'),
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

  Widget _compactFriendRow(BuildContext context, MovieFriendActivity activity,
          {BuildContext? sheet}) =>
      MovieFriendOpinionRow(
          movieId: movieId,
          isShow: isShow,
          activity: activity,
          onTap: () {
            if (sheet != null) Navigator.pop(sheet);
            if (context.mounted) context.push('/friends/${activity.userId}');
          });

  Future<void> _showAllFriendsActivity(BuildContext context,
      {FriendActivityTab initial = FriendActivityTab.all,
      bool ratings = false}) {
    var selectedTab = initial;
    var query = '';
    var limit = 30;
    final viewerId = context.read<MovieRatingPrivacy?>()?.userId;
    FriendScoreGroup? selectedScore;
    late final visibleGroups =
        MovieFriendGroups(activities, hideRatings: false);
    late final privateGroups = MovieFriendGroups(activities, hideRatings: true);
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          if (!context.mounted ||
              sheetContext.watch<MovieRatingPrivacy?>()?.userId != viewerId) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (sheetContext.mounted &&
                  ModalRoute.isCurrentOf(sheetContext) == true) {
                Navigator.pop(sheetContext);
              }
            });
            return const SizedBox.shrink();
          }
          final hidden =
              hideMovieRatings(sheetContext, movieId, isShow: isShow);
          final groups = hidden ? privateGroups : visibleGroups;
          final people = groups.friends;
          final ratedCount = groups.rated.length;
          final showingRatings = ratings && !hidden;
          final score = hidden ? null : selectedScore;
          final members = score?.friends ?? groups.tabs[selectedTab]!;
          final all = score == null && selectedTab == FriendActivityTab.all;
          final visible = selectFriends(members,
              userOf: (f) => FriendshipUser(
                  id: f.userId, username: f.username, firstName: f.firstName),
              query: query);
          final labels = {
            FriendActivityTab.all: 'All',
            FriendActivityTab.watched: 'Watched',
            FriendActivityTab.ratings: 'Rated',
            FriendActivityTab.recommend: 'Recommend',
            FriendActivityTab.watchlist: 'Watchlist',
            if (!isShow) ...{
              FriendActivityTab.favourites: context.l10n.favourites,
              FriendActivityTab.rewatched: 'Rewatched',
              FriendActivityTab.reviews: 'Reviews',
            }
          };
          final tabs = [
            for (final tab in {initial, ...labels.keys})
              if (tab == FriendActivityTab.all || groups.tabs[tab]!.isNotEmpty)
                (tab, labels[tab]!, groups.tabs[tab]!.length)
          ];
          void openPeople(FriendScoreGroup? filter) {
            setSheetState(() {
              selectedScore = filter;
              selectedTab = FriendActivityTab.all;
              ratings = false;
              query = '';
              limit = 30;
            });
          }

          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: (MediaQuery.sizeOf(sheetContext).height * .9 -
                            MediaQuery.viewInsetsOf(sheetContext).bottom)
                        .clamp(0.0, double.infinity)),
                child: Container(
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                  child: SafeArea(
                      top: false,
                      child: SingleChildScrollView(
                          key: ValueKey(showingRatings),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 40,
                                height: 4,
                                margin:
                                    const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: context.colors.medium,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
                                child: Row(
                                  children: [
                                    if (score != null)
                                      IconButton(
                                          tooltip: 'Back to ratings',
                                          onPressed: () => setSheetState(() {
                                                ratings = true;
                                                selectedScore = null;
                                                query = '';
                                              }),
                                          icon: const Icon(
                                              Icons.arrow_back_rounded)),
                                    Expanded(
                                      child: Text(
                                        showingRatings
                                            ? 'Friends’ ratings'
                                            : score == null
                                                ? 'Friends'
                                                : 'Friends · ${scoreLabel(score)}',
                                        style: TextStyle(
                                          color: context.colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () =>
                                          Navigator.pop(sheetContext),
                                      icon: const Icon(Icons.close_rounded),
                                    ),
                                  ],
                                ),
                              ),
                              if (showingRatings)
                                MovieFriendRatings(
                                    groups: groups,
                                    title: movieTitle,
                                    onScore: openPeople,
                                    onAll: () => openPeople(null))
                              else ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      !all
                                          ? [
                                              if (movieTitle?.isNotEmpty ==
                                                  true)
                                                movieTitle!,
                                              '${members.length} ${members.length == 1 ? 'friend' : 'friends'}'
                                            ].join(' · ')
                                          : ratedCount == people.length
                                              ? '$ratedCount ${ratedCount == 1 ? 'friend rated' : 'friends rated'} this ${isShow ? 'show' : 'film'}'
                                              : '${people.length} ${people.length == 1 ? 'friend' : 'friends'} interacted with this ${isShow ? 'show' : 'film'}',
                                      style: TextStyle(
                                        color: context.colors.medium,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                if (all) ...[
                                  const SizedBox(height: 12),
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                      child: _buildFriendsSummaryPanel(
                                          sheetContext, groups)),
                                ],
                                const SizedBox(height: 12),
                                Padding(
                                  key: const ValueKey('movie-friend-search'),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  child: TextField(
                                    onChanged: (value) => setSheetState(
                                      () {
                                        query = value.trim().toLowerCase();
                                        limit = 30;
                                      },
                                    ),
                                    style: TextStyle(
                                        color: context.colors.white,
                                        fontSize: 14),
                                    decoration: InputDecoration(
                                      hintText: 'Search friends',
                                      border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide.none),
                                      focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          borderSide: BorderSide.none),
                                      prefixIcon:
                                          const Icon(Icons.search_rounded),
                                      isDense: true,
                                      filled: true,
                                      fillColor: context.colors.surfaceElevated,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: MediaQuery.textScalerOf(sheetContext)
                                          .scale(14) +
                                      34,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    itemCount: tabs.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 7),
                                    itemBuilder: (_, index) {
                                      final tab = tabs[index];
                                      final selected = score == null &&
                                          selectedTab == tab.$1;
                                      return FlixiePill.choice(
                                          selected: selected,
                                          showCheckmark: false,
                                          label: Text('${tab.$2}  ${tab.$3}'),
                                          onSelected: (_) => setSheetState(() {
                                                selectedTab = tab.$1;
                                                selectedScore = null;
                                                limit = 30;
                                              }));
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(0, 0, 0, 16),
                                  child: visible.isEmpty
                                      ? Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Text('No matching friends',
                                              style: TextStyle(
                                                  color:
                                                      context.colors.medium)))
                                      : OpinionGroup(
                                          framed: false,
                                          children: visible
                                              .take(limit)
                                              .map((activity) =>
                                                  _compactFriendRow(
                                                      context, activity,
                                                      sheet: sheetContext))
                                              .toList()),
                                ),
                                if (visible.length > limit)
                                  TextButton(
                                      onPressed: () =>
                                          setSheetState(() => limit += 30),
                                      child: const Text('Show more friends')),
                              ],
                            ],
                          ))),
                )),
          );
        },
      ),
    );
  }
}
