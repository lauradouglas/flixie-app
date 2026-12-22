import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/auth/startup_trace.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import '../../data/home_continue_watching_data_service.dart';
import '../../models/home_episode_progress.dart';
import '../controllers/home_continue_watching_controller.dart';
import 'home_episode_catch_up_sheet.dart';
import '../models/home_image_urls.dart';

class HomeContinueWatchingCue extends StatefulWidget {
  const HomeContinueWatchingCue(
      {super.key,
      required this.show,
      required this.onOpen,
      this.onRemove,
      this.service,
      this.showHeading = true,
      this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 12)});
  final bool showHeading;
  final EdgeInsetsGeometry padding;
  final ContinueWatchingShow show;
  final VoidCallback onOpen;
  final VoidCallback? onRemove;
  final HomeContinueWatchingDataService? service;
  @override
  State<HomeContinueWatchingCue> createState() =>
      _HomeContinueWatchingCueState();
}

class _HomeContinueWatchingCueState extends State<HomeContinueWatchingCue> {
  HomeContinueWatchingController? _controller;
  String? _renderedKey;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final auth = context.read<AuthProvider>();
    _controller = HomeContinueWatchingController(
        currentUserId: () => auth.dbUser?.id,
        service: widget.service ??
            context.read<HomeContinueWatchingDataService?>() ??
            const HomeContinueWatchingDataService());
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _save(int endpoint, {DateTime? watchedAt}) async {
    final controller = _controller!;
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final owner = auth.dbUser?.id;
    final result = await controller.save(endpoint, watchedAt: watchedAt);
    if (!mounted || auth.dbUser?.id != owner) return;
    if (result == null) {
      if (controller.error != null) {
        messenger.showFlixieToast(FlixieToast(
            type: FlixieToastType.error, content: Text(controller.error!)));
      }
      return;
    }
    final change = result.undo;
    messenger.showFlixieToast(FlixieToast(
        duration: const Duration(seconds: 10),
        type: result.failed > 0
            ? FlixieToastType.warning
            : FlixieToastType.success,
        content: Text(result.failed > 0
            ? '${result.saved} episodes logged. ${result.failed} could not be confirmed.'
            : result.saved == 0
                ? 'Your progress is already up to date.'
                : result.saved == 1
                    ? 'Episode logged'
                    : '${result.saved} episodes logged'),
        action: result.saved == 0
            ? null
            : SnackBarAction(
                label: 'Undo',
                onPressed: () async {
                  if (auth.dbUser?.id != change.userId) return;
                  final restored = await controller.service.undo(change,
                      isCurrent: () => auth.dbUser?.id == change.userId);
                  if (auth.dbUser?.id != change.userId) return;
                  auth.markChanged(ActivityArea.showProgress);
                  if (messenger.mounted) {
                    messenger.showFlixieToast(FlixieToast(
                        type: restored == change.revisions.length
                            ? FlixieToastType.success
                            : FlixieToastType.warning,
                        content: Text(restored == change.revisions.length
                            ? 'Episode progress restored'
                            : 'Restored $restored episodes. Others changed or couldn’t be reached.')));
                  }
                })));
    auth.markChanged(ActivityArea.showProgress);
  }

  Future<void> _more() async {
    final controller = _controller!;
    final owner = context.read<AuthProvider>().dbUser?.id;
    final showId = widget.show.showId;
    if (owner == null) return;
    if (!await controller.ensureDetails() ||
        !mounted ||
        widget.show.showId != showId ||
        context.read<AuthProvider>().dbUser?.id != owner) {
      return;
    }
    final choice = await showFlixiePromptSheet<HomeEpisodeCatchUpChoice>(
        context: context,
        maxHeightFraction: .88,
        builder: (_) =>
            HomeEpisodeCatchUpSheet(controller: controller, userId: owner));
    if (!mounted ||
        choice == null ||
        widget.show.showId != showId ||
        context.read<AuthProvider>().dbUser?.id != owner) {
      return;
    }
    await _save(choice.endpoint, watchedAt: choice.watchedAt);
  }

