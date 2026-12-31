import 'package:flixie_app/core/widgets/flixie_adaptive_content.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_poster_rail.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';

import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/features/profile/presentation/widgets/lists_preview_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/continue_watching_carousel.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';

import 'profile_favourites_library.dart';

class ProfileLibraryTab extends StatelessWidget {
  const ProfileLibraryTab(
      {super.key,
      required this.userId,
      this.diaryPreview,
      this.libraryTotals,
      this.historyShortcut,
      this.featuredPeople = const {},
      this.onChoosePerson,
      this.savingPeople = false,
      required this.favoriteMovies,
      required this.favoritePeople,
      required this.favoriteShows,
      required this.activity,
      required this.continueWatching,
      required this.watchProviders,
      required this.loadingExtras,
      required this.failedExtras,
      required this.loadingActivity,
      required this.onRemoveShow,
      required this.onManageProviders,
      required this.onRatings,
      required this.onRetryExtras});
  final String? userId;
  final Widget? diaryPreview, libraryTotals;
  final Map<String, int> featuredPeople;
  final Future<void> Function(String, int?)? onChoosePerson;
  final bool savingPeople;
  final List<dynamic> favoriteMovies, favoritePeople, favoriteShows;
  final List<ActivityListItem> activity;
  final List<ContinueWatchingShow> continueWatching;
  final Widget? historyShortcut;
  final List<WatchProvider> watchProviders;
  final bool loadingExtras, failedExtras, loadingActivity;
  final ValueChanged<ContinueWatchingShow> onRemoveShow;
  final VoidCallback onManageProviders, onRatings, onRetryExtras;
  Widget _libraryRow(BuildContext context,
          {required IconData icon,
          required String label,
          required VoidCallback onPressed}) =>
      Column(children: [
        ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 52,
            leading: Icon(icon, size: 20, color: context.colors.secondary),
            title: Text(label,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: onPressed),
        Divider(height: 1, color: context.colors.tabBarBorder),
      ]);

  @override
  Widget build(BuildContext context) {
    final userId = this.userId;
    final favourites = ProfileFavouritesLibrary(
        afterFilms: libraryTotals,
        featuredPeople: featuredPeople,
        onChoosePerson: onChoosePerson,
        savingPeople: savingPeople,
        movies: favoriteMovies,
        people: favoritePeople,
        shows: favoriteShows);
    final extrasAndLists = <Widget>[
      const SizedBox(height: 20),
      if (historyShortcut != null) historyShortcut!,
      _libraryRow(context,
          icon: Icons.tune,
          label:
              favoriteMovies.isEmpty ? 'Build your taste' : 'Refine your taste',
          onPressed: () => context.push('/build-your-taste')),
      _libraryRow(context,
          icon: Icons.swipe_rounded,
          label: 'Tune your picks',
          onPressed: () => context.push('/tune-your-picks')),
      if (loadingExtras) ...[
        const _ProfileExtrasLoadingIndicator(),
        const SizedBox(height: 20),
      ],
      if (failedExtras)
        TextButton.icon(
            onPressed: onRetryExtras,
            icon: const Icon(Icons.refresh),
            label: const Text('Couldn’t load profile details · Retry')),
      _libraryRow(context,
          icon: Icons.bookmark_outline,
          label: 'Watchlist',
          onPressed: () => context.go('/watchlist')),
      const SizedBox(height: 20),
      if (userId != null) ...[
        ListsPreviewSection(
            userId: userId,
            title: 'Your lists',
            emptyMessage: 'Make a collection for every mood or film night.',
            allowManage: true,
            embedded: true),
        const SizedBox(height: 20),
      ],
    ];
    final recent = <Widget>[
      if (loadingActivity && activity.isEmpty)
        const ContentPlaceholder(
            label: 'Loading recently watched',
            style: ContentPlaceholderStyle.posters)
      else
        _recentlyWatched(context),
      const SizedBox(height: 20),
      if (continueWatching.isNotEmpty) ...[
        _ProfileContinueWatching(
            shows: continueWatching, onRemove: onRemoveShow),
        const SizedBox(height: 20),
      ],
    ];
    final libraryActions = <Widget>[
      _libraryRow(context,
          icon: Icons.rate_review_outlined,
          label: 'Reviews',
          onPressed: () => context.push('/my-reviews')),
      _libraryRow(context,
          icon: Icons.star_outline, label: 'Ratings', onPressed: onRatings),
      const SizedBox(height: 20),
      _WatchProvidersSummary(
          providers: watchProviders, onManage: onManageProviders),
      const SizedBox(height: 16),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 900 ||
          MediaQuery.textScalerOf(context).scale(1) > 1.4) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              favourites,
              if (diaryPreview != null) ...[
                const Divider(height: 40),
                diaryPreview!
              ],
              ...extrasAndLists,
              ...recent,
              ...libraryActions
            ]);
      }
      return FlixieAdaptiveColumns(
        primary: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [favourites, const SizedBox(height: 24), ...recent]),
        secondary: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (diaryPreview != null) diaryPreview!,
              ...extrasAndLists,
              ...libraryActions
            ]),
      );
    });
  }

  Widget _recentlyWatched(BuildContext context) {
    final watches = activity
        .where((item) =>
            !item.removed &&
            (item.type == ActivityListType.movieWatched ||
                item.type == ActivityListType.showWatched ||
                item.watchLogged))
        .toList()
      ..sort((a, b) => (DateTime.tryParse(b.watchedAt ?? b.timestamp) ??
              DateTime(1970))
          .compareTo(
              DateTime.tryParse(a.watchedAt ?? a.timestamp) ?? DateTime(1970)));
    final seen = <String>{};
    final items = <FavouriteDisplayItem>[];
    for (final item in watches) {
      final route = item.showId != null
          ? '/shows/${item.showId}'
          : item.movieId != null
              ? '/movies/${item.movieId}'
              : null;
      if (route == null || !seen.add(route)) continue;
      items.add(FavouriteDisplayItem(
          title: item.mediaTitle ?? 'View title',
          imagePath: item.mediaPosterPath,
          route: route));
      if (items.length == 10) break;
    }
    if (items.isEmpty) {
      return _ProfileEmptyAction(
        icon: Icons.search_rounded,
        title: 'Find your next watch',
        body: 'Search films and shows, or log a past watch.',
        label: 'Explore films & shows',
        onPressed: () => context.push('/search'),
      );
    }
    return FavouritePosterRail(
        title: 'Recently watched',
        items: items,
        previewLimit: 4,
        onSeeAll: () => context.push('/watch-history'));
  }
}

