part of 'compact_trending_carousel.dart';

class _Spotlight extends StatelessWidget {
  const _Spotlight(
      {required this.movie,
      required this.rank,
      required this.details,
      required this.carousel,
      required this.measuring});
  final MovieShort movie;
  final Movie? details;
  final int rank;
  final CompactTrendingCarousel carousel;
  final bool measuring;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final more = carousel.onMore;
    final hasTrailer = carousel.onWatch != null &&
        movie.trailer?.key?.trim().isNotEmpty == true;
    final text = Theme.of(context).textTheme;
    final poster = homeRecommendationImageUrl(movie.poster);
    final still = homeBackdropImageUrl(movie, fallback: details?.backdropPath);
    final synopsis = movie.overview?.trim().isNotEmpty == true
        ? movie.overview!.trim()
        : movie.tagline?.trim() ?? '';
    void open() => carousel.onDetails(movie);

    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      final cover = math.min(width * .263, 124.0);
      final banner = math.min(width * .53, 270.0);
      final stack = width < MediaQuery.textScalerOf(context).scale(14) * 20;
      final art = measuring ? null : carousel.posterImage?.call(movie);
      final showBackdrop = !measuring && TickerMode.valuesOf(context).enabled;
      final landscape =
          showBackdrop ? carousel.backdropImage?.call(movie) : null;
      final inset = SizedBox(
          width: cover,
          height: cover * 1.5,
          child: measuring
              ? null
              : ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: art != null
                      ? Image(image: art, fit: BoxFit.contain)
                      : poster == null
                          ? const _PosterFallback()
                          : CachedNetworkImage(
                              imageUrl: poster,
                              fit: BoxFit.contain,
                              placeholder: (_, __) => const SkeletonBox(),
                              errorWidget: (_, __, ___) =>
                                  const _PosterFallback())));
      final heading =
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(movie.name,
            style: text.titleLarge?.copyWith(
                fontSize: 24, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        _Metadata(movie: movie, details: details)
      ]);
      return Column(
          key: ValueKey('compact-trending-card-${movie.homeKey}'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
                onTap: open,
                onLongPress: more == null ? null : () => more(movie),
                behavior: HitTestBehavior.opaque,
                child: Stack(children: [
                  SizedBox(
                      width: width,
                      height: banner,
                      child: measuring
                          ? null
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                    colors.secondary.withValues(alpha: .28),
                                    colors.primary.withValues(alpha: .24)
                                  ])),
                              child: Stack(fit: StackFit.expand, children: [
                                if (landscape != null)
                                  Image(image: landscape, fit: BoxFit.cover)
                                else if (showBackdrop && still != null)
                                  CachedNetworkImage(
                                      imageUrl: still,
                                      fit: BoxFit.cover,
                                      fadeInDuration: Duration.zero,
                                      fadeOutDuration: Duration.zero,
                                      errorWidget: (_, __, ___) =>
                                          const SizedBox.shrink()),
                                DecoratedBox(
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                      colors.surface.withValues(alpha: 0),
                                      colors.surface
                                    ],
                                            stops: const [
                                      .52,
                                      1
                                    ])))
                              ]))),
                  Padding(
                      padding:
                          EdgeInsets.fromLTRB(16, banner - cover * .75, 16, 0),
                      child: stack
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  inset,
                                  const SizedBox(height: 8),
                                  heading
                                ])
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                  inset,
                                  const SizedBox(width: 14),
                                  Expanded(
                                      child: Padding(
                                          padding: EdgeInsets.only(
                                              top: cover * .75 + 2),
                                          child: heading))
                                ])),
                  if (!measuring && (more != null || hasTrailer))
                    PositionedDirectional(
                      end: 8,
                      top: 4,
                      child: IconButton.filled(
                        key: ValueKey('home-pick-options-${movie.homeKey}'),
                        tooltip: more != null
                            ? 'Options for ${movie.name}'
                            : 'Trailer for ${movie.name}',
                        style: IconButton.styleFrom(
                            backgroundColor:
                                FlixieColors.navy.withValues(alpha: .9),
                            foregroundColor: Colors.white),
                        onPressed: () => (more ?? carousel.onTrailer)(movie),
                        icon: Icon(more != null
                            ? Icons.more_horiz
                            : Icons.play_arrow_rounded),
                      ),
                    ),
                  if (!measuring)
                    PositionedDirectional(
                        start: 12,
                        top: 12,
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                color: FlixieColors.navy.withValues(alpha: .90),
                                borderRadius: BorderRadius.circular(8)),
                            child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.trending_up,
                                          size: 16,
                                          color: FlixieColors.primaryTint),
                                      const SizedBox(width: 6),
                                      Text('No. $rank today',
                                          style: text.bodySmall?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700))
                                    ]))))
                ])),
            if (synopsis.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: InkWell(
                      onTap: open,
                      child: Text(synopsis,
                          maxLines: stack ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                              fontSize: 12,
                              height: 1.5,
                              color: colors.light)))),
            if (box.hasBoundedHeight) const Spacer(),
          ]);
    });
  }
}

