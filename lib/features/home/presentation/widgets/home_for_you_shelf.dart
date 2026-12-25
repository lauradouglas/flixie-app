part of 'home_for_you_carousel.dart';

class _Gallery extends StatelessWidget {
  const _Gallery(
      {required this.movies,
      required this.selected,
      required this.onSelect,
      required this.measuring,
      required this.onOpen,
      required this.onMore,
      required this.posterImage});
  final List<MovieShort> movies;
  final int selected;
  final ValueChanged<int> onSelect;
  final bool measuring;
  final VoidCallback onOpen;
  final VoidCallback? onMore;
  final ImageProvider<Object>? Function(MovieShort)? posterImage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final width = math.min(148.0, box.maxWidth * .315);
        if (measuring) return SizedBox(height: width * 1.5 + 12);
        Widget poster(int index) {
          final current = index == selected;
          final movie = movies[index];
          final size = current ? width : width * .77;
          return Semantics(
              button: true,
              selected: current,
              label: current
                  ? 'Details for ${movie.name}'
                  : 'Select ${movie.name}',
              child: InkWell(
                  key: ValueKey('shelf-poster-${movie.homeKey}'),
                  onTap: current ? onOpen : () => onSelect(index),
                  onLongPress: current ? onMore : null,
                  child: Opacity(
                      opacity: current ? 1 : .76,
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: SizedBox(
                              width: size,
                              height: size * 1.5,
                              child: _Poster(
                                  movie: movie,
                                  image: posterImage?.call(movie)))))));
        }

        return DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                  context.colors.secondary.withValues(alpha: .16),
                  context.colors.surface
                ])),
            child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (movies.length == 3 ||
                      movies.length == 2 && selected == 1) ...[
                    poster((selected - 1) % movies.length),
                    const SizedBox(width: 10)
                  ],
                  poster(selected),
                  if (movies.length == 3 ||
                      movies.length == 2 && selected == 0) ...[
                    const SizedBox(width: 10),
                    poster((selected + 1) % movies.length)
                  ],
                ])));
      });
}

