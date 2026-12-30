import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/recommended_by.dart';
import 'watchlist_providers_inline.dart';
import 'watch_soon_home_card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../controllers/watch_soon_controller.dart';

/// Home shows one quiet cue; Watchlist retains access to the complete collection.
class WatchSoonSection extends StatefulWidget {
  const WatchSoonSection(
      {super.key,
      this.home = false,
      this.initiallyExpanded = false,
      this.onLog});
  final bool home, initiallyExpanded;
  final void Function(WatchlistMovieDetails movie)? onLog;
  @override
  State<WatchSoonSection> createState() => _WatchSoonSectionState();
}

class _WatchSoonSectionState extends State<WatchSoonSection> {
  WatchSoonController? _controller;
  bool _expanded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<WatchSoonController?>();
    if (!identical(controller, _controller)) {
      _controller = controller;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller?.activate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WatchSoonController?>();
    if (controller == null) return const SizedBox.shrink();
    final items = controller.items;
    if (items.isEmpty && controller.error == null) {
      if (widget.initiallyExpanded) {
        return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Watch soon is empty',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Done')),
                ]));
      }
      return const SizedBox.shrink();
    }
    final shown = widget.home
        ? items.take(1)
        : _expanded || widget.initiallyExpanded
            ? items
            : items.take(3);
    return Padding(
      padding: widget.home
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Watch soon', style: Theme.of(context).textTheme.titleLarge),
              if (widget.home)
                TextButton(
                    onPressed: () => context.go('/watchlist'),
                    child: const Text('Watchlist')),
            ]),
        if (!widget.home && items.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text('The ones you don’t want to forget.',
                  style: Theme.of(context).textTheme.bodyMedium)),
        for (final movie in shown)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _card(context, controller, movie)),
        if (!widget.home && !widget.initiallyExpanded && items.length > 3)
          TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child:
                  Text(_expanded ? 'Show fewer' : 'See all ${items.length}')),
        if (controller.error != null)
          TextButton.icon(
              onPressed: controller.refresh,
              icon: const Icon(Icons.refresh),
              label: Text('${controller.error} Retry')),
      ]),
    );
  }

  Widget _card(BuildContext context, WatchSoonController controller,
      WatchlistMovieDetails movie) {
    final busy = controller.saving(movie.id);
    final auth = context.watch<AuthProvider?>();
    final providers = auth?.cachedWatchProvidersByMovieId[movie.id];
    void open() =>
        context.push(movieDetailPath(movie.id, source: DetailSource.watchlist),
            extra: {'title': movie.title, 'poster': movie.posterPath});
    if (widget.home) {
      final owner = auth?.dbUser?.id;
      return WatchSoonHomeCard(
          movie: movie,
          busy: busy,
          onOpen: open,
          onLog: widget.onLog == null ? null : () => widget.onLog!(movie),
          onRemove: () {
            if (!mounted ||
                !identical(context.read<WatchSoonController?>(), controller) ||
                context.read<AuthProvider?>()?.dbUser?.id != owner ||
                !controller.contains(movie.id) ||
                controller.saving(movie.id)) {
              return;
            }
            controller.set(movie, false);
          },
          availability: providers == null
              ? null
              : WatchlistProvidersInline(
                  providers: providers,
                  userWatchProviderIds:
                      auth?.cachedUserWatchProviderIds ?? const {},
                  userWatchProviderMatchKeys: const {},
                  isLoading: false,
                  compact: true,
                  region: auth?.dbUser?.watchProviderRegion ?? 'GB'));
    }
    return DecoratedBox(
      key: ValueKey('watch-soon-card-${movie.id}'),
      decoration: BoxDecoration(
          color: widget.home
              ? context.colors.surface
              : context.colors.surfaceElevated,
          borderRadius: BorderRadius.circular(widget.home ? 18 : 14)),
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (movie.posterPath != null) ...[
                Semantics(
                    label: 'View ${movie.title}',
                    button: true,
                    child: InkWell(
                        key: ValueKey('watch-soon-poster-${movie.id}'),
                        onTap: open,
                        child: ExcludeSemantics(
                            child: SizedBox(
                                width: 48,
                                height: 72,
                                child: CachedNetworkImage(
                                    imageUrl: movie.posterPath!
                                            .startsWith('http')
                                        ? movie.posterPath!
                                        : 'https://image.tmdb.org/t/p/w154${movie.posterPath}',
                                    fit: BoxFit.contain,
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.movie_outlined)))))),
                const SizedBox(width: 12),
              ],
              Expanded(
                  child: InkWell(
                      onTap: open,
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(movie.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                if (movie.releaseDate?.isNotEmpty == true)
                                  Text(movie.releaseDate!.split('-').first,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                if (!widget.home)
                                  RecommendedBy(titleId: movie.id),
                                if (widget.home)
                                  Text('Watch soon',
                                      style: TextStyle(
                                          color: context.colors.secondary,
                                          fontSize: 12)),
                              ])))),
              IconButton(
                  tooltip: 'Remove ${movie.title} from Watch soon',
                  onPressed: busy
                      ? null
                      : () async {
                          await controller.set(movie, false);
                        },
                  icon: const Icon(Icons.close, size: 20)),
            ]),
            const SizedBox(height: 8),
            if (providers != null)
              WatchlistProvidersInline(
                providers: providers,
                userWatchProviderIds:
                    auth?.cachedUserWatchProviderIds ?? const {},
                userWatchProviderMatchKeys: const {},
                isLoading: false,
                region: auth?.dbUser?.watchProviderRegion ?? 'GB',
              ),
            Wrap(spacing: 8, runSpacing: 4, children: [
              if (widget.home)
                FilledButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.tv_outlined, size: 18),
                    label: const Text('Watch options'))
              else
                TextButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.tv_outlined, size: 18),
                    label: const Text('Watch options')),
              if (widget.onLog != null)
                TextButton.icon(
                    onPressed: () => widget.onLog!(movie),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Log watch')),
            ]),
          ])),
    );
  }
}