/// One action row for the selected film. Measuring the chart must not build
/// controls or issue image requests for every hidden page.
class _SpotlightActions extends StatelessWidget {
  const _SpotlightActions({required this.movie, required this.carousel});
  final MovieShort movie;
  final CompactTrendingCarousel carousel;
  @override
  Widget build(BuildContext context) {
    final saved = carousel.savedIds.contains(movie.homeKey);
    final pending = carousel.pendingIds.contains(movie.homeKey);
    final watch = carousel.onWatch;
    if (watch != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: InspirationActions(minRowWidth: 284, children: [
          HomeSaveButton(
            key: ValueKey('home-pick-save-${movie.homeKey}'),
            saved: saved,
            onSave: pending ? null : () => carousel.onSave(movie),
          ),
          FilledButton.icon(
            onPressed: () => watch(movie),
            style: InspirationActions.style(context),
            icon: const Icon(Icons.live_tv_outlined, size: 17),
            label: const Text('Where to watch', textAlign: TextAlign.center),
          ),
        ]),
      );
    }
    final trailer = movie.trailer?.key?.trim().isNotEmpty == true;
    void open() => carousel.onDetails(movie);
    return Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final available = box.maxWidth / scale;
          const minRowWidth = 240.0;
          final compact = available >= minRowWidth && available < 298;
          // At accessibility sizes keep the stacked controls in place as the
          // chart moves between entries with and without a trailer.
          final reserveTrailer = available < minRowWidth &&
              carousel.movies
                  .take(12)
                  .any((item) => item.trailer?.key?.trim().isNotEmpty == true);
          return InspirationActions(minRowWidth: minRowWidth, children: [
            if (trailer || reserveTrailer)
              Tooltip(
                  message: trailer
                      ? 'Trailer for ${movie.name}'
                      : 'No trailer available',
                  child: FilledButton.icon(
                      style: InspirationActions.style(context, primary: true),
                      onPressed:
                          trailer ? () => carousel.onTrailer(movie) : null,
                      icon: compact
                          ? null
                          : const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Trailer'))),
            Tooltip(
                message: saved
                    ? 'Remove ${movie.name} from watchlist'
                    : 'Save ${movie.name}',
                child: FilledButton.icon(
                    style: InspirationActions.style(context, primary: !trailer),
                    onPressed: pending ? null : () => carousel.onSave(movie),
                    icon: compact
                        ? null
                        : pending
                            ? const SizedBox.square(
                                dimension: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Icon(
                                saved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_add_outlined,
                                size: 17),
                    label: Text(saved ? 'Saved' : 'Save'))),
            Tooltip(
                message: 'Details for ${movie.name}',
                child: FilledButton.icon(
                    style: InspirationActions.style(context),
                    onPressed: open,
                    iconAlignment: IconAlignment.end,
                    icon: compact
                        ? null
                        : const Icon(Icons.chevron_right, size: 17),
                    label: const Text('Details')))
          ]);
        }));
  }
}

