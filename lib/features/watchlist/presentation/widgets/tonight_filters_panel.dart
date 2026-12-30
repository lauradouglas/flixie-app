import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../domain/release_status.dart';
import '../../models/watchlist_opportunity.dart';
import '../../models/watchlist_filters.dart';
import '../controllers/watchlist_controller.dart';
import '../controllers/watchlist_opportunity_controller.dart';
import 'watchlist_library_switch.dart';
import 'watchlist_artwork.dart';
import 'recommendation_filter_button.dart';

/// Display only applied choices. The filter sheet owns edits until Apply.
class TonightFiltersPanel extends StatelessWidget {
  const TonightFiltersPanel(
      {super.key,
      required this.watchlist,
      required this.opportunities,
      required this.onClear,
      required this.onPick,
      required this.onRemoveOpportunity});
  final WatchlistController watchlist;
  final WatchlistOpportunityController opportunities;
  final VoidCallback onClear, onRemoveOpportunity;
  final VoidCallback? onPick;
  int get count => watchlist.visibleItems.length;
  int? get minutes => watchlist.filters.maxRuntime;
  bool get servicesOnly => watchlist.filters.servicesOnly;
  bool get rentals => watchlist.filters.includeRentals;
  Set<int> get selectedProviders =>
      watchlist.filters.providerIds ?? watchlist.userWatchProviderIds;

  @override
  Widget build(BuildContext context) {
    final f = watchlist.filters;
    final kind = f.opportunity;
    Widget remove(String label, void Function(WatchlistFilters) change) =>
        TextButton.icon(
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4)),
            onPressed: () => watchlist.updateFilters(change),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.close, size: 16),
            label: Text(label));
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (f.activeCount > 0)
            Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (kind != null) ...[
                    TextButton.icon(
                        onPressed: onRemoveOpportunity,
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.close, size: 16),
                        label: Text(
                            '${kind.label} · ${opportunities.count(kind)}')),
                    if (opportunities.loading)
                      const Text('Checking your saved films…')
                    else if (!opportunities.complete(kind))
                      TextButton(
                          onPressed: opportunities.refresh,
                          child:
                              const Text('Some updates couldn’t load · Retry')),
                  ],
                  if (f.servicesOnly)
                    remove(
                        f.providerIds == null
                            ? 'On my services'
                            : 'Services · ${selectedProviders.length}', (f) {
                      f.servicesOnly = false;
                      f.includeRentals = false;
                      f.providerIds = null;
                    }),
                  if (f.release != null)
                    remove(
                        f.release == ReleaseStatus.outNow
                            ? 'Out now'
                            : 'Coming soon',
                        (f) => f.release = null),
                  if (f.tab != 0)
                    remove(
                        f.tab == 3
                            ? 'Watched'
                            : f.tab == 2
                                ? 'Coming soon'
                                : 'Watch now',
                        (f) => f.tab = 0),
                  if (f.maxRuntime != null)
                    remove('Up to ${watchTime(f.maxRuntime!)}',
                        (f) => f.maxRuntime = null),
                  if (f.genre != null) remove(f.genre!, (f) => f.genre = null),
                  if (f.sort != 'recent' && !watchlist.comingSoonOnly)
                    remove(watchlist.sortByLabel(), (f) => f.sort = 'recent'),
                  if (watchlist.comingSoonOnly)
                    Text('Soonest first · $count',
                        style: Theme.of(context).textTheme.bodySmall),
                  if (f.minRating != null)
                    remove('${f.minRating!.round()}+ stars',
                        (f) => f.minRating = null),
                  if (f.year != null) remove('${f.year}', (f) => f.year = null),
                  if (f.friendsOnly)
                    remove('Friends watched', (f) => f.friendsOnly = false),
                  if (f.recommendations != null)
                    RecommendationFilterButton(watchlist: watchlist),
                  if (f.activeCount > 1 || f.recommendations != null)
                    TextButton(
                        onPressed: onClear, child: const Text('Clear filters')),
                ]),
          if (kind == WatchlistOpportunityKind.cinema)
            Text(
                'Cinema releases in ${opportunities.region} in the last 28 days. Check local showtimes.'),
          if (kind == WatchlistOpportunityKind.newOnServices)
            const Text(
                'Confirmed changes on your services in the last 7 days.'),
          if (kind == WatchlistOpportunityKind.onServices)
            Text(
                'Films included with your selected subscriptions in ${opportunities.region}.'),
          DecoratedBox(
              decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: context.colors.tabBarBorder))),
              child: LayoutBuilder(builder: (context, box) {
                final narrow = box.maxWidth < 330;
                return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(spacing: narrow ? 7 : 14, children: [
                        for (final (index, label)
                            in ['All', 'Films', 'Shows'].indexed)
                          LibraryTab(
                              label: label,
                              count: count,
                              selected: f.media == index,
                              fontSize: narrow ? 14 : 15,
                              onTap: () => watchlist
                                  .updateFilters((f) => f.media = index)),
                      ]),
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                  backgroundColor: FlixieColors.primary,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(44, 44),
                                  padding: EdgeInsets.symmetric(
                                      horizontal: narrow ? 9 : 14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              onPressed: onPick,
                              icon: const Icon(Icons.shuffle_rounded, size: 18),
                              label: const Text('Pick one',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)))),
                    ]);
              })),
        ]));
  }
}