class _ProfileContinueWatching extends StatelessWidget {
  const _ProfileContinueWatching({
    required this.shows,
    required this.onRemove,
  });

  final List<ContinueWatchingShow> shows;
  final ValueChanged<ContinueWatchingShow> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FlixieSectionHeader(
          title: 'Continue watching',
        ),
        const SizedBox(height: 10),
        ContinueWatchingCarousel(
          shows: shows.take(10).toList(),
          contentPadding: EdgeInsets.zero,
          onTap: (show) => context.push(showDetailPath(show.showId)),
          onRemove: onRemove,
        ),
      ],
    );
  }
}

class _ProfileExtrasLoadingIndicator extends StatelessWidget {
  const _ProfileExtrasLoadingIndicator();

  @override
  Widget build(BuildContext context) => const ContentPlaceholder(
      label: 'Loading profile details', style: ContentPlaceholderStyle.compact);
}

class _WatchProvidersSummary extends StatelessWidget {
  const _WatchProvidersSummary({
    required this.providers,
    required this.onManage,
  });

  final List<WatchProvider> providers;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final details = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.live_tv_outlined, color: context.colors.primaryText),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Watch providers',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: context.colors.light,
                        fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    providers.isEmpty
                        ? 'Choose where you stream'
                        : providers
                                .take(3)
                                .map((provider) => provider.providerName)
                                .join(' · ') +
                            (providers.length > 3
                                ? ' +${providers.length - 3}'
                                : ''),
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.colors.light),
                  ),
                ],
              ),
            ),
          ],
        );
        final action =
            TextButton(onPressed: onManage, child: const Text('Manage'));
        if (constraints.maxWidth < 360 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                Align(alignment: Alignment.centerRight, child: action)
              ]);
        }
        return Row(children: [
          Expanded(child: details),
          const SizedBox(width: 8),
          action
        ]);
      }),
    );
  }
}

class _ProfileEmptyAction extends StatelessWidget {
  const _ProfileEmptyAction({
    required this.icon,
    required this.title,
    required this.body,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          key: const ValueKey('profile-find-next-watch'),
          onTap: onPressed,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minLeadingWidth: 20,
          horizontalTitleGap: 12,
          leading: Icon(icon, size: 22, color: context.colors.primaryText),
          title: Text(title,
              style: TextStyle(
                  color: context.colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(body,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.colors.light)),
          ),
          trailing: Icon(Icons.chevron_right,
              size: 20, color: context.colors.primaryText),
        ),
      ),
    );
  }
}