  Future<void> _options() async {
    final owner = context.read<AuthProvider>().dbUser?.id;
    final showId = widget.show.showId;
    bool current() =>
        mounted &&
        widget.show.showId == showId &&
        context.read<AuthProvider>().dbUser?.id == owner;
    final choice = await showFlixiePromptSheet<String>(
        context: context,
        builder: (sheetContext) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(widget.show.name,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, 'manage'),
                  icon: const Icon(Icons.tv_outlined),
                  label: const Text('Manage episodes')),
              if (widget.onRemove != null)
                TextButton.icon(
                    onPressed: () => Navigator.pop(sheetContext, 'remove'),
                    icon: const Icon(Icons.close),
                    label: const Text('Remove from Continue Watching')),
            ]));
    if (!mounted || !current()) return;
    if (choice == 'manage') widget.onOpen();
    if (choice == 'remove') {
      final remove = await showFlixiePromptSheet<bool>(
          context: context,
          builder: (sheetContext) => FlixiePromptSheetContent(
                  title: const Text('Remove from Continue Watching?'),
                  content: const Text(
                      'Your watched episodes and progress will stay saved.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('Keep watching')),
                    FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, true),
                        child: const Text('Remove'))
                  ]));
      if (current() && remove == true) widget.onRemove?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>(), controller = _controller!;
    controller.sync(auth.dbUser?.id, widget.show.showId,
        auth.revisionFor(ActivityArea.showProgress),
        summary: widget.show);
    return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final show = widget.show, snapshot = controller.snapshot;
          final progress =
              snapshot == null ? null : HomeEpisodeProgress(snapshot.show);
          final next = progress?.next;
          final quick = controller.quickProgress;
          final ready = controller.supportsQuickActions &&
              (snapshot == null || progress?.missingDetails == false) &&
              controller.error == null;
          final nextId = snapshot == null ? quick?.episodeId : next?.id;
          final nextCode = snapshot == null
              ? quick == null
                  ? null
                  : 'S${quick.seasonNumber} E${quick.episodeNumber}'
              : next == null
                  ? null
                  : HomeEpisodeProgress.code(next);
          final String nextLabel;
          if (controller.cached) {
            // A saved episode is a hint only. Logging requires fresh progress.
            nextLabel = quick?.released() == true
                ? 'Up next · $nextCode (saved)'
                : 'Saved progress · awaiting refresh';
          } else if (ready) {
            nextLabel =
                nextId == null ? 'You’re up to date' : 'Up next · $nextCode';
          } else {
            nextLabel = 'Your confirmed progress';
          }
          if (ready || controller.cached) {
            final owner = auth.dbUser?.id;
            final renderedKey =
                '$owner:${show.showId}:${controller.cached}:$nextId';
            if (_renderedKey != renderedKey) {
              _renderedKey = renderedKey;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted &&
                    auth.dbUser?.id == owner &&
                    _renderedKey == renderedKey) {
                  StartupTrace.mark('home-continue-watching-rendered', {
                    'source': controller.cached
                        ? 'cache'
                        : snapshot == null
                            ? 'summary'
                            : 'details',
                  });
                }
              });
            }
          }
          final busy = controller.loading || controller.saving;
          final season = next?.seasonNumber ??
              progress?.firstUnwatched?.seasonNumber ??
              quick?.seasonNumber ??
              show.lastWatchedEpisode?.seasonNumber;
          final episodes = progress?.episodes
                  .where((e) => e.seasonNumber == season)
                  .toList() ??
              [];
          final watched = snapshot == null
              ? quick?.seasonWatchedEpisodes ?? 0
              : episodes.where((e) => e.watched).length;
          final total = snapshot == null
              ? quick?.seasonTotalEpisodes ?? 0
              : episodes.length;
          final last = show.lastWatchedEpisode;
          final path = homeContinueWatchingImageUrl(show);
          return Padding(
              padding: widget.padding,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.showHeading) ...[
                      Text('Continue watching',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 12),
                    ],
                    Padding(
                        key: ValueKey('continue-card-${show.showId}'),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              LayoutBuilder(builder: (context, box) {
                                final artwork = SizedBox(
                                    width: 76,
                                    height: 114,
                                    child: path?.isNotEmpty != true
                                        ? const Icon(Icons.tv_outlined)
                                        : ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(7),
                                            child: CachedNetworkImage(
                                                imageUrl: path!
                                                        .startsWith('http')
                                                    ? path
                                                    : 'https://image.tmdb.org/t/p/w185$path',
                                                fit: BoxFit.contain,
                                                errorWidget: (_, __, ___) =>
                                                    const Icon(
                                                        Icons.tv_outlined))));
                                final header = _ContinueWatchingHeader(
                                  show: show,
                                  summary: total > 0
                                      ? 'Season $season · $watched of $total logged'
                                      : last == null
                                          ? '${show.watchedEpisodes} episodes watched'
                                          : 'Last watched · S${last.seasonNumber} E${last.episodeNumber}',
                                  progress: total == 0 ? null : watched / total,
                                  progressLabel:
                                      '$watched of $total episodes logged',
                                  nextLabel: nextLabel,
                                  onOptions:
                                      controller.saving ? null : _options,
                                );
                                final scale =
                                    MediaQuery.textScalerOf(context).scale(14) /
                                        14;
                                if ((box.maxWidth - 134) / scale < 88) {
                                  return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Align(
                                            alignment: AlignmentDirectional
                                                .centerStart,
                                            child: artwork),
                                        const SizedBox(height: 12),
                                        header,
                                      ]);
                                }
                                return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      artwork,
                                      const SizedBox(width: 14),
                                      Expanded(child: header),
                                    ]);
                              }),
                              const SizedBox(height: 14),
                              if (controller.error != null) ...[
                                Text(controller.error!,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium),
                                const SizedBox(height: 8),
                              ],
                              if (ready && nextId != null)
                                _EpisodeQuickActions(
                                    showId: show.showId,
                                    label: 'Watched $nextCode',
                                    saving: controller.saving,
                                    onNext: busy ? null : () => _save(nextId),
                                    onMore: busy ? null : _more)
                              else
                                _EpisodeManagementActions(
                                  showId: show.showId,
                                  checking: controller.loading,
                                  onRetry: !busy &&
                                          (controller.error != null ||
                                              progress?.missingDetails == true)
                                      ? controller.refresh
                                      : null,
                                  onOpen:
                                      controller.saving ? null : widget.onOpen,
                                ),
                            ])),
                  ]));
        });
  }
}

