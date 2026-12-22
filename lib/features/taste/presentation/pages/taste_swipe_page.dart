import 'dart:async';
import '../../../movies/presentation/widgets/rewatch_log_sheet.dart';
import '../../../movies/models/watch_log_details.dart';
import '../../../watchlist/presentation/controllers/watch_soon_controller.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/auth/auth_provider.dart';
import '../../data/taste_swipe_service.dart';
import '../../../home/data/recommendation_service.dart';
import '../../models/discovery_film.dart';
import '../../models/taste_interest_changes.dart';
import '../controllers/taste_swipe_controller.dart';

class TasteSwipePage extends StatefulWidget {
  const TasteSwipePage({super.key, this.service = const TasteSwipeService()});
  final TasteSwipeService service;
  @override
  State<TasteSwipePage> createState() => _TasteSwipePageState();
}

class _TasteSwipePageState extends State<TasteSwipePage> {
  TasteSwipeController? _controller;
  TasteSwipeController get data => _controller!;
  late AuthProvider _auth;
  double _drag = 0;
  bool _moving = false,
      _departing = false,
      _published = false,
      _loggingWatch = false;
  int get _index => data.index;
  bool get _done => data.finished;
  List<DiscoveryFilm> get _films => data.films;
  bool get _blocked => _departing || _loggingWatch || !data.canChoose;
  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthProvider>();
    _auth.addListener(_changed);
    final id = _auth.dbUser?.id;
    if (id != null) {
      _controller = TasteSwipeController(
          userId: id,
          service: widget.service,
          isCurrent: () => mounted && _auth.dbUser?.id == id)
        ..addListener(_changed);
      data.load();
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _publish({bool showPicks = false, bool afterNavigation = false}) {
    if (_published ||
        _controller == null ||
        !data.current ||
        (!data.dirty && !showPicks)) {
      return;
    }
    _published = true;
    final owner = data.userId;
    RecommendationService.invalidateCache(userId: owner);
    void changed() {
      if (_auth.dbUser?.id == owner) {
        TasteInterestChanges.instance.saved(owner, showPicks: showPicks);
      }
    }

    if (afterNavigation) {
      // System/swipe Back disposes this page while the navigator tree is locked.
      WidgetsBinding.instance.addPostFrameCallback((_) => changed());
    } else {
      changed();
    }
  }

  void _exit({bool showPicks = false}) {
    if (_controller != null && data.current && (data.busy || _departing)) {
      return;
    }
    _publish(showPicks: showPicks);
    if (showPicks || !context.canPop()) {
      context.go('/');
    } else {
      context.pop();
    }
  }

  Future<void> _choose(DiscoveryReaction reaction) async {
    if (_blocked) return;
    if (reaction != DiscoveryReaction.skip &&
        !MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _departing = true;
        _drag = reaction == DiscoveryReaction.interested ? 500 : -500;
      });
      await Future<void>.delayed(const Duration(milliseconds: 170));
      if (!mounted) return;
      if (!data.current) {
        setState(() => _departing = false);
        return;
      }
    }
    await data.choose(reaction);
    if (!mounted) return;
    setState(() {
      _departing = false;
      _drag = 0;
      _moving = false;
    });
  }

  Future<void> _undo() async {
    await data.undo();
    if (mounted) setState(() => _drag = 0);
  }

  @override
  void dispose() {
    _publish(afterNavigation: true);
    _auth.removeListener(_changed);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop:
          _controller == null || !data.current || (!data.busy && !_departing),
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: LayoutBuilder(builder: (context, viewport) {
            final inlineActions = viewport.maxHeight < 700 ||
                MediaQuery.textScalerOf(context).scale(14) > 21;
            return Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          IconButton(
                              tooltip: 'Back',
                              onPressed: (_controller != null &&
                                      data.current &&
                                      (data.busy || _departing))
                                  ? null
                                  : () => _exit(),
                              icon: const Icon(Icons.chevron_left_rounded,
                                  size: 30)),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text('Tune your picks',
                                  style:
                                      Theme.of(context).textTheme.titleMedium)),
                          if (_controller != null &&
                              data.current &&
                              !_done &&
                              MediaQuery.textScalerOf(context).scale(14) <= 21)
                            TextButton(
                                onPressed:
                                    data.busy || _departing || _loggingWatch
                                        ? null
                                        : data.finish,
                                child: const Text('Finish')),
                        ]),
                        if (_controller != null &&
                            data.current &&
                            !_done &&
                            MediaQuery.textScalerOf(context).scale(14) > 21)
                          Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                  onPressed:
                                      data.busy || _departing || _loggingWatch
                                          ? null
                                          : data.finish,
                                  child: const Text('Finish'))),
                      ])),
              Expanded(
                  child: _controller == null || !data.current
                      ? const Center(
                          child: Text('Sign in again to tune your picks.'))
                      : data.loading
                          ? const Center(child: CircularProgressIndicator())
                          : data.films.isEmpty
                              ? _empty(context)
                              : _done
                                  ? _finish(context)
                                  : _discover(context,
                                      inlineActions: inlineActions)),
              if (_controller != null &&
                  data.current &&
                  !data.loading &&
                  _films.isNotEmpty &&
                  !_done &&
                  !inlineActions)
                _actions(context),
            ]);
          }),
        ))),
      ));

  Widget _empty(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
                data.error ??
                    'You’re all caught up for now. More films will appear as the catalogue grows.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (data.error != null)
              FilledButton(
                  onPressed: data.load, child: const Text('Try again')),
            TextButton(
                onPressed: () => _exit(showPicks: true),
                child: const Text('See your picks')),
          ])));

  Widget _discover(BuildContext context, {bool inlineActions = false}) {
    final film = _films[_index];
    return SingleChildScrollView(
      key: ValueKey('discovery-scroll-${film.movieId}'),
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            children: [
              Text('${_index + 1} of ${_films.length}',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.colors.light)),
              TextButton(
                  key: const ValueKey('undo-swipe'),
                  onPressed: !data.canUndo || _departing || _loggingWatch
                      ? null
                      : _undo,
                  style: TextButton.styleFrom(
                      disabledForegroundColor:
                          context.colors.medium.withValues(alpha: .5)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.undo_rounded, size: 17),
                    SizedBox(width: 5),
                    Flexible(child: Text('Undo swipe'))
                  ])),
            ]),
        const SizedBox(height: 3),
        Text('Would you watch this?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 26, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text('Swipe right if it catches your eye.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.light)),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, box) {
          final heightCap = MediaQuery.orientationOf(context) ==
                  Orientation.landscape
              ? (MediaQuery.sizeOf(context).height - 140).clamp(180.0, 360.0) *
                  2 /
                  3
              : 226.0;
          final posterWidth = math.min(heightCap, box.maxWidth - 42);
          final positive = _drag > 0;
          final stampColor =
              positive ? context.colors.secondary : context.colors.danger;
          return SizedBox(
            height: posterWidth * 1.5 + 12,
            width: double.infinity,
            child: Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  if (data.nextFilm != null)
                    Transform.translate(
                        offset: const Offset(-6, 8),
                        child: Transform.rotate(
                            angle: -.035,
                            child: SizedBox(
                                width: posterWidth,
                                child: _Poster(
                                    film: data.nextFilm!, quiet: true)))),
                  GestureDetector(
                      key: const ValueKey('swipe-film'),
                      onHorizontalDragStart: (_) =>
                          _blocked ? null : setState(() => _moving = true),
                      onHorizontalDragUpdate: (event) => _blocked
                          ? null
                          : setState(() => _drag += event.delta.dx),
                      onHorizontalDragCancel: () => setState(() {
                            _moving = false;
                            _drag = 0;
                          }),
                      onHorizontalDragEnd: (_) {
                        if (_blocked) return;
                        _moving = false;
                        if (_drag.abs() >= posterWidth * .27) {
                          _choose(_drag > 0
                              ? DiscoveryReaction.interested
                              : DiscoveryReaction.notForMe);
                        } else {
                          setState(() => _drag = 0);
                        }
                      },
                      child: AnimatedContainer(
                        key: ValueKey('discovery-card-${film.movieId}'),
                        duration:
                            _moving || MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 170),
                        curve: Curves.easeOutCubic,
                        transformAlignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..translateByDouble(_drag, 0, 0, 1)
                          ..rotateZ(MediaQuery.disableAnimationsOf(context)
                              ? 0
                              : _drag / 750),
                        width: posterWidth,
                        child: Stack(children: [
                          _Poster(film: film),
                          if (_drag.abs() > 14)
                            Positioned(
                                top: 21,
                                left: 14,
                                right: 14,
                                child: Center(
                                    child: DecoratedBox(
                                  key: const ValueKey(
                                      'discovery-reaction-stamp'),
                                  decoration: BoxDecoration(
                                      color: context.colors.background
                                          .withValues(alpha: .94),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: stampColor, width: 2)),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                              positive
                                                  ? 'Interested'
                                                  : 'Not for me',
                                              textAlign: TextAlign.center,
                                              maxLines: 1,
                                              softWrap: false,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge
                                                  ?.copyWith(
                                                      color: stampColor,
                                                      fontSize: 22,
                                                      fontWeight:
                                                          FontWeight.w800)))),
                                ))),
                        ]),
                      )),
                ]),
          );
        }),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(film.title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 3),
                Text(film.metadata,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: context.colors.light)),
              ])),
          IconButton(
              key: const ValueKey('film-info'),
              tooltip: 'About ${film.title}',
              onPressed: () => _info(context, film),
              icon: Icon(Icons.info_outline_rounded,
                  size: 22, color: context.colors.primaryText)),
        ]),
        const SizedBox(height: 10),
        Text(film.hook,
            key: const ValueKey('film-hook'),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.light)),
        if (inlineActions) ...[
          const SizedBox(height: 20),
          _actions(context, embedded: true),
        ],
      ]),
    );
  }

  Widget _actions(BuildContext context, {bool embedded = false}) => Padding(
      padding: EdgeInsets.fromLTRB(embedded ? 0 : 22, 5, embedded ? 0 : 22, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (data.busy)
          Semantics(
              label: _loggingWatch ? 'Saving watch' : 'Saving reaction',
              child: const LinearProgressIndicator()),
        if (data.error != null) ...[
          Semantics(
              liveRegion: true,
              child: Text(data.error!,
                  style: TextStyle(color: context.colors.danger))),
          Wrap(spacing: 12, children: [
            if (data.needsRetry)
              TextButton(
                  onPressed: data.busy ? null : data.retry,
                  child: const Text('Retry reaction')),
            TextButton(
                onPressed: data.busy ? null : data.load,
                child: const Text('Reload films')),
          ]),
        ],
        LayoutBuilder(builder: (context, box) {
          final no = OutlinedButton.icon(
              key: const ValueKey('not-for-me'),
              onPressed:
                  _blocked ? null : () => _choose(DiscoveryReaction.notForMe),
              icon: const Icon(Icons.close_rounded, size: 21),
              label: const Text('Not for me'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: context.colors.danger,
                  side: BorderSide(
                      color: context.colors.danger.withValues(alpha: .65)),
                  minimumSize: const Size(44, 52),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 12)));
          final yes = FilledButton.icon(
              key: const ValueKey('interested'),
              onPressed:
                  _blocked ? null : () => _choose(DiscoveryReaction.interested),
              icon: const Icon(Icons.check_rounded, size: 21),
              label: const Text('Interested'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 52),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 12)));
          if (MediaQuery.textScalerOf(context).scale(14) > 21) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [yes, const SizedBox(height: 8), no]);
          }
          return Row(children: [
            Expanded(child: no),
            const SizedBox(width: 14),
            Expanded(child: yes)
          ]);
        }),
        Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              TextButton(
                  key: const ValueKey('already-watched'),
                  onPressed: _blocked ? null : _logWatched,
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                        _loggingWatch
                            ? Icons.hourglass_empty_rounded
                            : Icons.visibility_outlined,
                        size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                        child: Text(_loggingWatch
                            ? 'Opening watch log…'
                            : 'I’ve watched')),
                  ])),
              TextButton(
                  key: const ValueKey('not-sure'),
                  onPressed:
                      _blocked ? null : () => _choose(DiscoveryReaction.skip),
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  child: const Text('Not sure · Skip')),
            ]),
        const SizedBox(height: 3),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.lock_outline_rounded,
              size: 14, color: context.colors.light),
          const SizedBox(width: 6),
          Flexible(
              child: Text('Interest swipes stay private',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: context.colors.light))),
        ]),
      ]));

  Future<void> _logWatched() async {
    if (_blocked) return;
    final film = _films[_index];
    var details = const WatchLogDetails();
    setState(() => _loggingWatch = true);
    try {
      await showMovieWatchLogSheet<void>(
        context: context,
        movieId: film.movieId,
        movieTitle: film.title,
        isCurrent: () => data.current,
        builder: (_) => RewatchLogSheet(
          movieTitle: film.title,
          movieYear: film.year?.toString(),
          initialDateUnknown: true,
          onDetailsChanged: (value) => details = value,
          onSubmit: (
              {required watchedAt,
              required rating,
              required recommended,
              required notes}) async {
            final entry = await data.logWatch(film.movieId,
                watchedAt: watchedAt,
                rating: rating,
                recommended: recommended,
                notes: notes,
                watchedAtCinema: details.watchedAtCinema);
            if (!mounted || !data.current || entry == null) return;
            context.read<WatchSoonController?>()?.watchLogged(film.movieId);
            RecommendationService.invalidateCache(userId: data.userId);
            final auth = _auth;
            final owner = data.userId;
            unawaited(auth
                .refreshLibrary()
                .catchError((Object _) => false)
                .then((updated) {
              if (auth.dbUser?.id == owner) {
                auth.markWatchLogged(libraryUpdated: updated);
              }
            }));
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _loggingWatch = false);
    }
  }

  Future<void> _info(BuildContext context, DiscoveryFilm film) =>
      showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: context.colors.surface,
          builder: (sheetContext) => SizedBox(
                height: MediaQuery.sizeOf(sheetContext).height * .72,
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text('About this film',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            IconButton(
                                tooltip: 'Close film details',
                                onPressed: () => Navigator.pop(sheetContext),
                                icon: const Icon(Icons.close_rounded))
                          ]),
                          const SizedBox(height: 12),
                          Center(
                              child: SizedBox(
                                  width: 140, child: _Poster(film: film))),
                          const SizedBox(height: 18),
                          Text(film.title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          Text(film.metadata,
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 14),
                          Text(film.overview),
                        ])),
              ));

  Widget _finish(BuildContext context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
            child: Image.asset('assets/icon/pip_emote_thumbs_up.png',
                width: 130, height: 130)),
        const SizedBox(height: 24),
        Text(
            data.decisions == 0 && data.watchedCount == 0
                ? 'No rush.'
                : 'A little more you.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineLarge
                ?.copyWith(fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(
            data.watchedCount > 0
                ? '${data.watchedCount} ${data.watchedCount == 1 ? 'watch' : 'watches'} logged.'
                    '${data.decisions > 0 ? ' ${data.decisions} ${data.decisions == 1 ? 'reaction' : 'reactions'} saved to help shape your next picks.' : ''}'
                : data.decisions == 0
                    ? 'You can come back whenever you like.'
                    : '${data.decisions} ${data.decisions == 1 ? 'reaction' : 'reactions'} saved to help shape your next picks.',
            textAlign: TextAlign.center),
        if (data.interested.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text('Caught your eye',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          LayoutBuilder(
              builder: (context, box) =>
                  Wrap(spacing: 12, runSpacing: 16, children: [
                    for (final film in data.interested)
                      SizedBox(
                          width: (box.maxWidth - 24) / 3,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Poster(film: film),
                                const SizedBox(height: 6),
                                Text(film.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium),
                              ])),
                  ])),
        ],
        const SizedBox(height: 28),
        if (data.error != null) ...[
          Text(data.error!),
          if (data.needsRetry)
            TextButton(
                onPressed: data.busy ? null : data.retry,
                child: const Text('Retry reaction'))
        ],
        FilledButton(
            onPressed: data.busy ? null : () => _exit(showPicks: true),
            child: const Text('See your picks')),
        if (data.canUndo)
          TextButton(
              onPressed: data.busy ? null : _undo,
              child: const Text('Undo last reaction')),
        if (data.index < data.films.length)
          TextButton(
              onPressed: () => setState(() => data.finished = false),
              child: const Text('Keep tuning')),
      ]));
}

class _Poster extends StatelessWidget {
  const _Poster({required this.film, this.quiet = false});
  final DiscoveryFilm film;
  final bool quiet;
  @override
  Widget build(BuildContext context) => Semantics(
      label: '${film.title} poster',
      image: true,
      child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Opacity(
              opacity: quiet ? .65 : 1,
              child: AspectRatio(
                  aspectRatio: 2 / 3,
                  child: CachedNetworkImage(
                    imageUrl: film.posterPath.startsWith('http')
                        ? film.posterPath
                        : 'https://image.tmdb.org/t/p/w500${film.posterPath}',
                    fit: BoxFit.contain,
                    placeholder: (_, __) =>
                        ColoredBox(color: context.colors.surface),
                    errorWidget: (_, __, ___) => ColoredBox(
                        color: context.colors.surface,
                        child: const Center(
                            child: Icon(Icons.image_not_supported_outlined))),
                  )))));
}
