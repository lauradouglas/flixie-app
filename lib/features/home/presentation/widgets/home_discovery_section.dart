import 'home_tablet_layout.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/models/movie_short.dart';

enum HomeDiscoveryTab { trending, forYou }

/// One place to browse existing Home sources. Choosing a tab performs no write.
class HomeDiscoverySection extends StatefulWidget {
  const HomeDiscoverySection(
      {super.key,
      required this.hasPersonalPicks,
      this.hasTrending = true,
      required this.forYou,
      required this.trending,
      required this.onBrowse,
      this.onChanged,
      this.onTune,
      this.forYouRequest = 0});
  final bool hasPersonalPicks, hasTrending;
  final VoidCallback? onTune;
  final int forYouRequest;
  final WidgetBuilder forYou, trending;
  final ValueChanged<HomeDiscoveryTab> onBrowse;
  final ValueChanged<HomeDiscoveryTab>? onChanged;
  @override
  State<HomeDiscoverySection> createState() => _HomeDiscoverySectionState();
}

class _HomeDiscoverySectionState extends State<HomeDiscoverySection> {
  late HomeDiscoveryTab _selected;
  @override
  void initState() {
    super.initState();
    _selected = (widget.forYouRequest > 0 ||
            (!widget.hasTrending && widget.hasPersonalPicks))
        ? HomeDiscoveryTab.forYou
        : HomeDiscoveryTab.trending;
  }

  @override
  void didUpdateWidget(covariant HomeDiscoverySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.forYouRequest != widget.forYouRequest) {
      _selected = HomeDiscoveryTab.forYou;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final inset = HomeTabletLayout.active(context) ? 0.0 : 20.0;
    return Padding(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DecoratedBox(
              decoration: BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: context.colors.tabBarBorder))),
              child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(spacing: 20, children: [
                      for (final tab in HomeDiscoveryTab.values)
                        Semantics(
                            selected: selected == tab,
                            button: true,
                            child: InkWell(
                                key: ValueKey('home-discovery-${tab.name}'),
                                onTap: () {
                                  setState(() => _selected = tab);
                                  widget.onChanged?.call(tab);
                                },
                                child: Container(
                                    constraints:
                                        const BoxConstraints(minHeight: 48),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    decoration: BoxDecoration(
                                        border: Border(
                                            bottom: BorderSide(
                                                color: selected == tab
                                                    ? context.colors.primaryText
                                                    : Colors.transparent,
                                                width: 3))),
                                    child: Text(
                                        tab == HomeDiscoveryTab.forYou
                                            ? 'For you'
                                            : 'Trending',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 19,
                                            letterSpacing: -.5,
                                            color: selected == tab
                                                ? context.colors.textPrimary
                                                : context.colors.medium))))),
                    ]),
                    TextButton.icon(
                        onPressed: () => widget.onBrowse(selected),
                        icon: const Icon(Icons.chevron_right, size: 16),
                        iconAlignment: IconAlignment.end,
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        label: const Text('See all')),
                  ])),
          const SizedBox(height: 20),
          if (selected == HomeDiscoveryTab.forYou && widget.onTune != null)
            Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    key: const ValueKey('tune-your-picks-entry'),
                    onPressed: widget.onTune,
                    icon: const Icon(Icons.swipe_rounded, size: 19),
                    label: const Text('Tune your picks'))),
          for (final tab in HomeDiscoveryTab.values)
            Offstage(
                offstage: selected != tab,
                child: TickerMode(
                    enabled: selected == tab,
                    child: Builder(
                        builder: switch (tab) {
                      HomeDiscoveryTab.forYou => widget.forYou,
                      HomeDiscoveryTab.trending => widget.trending,
                    }))),
        ]));
  }
}

