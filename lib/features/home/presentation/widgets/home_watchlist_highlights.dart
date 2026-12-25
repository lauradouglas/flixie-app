part of 'home_watchlist_film_card.dart';

class _WatchlistHighlights extends StatelessWidget {
  const _WatchlistHighlights({required this.rail});
  final HomeWatchlistFilmRail rail;
  @override
  Widget build(BuildContext context) {
    final items = rail.picks.take(3).toList(growable: false);
    final pending = rail.loading && items.isEmpty;
    return Semantics(
        label: pending ? 'Loading your watchlist' : null,
        child: Material(
            color: context.colors.surface,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(14),
            child: Column(children: [
              for (var i = 0; i < (pending ? 3 : items.length); i++) ...[
                if (i > 0)
                  Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: context.colors.tabBarBorder),
                _HighlightRow(
                    key: ValueKey(pending
                        ? 'home-watchlist-loading-$i'
                        : 'home-watchlist-card-${items[i].movie.id}'),
                    pick: pending ? null : items[i],
                    lead: i == 0,
                    rail: rail),
              ]
            ])));
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow(
      {super.key, required this.pick, required this.lead, required this.rail});
  final HomeWatchlistPick? pick;
  final bool lead;
  final HomeWatchlistFilmRail rail;
  @override
  Widget build(BuildContext context) {
    final item = pick;
    final cinema = item?.kind == HomeWatchlistKind.cinema;
    final colors = context.colors;
    final accent = cinema ? colors.tertiaryTint : colors.providerIncluded;
    final provider = item?.provider?.trim() ?? '';
    final label = item?.kind == HomeWatchlistKind.free && provider.isNotEmpty
        ? 'Free on $provider'
        : item?.availabilityTitle;
    final action = cinema ? 'Check showtimes' : 'Watch options';
    final icon = cinema
        ? Icons.local_activity_outlined
        : item?.kind == HomeWatchlistKind.free
            ? Icons.play_arrow_outlined
            : Icons.live_tv_outlined;
    void open() => rail.onOpen(item!);
    void choose() => cinema ? rail.onShowtimes(item!) : open();
    return Ink(
        decoration: BoxDecoration(
            gradient: lead
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [accent.withValues(alpha: .15), colors.surface],
                    stops: const [0, .85])
                : null),
        child: Padding(
            padding:
                EdgeInsets.symmetric(horizontal: 16, vertical: lead ? 16 : 12),
            child: LayoutBuilder(builder: (context, box) {
              final stack = box.maxWidth <
                  MediaQuery.textScalerOf(context).scale(14) * (lead ? 17 : 13);
              final width = math.min(
                  lead ? 118.0 : 62.0,
                  box.maxWidth *
                      (stack
                          ? 0.50
                          : lead
                              ? 0.36
                              : 0.26));
              final poster = ClipRRect(
                  borderRadius: BorderRadius.circular(lead ? 9 : 6),
                  child: SizedBox(
                      width: width,
                      height: width * 1.5,
                      child: item == null
                          ? const SkeletonBox()
                          : InkWell(
                              onTap: open,
                              child: _Artwork(
                                  pick: item,
                                  width: width,
                                  image: rail.posterImage?.call(item)))));
              final copy = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item == null) ...[
                      SkeletonBox(height: lead ? 26 : 18),
                      const SizedBox(height: 10),
                      const SkeletonBox(height: 16),
                      const SizedBox(height: 14),
                      SkeletonBox(width: 140, height: lead ? 44 : 20)
                    ] else ...[
                      InkWell(
                          onTap: open,
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.movie.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                fontSize: lead ? 23 : 17,
                                                height: 1.28)),
                                    const SizedBox(height: 5),
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(icon, size: 16, color: accent),
                                          const SizedBox(width: 6),
                                          Expanded(
                                              child: Text(label!,
                                                  style: HomeWatchlistFilmCard
                                                          .availabilityStyle(
                                                              context)
                                                      .copyWith(
                                                          color: accent,
                                                          fontSize: 13)))
                                        ])
                                  ]))),
                      if (lead) const SizedBox(height: 14),
                      Semantics(
                          button: true,
                          label: '$action for ${item.movie.title}',
                          excludeSemantics: true,
                          child: TextButton.icon(
                              key: ValueKey(
                                  'home-availability-${item.movie.id}'),
                              onPressed: choose,
                              iconAlignment: IconAlignment.end,
                              style: lead
                                  ? InspirationActions.style(context,
                                          primary: true)
                                      .copyWith(
                                          textStyle: WidgetStatePropertyAll(
                                              Theme.of(context)
                                                  .textTheme
                                                  .labelLarge
                                                  ?.copyWith(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700)))
                                  : InspirationActions.link(context),
                              icon: Icon(
                                  cinema
                                      ? Icons.north_east
                                      : Icons.chevron_right,
                                  size: 16),
                              label: Text(action)))
                    ]
                  ]);
              return stack
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [poster, const SizedBox(height: 12), copy])
                  : Row(children: [
                      poster,
                      SizedBox(width: lead ? 16 : 14),
                      Expanded(child: copy)
                    ]);
            })));
  }
}