class _Metadata extends StatelessWidget {
  const _Metadata({required this.movie, required this.details});
  final MovieShort movie;
  final Movie? details;

  @override
  Widget build(BuildContext context) {
    final hidden = hideMovieRatings(context, movie.id, isShow: movie.isShow);
    final year =
        RegExp(r'\b\d{4}\b').firstMatch(movie.releaseDate ?? '')?.group(0);
    final runtime = movie.runtime ?? details?.runtime ?? 0;
    final genre =
        movie.genres.firstOrNull ?? details?.genres?.firstOrNull?.name.trim();
    final score = movie.voteAverage ?? details?.tmdbVoteAverage;
    if (!hidden &&
        (score == null || score <= 0) &&
        runtime == 0 &&
        genre == null) {
      return HomeTitleMetadata(movie);
    }
    final pieces = [
      if (year != null) year,
      if (movie.isShow) 'TV',
      if (runtime > 0)
        [
          if (runtime >= 60) '${runtime ~/ 60}h',
          if (runtime % 60 > 0) '${runtime % 60}m'
        ].join(' '),
      if (genre != null && genre.isNotEmpty && genre != 'Unknown')
        genre == 'Science Fiction' ? 'Sci-Fi' : genre,
    ];
    // Leave space for the optional runtime and genre before artwork arrives.
    final lineHeight = MediaQuery.textScalerOf(context).scale(12) * 1.5;
    return ConstrainedBox(
        constraints: BoxConstraints(minHeight: lineHeight * 2 + 2),
        child: DefaultTextStyle(
            style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontSize: 12, height: 1.5, color: context.colors.light),
            child: Wrap(
                spacing: 8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (hidden)
                    const Text('Rate to see score')
                  else if (score != null && score > 0)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.star_rounded,
                          size: 15, color: context.colors.warning),
                      const SizedBox(width: 2),
                      Text(score.toStringAsFixed(1),
                          style: TextStyle(
                              color: context.colors.warning,
                              fontWeight: FontWeight.w800))
                    ]),
                  for (final piece in pieces) Text(piece),
                ])));
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.selected});
  final int count, selected;
  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Trending page ${selected + 1} of $count',
      liveRegion: true,
      child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < count; i++)
              Container(
                  width: i == selected ? 19 : 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                      color: i == selected
                          ? context.colors.primaryText
                          : context.colors.tabBarBorder,
                      borderRadius: BorderRadius.circular(3)))
          ])));
}

class _SpotlightSkeleton extends StatelessWidget {
  const _SpotlightSkeleton();
  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Loading trending titles',
      child: ExcludeSemantics(child: LayoutBuilder(builder: (context, box) {
        final cover = math.min(box.maxWidth * .263, 124.0);
        final banner = math.min(box.maxWidth * .53, 270.0);
        return Column(children: [
          Stack(children: [
            SkeletonBox(height: banner, borderRadius: 14),
            Padding(
                padding: EdgeInsets.fromLTRB(16, banner - cover * .75, 16, 0),
                child:
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  SkeletonBox(
                      width: cover, height: cover * 1.5, borderRadius: 9),
                  const SizedBox(width: 14),
                  const Expanded(
                      child: Column(children: [
                    SkeletonBox(height: 22),
                    SizedBox(height: 8),
                    SkeletonBox(height: 12)
                  ]))
                ]))
          ]),
          const Padding(
              padding: EdgeInsets.all(16), child: SkeletonBox(height: 36)),
          const InspirationActions(minRowWidth: 240, children: [
            SkeletonBox(height: 44),
            SkeletonBox(height: 44),
            SkeletonBox(height: 44)
          ]),
          const SizedBox(height: 16),
          const SkeletonBox(height: 48)
        ]);
      })));
}