class _ShelfCard extends StatelessWidget {
  const _ShelfCard({required this.card, required this.reasons});
  final HomeForYouCard card;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final movie = card.movie;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final year = DateTime.tryParse(movie.releaseDate ?? '')?.year;
    final metadata =
        [if (year != null) '$year', movie.isShow ? 'TV' : 'Film'].join('  ·  ');
    final reason = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(Icons.auto_awesome_outlined, size: 17, color: colors.warning),
      const SizedBox(width: 6),
      Expanded(
          child: Text(reasons.first,
              style: text.bodySmall?.copyWith(
                  fontSize: 13,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: colors.warning)))
    ]);
    final why = TextButton.icon(
        key: ValueKey('home-pick-why-${movie.homeKey}'),
        style: InspirationActions.link(context),
        onPressed: () => showHomeRecommendationContext(context,
            movie: movie, reasons: reasons),
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.chevron_right, size: 16),
        label: const Text('Why this pick'));
    return Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(builder: (context, box) {
          final stack =
              box.maxWidth < MediaQuery.textScalerOf(context).scale(14) * 22;
          return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                card.gallery!,
                const SizedBox(height: 8),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: InkWell(
                        onTap: card.onOpen,
                        onLongPress: card.onMore,
                        child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              Text(movie.name,
                                  textAlign: TextAlign.center,
                                  style: text.titleMedium?.copyWith(
                                      fontSize: 21,
                                      height: 1.3,
                                      fontWeight: FontWeight.w800)),
                              Text(metadata,
                                  style: text.bodySmall
                                      ?.copyWith(color: colors.light)),
                            ]))),
                Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    child: stack
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [reason, why])
                        : Row(children: [
                            Expanded(child: reason),
                            const SizedBox(width: 10),
                            why
                          ])),
                if (box.hasBoundedHeight) const Spacer(),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HomeRecommendationFriends(
                              movie: movie,
                              reasons: reasons,
                              inline: true,
                              measuring: card.onOpen == null),
                          if (card.saved)
                            Text('In your watchlist',
                                style: text.bodySmall
                                    ?.copyWith(color: colors.primaryText)),
                          Divider(height: 16, color: colors.tabBarBorder),
                          InspirationActions(children: [
                            Semantics(
                                selected: card.saved,
                                child: FilledButton.icon(
                                    key: ValueKey(
                                        'home-pick-save-${movie.homeKey}'),
                                    onPressed:
                                        card.pending ? null : card.onSave,
                                    style: InspirationActions.style(context,
                                        primary: true),
                                    icon: Icon(
                                        card.saved
                                            ? Icons.bookmark_added_outlined
                                            : Icons.bookmark_add_outlined,
                                        size: 18),
                                    label: Text(card.pending
                                        ? 'Saving…'
                                        : card.saved
                                            ? 'Saved'
                                            : 'Save'))),
                            FilledButton.icon(
                                key:
                                    ValueKey('home-pick-seen-${movie.homeKey}'),
                                onPressed: card.onSeen,
                                style: InspirationActions.style(context),
                                icon: Icon(
                                    movie.isShow
                                        ? Icons.tv
                                        : card.watched
                                            ? Icons.replay
                                            : Icons.check_circle_outline,
                                    size: 18),
                                label: Text(movie.isShow
                                    ? 'View show'
                                    : card.watched
                                        ? 'Log again'
                                        : 'Already seen')),
                          ]),
                          Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 10,
                              children: [
                                TextButton.icon(
                                    key: ValueKey(
                                        'home-pick-hide-${movie.homeKey}'),
                                    onPressed: card.onNotInterested,
                                    style: InspirationActions.link(context,
                                        color: colors.light),
                                    icon: const Icon(
                                        Icons.visibility_off_outlined,
                                        size: 17),
                                    label: const Text('Not interested')),
                                TextButton.icon(
                                    key: ValueKey(
                                        'home-pick-details-${movie.homeKey}'),
                                    onPressed: card.onOpen,
                                    style: InspirationActions.link(context),
                                    iconAlignment: IconAlignment.end,
                                    icon: const Icon(Icons.arrow_forward,
                                        size: 16),
                                    label: const Text('Details')),
                              ]),
                        ]))
              ]);
        }));
  }
}

class _ShelfFooter extends StatelessWidget {
  const _ShelfFooter(
      {required this.selected,
      required this.count,
      required this.onSelect,
      required this.onTune});
  final int selected, count;
  final ValueChanged<int> onSelect;
  final VoidCallback onTune;

  @override
  Widget build(BuildContext context) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
                key: const ValueKey('tune-your-picks-entry'),
                onPressed: onTune,
                style: InspirationActions.link(context),
                icon: const Icon(Icons.tune, size: 17),
                label: const Text('Tune your picks')),
            if (count > 1)
              Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                    tooltip: 'Previous recommendation',
                    icon: const Icon(Icons.chevron_left),
                    onPressed:
                        selected > 0 ? () => onSelect(selected - 1) : null),
                Semantics(
                    label: 'For you page ${selected + 1} of $count',
                    excludeSemantics: true,
                    child: Text('${selected + 1} / $count',
                        style: Theme.of(context).textTheme.bodySmall)),
                IconButton(
                    tooltip: 'Next recommendation',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: selected < count - 1
                        ? () => onSelect(selected + 1)
                        : null),
              ])
          ]);
}

class _ShelfSkeleton extends StatelessWidget {
  const _ShelfSkeleton();
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final height = math.min(148.0, box.maxWidth * .315) * 1.5;
        return Column(children: [
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final h in [height * .77, height, height * .77])
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: SkeletonBox(width: h * 2 / 3, height: h))
          ]),
          const SizedBox(height: 12),
          const SkeletonBox(width: 180, height: 24),
          const SizedBox(height: 12),
          const SkeletonBox(height: 40),
          const SizedBox(height: 24),
          const InspirationActions(
              children: [SkeletonBox(height: 44), SkeletonBox(height: 44)]),
          const SizedBox(height: 44)
        ]);
      });
}