/// Complete portrait artwork and wrapping titles; never a cropped hero banner.
class HomeFilmGrid extends StatelessWidget {
  const HomeFilmGrid(
      {super.key,
      required this.movies,
      required this.onOpen,
      this.onMore,
      this.onSave,
      this.savedIds = const {},
      this.pendingIds = const {},
      this.loading = false,
      this.cardKeys = const []});
  final List<MovieShort> movies;
  final bool loading;
  final void Function(MovieShort movie, int index) onOpen;
  final void Function(MovieShort movie, int index)? onMore;
  final ValueChanged<MovieShort>? onSave;
  final Set<int> savedIds, pendingIds;
  final List<GlobalKey> cardKeys;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scaled = MediaQuery.textScalerOf(context).scale(14);
        final columns = scaled > 23 ? (box.maxWidth < 350 ? 1 : 2) : 3;
        final width = (box.maxWidth - (columns - 1) * 12) / columns;
        final items = movies.take(3).toList(growable: false);
        return Wrap(spacing: 12, runSpacing: 18, children: [
          for (var i = 0;
              i < (loading && items.isEmpty ? 3 : items.length);
              i++)
            SizedBox(
                key: i < cardKeys.length ? cardKeys[i] : null,
                width: width,
                child: loading && items.isEmpty
                    ? Column(children: [
                        SkeletonBox(
                            width: width, height: width * 1.5, borderRadius: 9),
                        const SizedBox(height: 10),
                        SkeletonBox(width: width, height: 18),
                      ])
                    : _Film(
                        movie: items[i],
                        width: width,
                        onOpen: () => onOpen(items[i], i),
                        saved: savedIds.contains(
                            items[i].isShow ? -items[i].id : items[i].id),
                        saving: pendingIds.contains(
                            items[i].isShow ? -items[i].id : items[i].id),
                        onSave: onSave == null ? null : () => onSave!(items[i]),
                        onMore: onMore == null
                            ? null
                            : () => onMore!(items[i], i))),
        ]);
      });
}

class _Film extends StatelessWidget {
  const _Film(
      {required this.movie,
      required this.width,
      required this.onOpen,
      required this.saved,
      required this.saving,
      this.onSave,
      this.onMore});
  final MovieShort movie;
  final double width;
  final VoidCallback onOpen;
  final VoidCallback? onMore;
  final VoidCallback? onSave;
  final bool saved, saving;
  @override
  Widget build(BuildContext context) {
    final path = movie.poster;
    final date = DateTime.tryParse(movie.releaseDate ?? '');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(
          onTap: onOpen,
          onLongPress: onMore,
          borderRadius: BorderRadius.circular(9),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox(
                    width: width,
                    height: width * 1.5,
                    child: path == null || path.isEmpty
                        ? ColoredBox(
                            color: context.colors.surfaceElevated,
                            child: const Icon(Icons.local_movies_outlined))
                        : CachedNetworkImage(
                            imageUrl: path.startsWith('http')
                                ? path
                                : 'https://image.tmdb.org/t/p/w500$path',
                            fit: BoxFit.contain,
                            placeholder: (_, __) =>
                                SkeletonBox(width: width, height: width * 1.5),
                            errorWidget: (_, __, ___) =>
                                const Icon(Icons.local_movies_outlined)))),
            const SizedBox(height: 9),
            Text(movie.name,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ])),
      const SizedBox(height: 3),
      Text(
          [
            if (date != null) '${date.year}',
            if (movie.isShow) 'TV',
            if (movie.previouslyWatched) 'Rewatch'
          ].join(' · '),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.colors.medium)),
      if (onSave != null || onMore != null)
        Wrap(spacing: 2, runSpacing: 0, children: [
          if (onSave != null)
            TextButton.icon(
                key: ValueKey('home-pick-save-${movie.id}'),
                onPressed: saving ? null : onSave,
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(44, 44),
                    textStyle: const TextStyle(fontSize: 12)),
                icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                    size: 18),
                label: Text(saving
                    ? 'Saving…'
                    : saved
                        ? 'In watchlist'
                        : 'Save')),
          if (onMore != null)
            Tooltip(
                message: 'Options for ${movie.name}',
                child: TextButton.icon(
                    key: ValueKey('home-pick-options-${movie.id}'),
                    onPressed: onMore,
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(44, 44),
                        textStyle: const TextStyle(fontSize: 12)),
                    icon: const Icon(Icons.more_horiz, size: 18),
                    label: const Text('Options'))),
        ]),
    ]);
  }
}
