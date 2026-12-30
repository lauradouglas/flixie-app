import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../controllers/watch_soon_controller.dart';
import '../controllers/watchlist_controller.dart';
import 'watch_soon_section.dart';
import 'watchlist_artwork.dart';
import 'watchlist_providers_inline.dart';

/// Only visible posters need provider data. See all opens the full set with
/// the same log and remove actions that are shared with Home.
class WatchSoonRail extends StatefulWidget {
  const WatchSoonRail({super.key, required this.library, required this.onLog});
  final WatchlistController library;
  final ValueChanged<WatchlistMovieDetails> onLog;

  @override
  State<WatchSoonRail> createState() => _WatchSoonRailState();
}

class _WatchSoonRailState extends State<WatchSoonRail> {
  WatchSoonController? _controller;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<WatchSoonController?>();
    if (controller == _controller) return;
    _controller = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller?.activate();
    });
  }

  Future<void> _all() async {
    final owner = widget.library.user?.id;
    if (owner == null) return;
    final movie = await showModalBottomSheet<WatchlistMovieDetails>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
            maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .88),
        builder: (sheet) => AccountPromptGuard(
            owner: owner,
            child: SingleChildScrollView(
                child: WatchSoonSection(
                    initiallyExpanded: true,
                    onLog: (movie) => Navigator.pop(sheet, movie)))));
    if (mounted && movie != null && owner == widget.library.user?.id) {
      widget.onLog(movie);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<WatchSoonController?>();
    if (state == null) return const SizedBox.shrink();
    final movies = state.items;
    if (movies.isEmpty && state.error == null) return const SizedBox.shrink();
    final saved = widget.library;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 12, 6),
          child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Watch soon',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800, fontSize: 20)),
                if (movies.isNotEmpty)
                  TextButton.icon(
                      onPressed: _all,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right, size: 17),
                      label: Text('See all ${movies.length}')),
              ])),
      if (movies.isNotEmpty)
        LayoutBuilder(builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(12);
          final short = MediaQuery.sizeOf(context).height < 700;
          final width = (box.maxWidth >= 650
                  ? (box.maxWidth - 84) / 5
                  : box.maxWidth * (short ? .24 : .264))
              .clamp(90.0, 140.0);
          return SizedBox(
              height: width * 1.5 + 48,
              child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: movies.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final movie = movies[i];
                    final id = movie.id;
                    final providers = saved.movieWatchProviders[id];
                    final entry = WatchlistMovie(
                        id: 'soon-$id',
                        userId: saved.user?.id ?? '',
                        movieId: id,
                        movie: movie);
                    if (providers == null && saved.movieIds.contains(id)) {
                      saved.scheduleEnrichment([entry], friends: false);
                    }
                    void open() => context.push(
                            movieDetailPath(id, source: DetailSource.watchlist),
                            extra: {
                              'title': movie.title,
                              'poster': movie.posterPath
                            });
                    return SizedBox(
                        width: width,
                        child: Column(children: [
                          Semantics(
                              button: true,
                              label: 'View ${movie.title}',
                              child: InkWell(
                                  key: ValueKey('watch-soon-poster-$id'),
                                  onTap: open,
                                  child: ExcludeSemantics(
                                      child: WatchlistArtwork(
                                          path: movie.posterPath,
                                          fallbackTitle: movie.title,
                                          width: width)))),
                          if (scale > 16 || providers == null)
                            IconButton(
                                tooltip: 'Watch options for ${movie.title}',
                                onPressed: open,
                                icon: const Icon(Icons.live_tv_outlined,
                                    size: 18))
                          else
                            WatchlistProvidersInline(
                                providers: providers,
                                userWatchProviderIds:
                                    saved.userWatchProviderIds,
                                userWatchProviderMatchKeys:
                                    saved.userWatchProviderMatchKeys,
                                isLoading: false,
                                summary: true,
                                rail: true,
                                region:
                                    saved.user?.watchProviderRegion ?? 'GB'),
                        ]));
                  }));
        }),
      if (state.error != null)
        TextButton.icon(
            onPressed: state.refresh,
            icon: const Icon(Icons.refresh),
            label: Text('${state.error} Retry')),
    ]);
  }
}