class _ContinueWatchingHeader extends StatelessWidget {
  const _ContinueWatchingHeader(
      {required this.show,
      required this.summary,
      required this.nextLabel,
      required this.progressLabel,
      this.progress,
      this.onOptions});
  final ContinueWatchingShow show;
  final String summary, nextLabel, progressLabel;
  final double? progress;
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final titleStyle = text.titleLarge!;
    final lineHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) *
            (titleStyle.height ?? 1.3);
    final menuHeight = math.max(44.0, lineHeight);
    final iconTop = math.max(0.0, (lineHeight - 24) / 2);
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
            padding: const EdgeInsetsDirectional.only(end: 44),
            child: Text(show.name,
                key: ValueKey('continue-title-${show.showId}'),
                style: titleStyle)),
        const SizedBox(height: 4),
        Text(summary,
            key: ValueKey('continue-summary-${show.showId}'),
            style: text.bodySmall),
        if (progress != null) ...[
          const SizedBox(height: 10),
          Semantics(
              label: progressLabel,
              child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3))),
        ],
        const SizedBox(height: 12),
        Text(nextLabel,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
      ]),
      PositionedDirectional(
          top: 0,
          end: 0,
          child: IconButton(
              key: ValueKey('continue-options-${show.showId}'),
              onPressed: onOptions,
              padding: EdgeInsets.only(
                  top: iconTop, bottom: menuHeight - 24 - iconTop),
              constraints:
                  BoxConstraints.tightFor(width: 44, height: menuHeight),
              tooltip: 'Continue Watching options',
              icon: const Icon(Icons.more_horiz, size: 24))),
    ]);
  }
}

class _EpisodeQuickActions extends StatelessWidget {
  const _EpisodeQuickActions(
      {required this.showId,
      required this.label,
      required this.saving,
      this.onNext,
      this.onMore});
  final int showId;
  final String label;
  final bool saving;
  final VoidCallback? onNext, onMore;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final style =
            Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 14);
        double textWidth(String value) {
          final painter = TextPainter(
              text: TextSpan(text: value, style: style),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context))
            ..layout();
          final width = painter.width.ceilToDouble();
          painter.dispose();
          return width;
        }

        const moreLabel = 'I’ve watched more';
        final nextWidth = math.max(textWidth(label), textWidth('Saving…')) + 42;
        final moreWidth = textWidth(moreLabel) + 16;
        final next = FilledButton.icon(
            key: ValueKey('continue-next-$showId'),
            onPressed: onNext,
            style: FilledButton.styleFrom(
                textStyle: style,
                minimumSize: const Size(44, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
            icon: saving
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        semanticsLabel: 'Saving episode progress'))
                : const Icon(Icons.check, size: 18),
            label: Text(saving ? 'Saving…' : label));
        final more = TextButton(
            key: ValueKey('continue-more-$showId'),
            onPressed: onMore,
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                textStyle: style,
                minimumSize: const Size(44, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
            child: const Text(moreLabel));
        if (box.maxWidth < nextWidth + moreWidth + 8) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [next, const SizedBox(height: 8), more]);
        }
        return IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: nextWidth.ceil(), child: next),
          const SizedBox(width: 8),
          Expanded(flex: moreWidth.ceil(), child: more),
        ]));
      });
}

class _EpisodeManagementActions extends StatelessWidget {
  const _EpisodeManagementActions(
      {required this.showId,
      required this.checking,
      this.onRetry,
      this.onOpen});
  final int showId;
  final bool checking;
  final VoidCallback? onRetry, onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final manage = TextButton.icon(
        key: ValueKey('continue-manage-$showId'),
        onPressed: onOpen,
        style: TextButton.styleFrom(
            foregroundColor: color,
            textStyle: text.labelLarge?.copyWith(fontSize: 14),
            minimumSize: const Size(44, 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12)),
        icon: const Icon(Icons.format_list_bulleted_rounded, size: 18),
        label: const Text('Manage episodes'));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (onRetry != null)
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Try episode details again'))),
      if (checking)
        LayoutBuilder(builder: (context, box) {
          final status = Semantics(
              liveRegion: true,
              child: Row(children: [
                SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(
                        strokeWidth: 1.5, color: color)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text('Checking progress…',
                        style: text.bodySmall?.copyWith(color: color))),
              ]));
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          if (box.maxWidth / scale < 320) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: status),
                  manage,
                ]);
          }
          return Row(children: [
            Expanded(child: status),
            const SizedBox(width: 12),
            manage,
          ]);
        })
      else
        Align(alignment: AlignmentDirectional.centerStart, child: manage),
    ]);
  }
}
