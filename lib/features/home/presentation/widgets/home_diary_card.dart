import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../home_personal_selection.dart';
import '../models/home_image_urls.dart';

/// Home's recent-viewing preview; the owning section validates the viewer.
class HomeDiaryCard extends StatefulWidget {
  const HomeDiaryCard({
    super.key,
    required this.entry,
    required this.onOpen,
    this.clock,
    this.posterImage,
  });
  final MovieWatchEntry? entry;
  final VoidCallback onOpen;
  final DateTime Function()? clock;
  final ImageProvider<Object>? posterImage;

  @override
  State<HomeDiaryCard> createState() => _HomeDiaryCardState();
}

class _HomeDiaryCardState extends State<HomeDiaryCard>
    with WidgetsBindingObserver {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant HomeDiaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry?.id != widget.entry?.id ||
        oldWidget.entry?.userId != widget.entry?.userId ||
        oldWidget.entry?.notes != widget.entry?.notes) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    if (entry?.removed == true) return const SizedBox.shrink();
    final day = entry == null
        ? null
        : homeRecentDiaryDay(entry, now: widget.clock?.call());
    if (entry != null && day == null) {
      return _DiaryShortcut(onOpen: widget.onOpen);
    }
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text('Your film diary', style: text.titleLarge),
            if (entry != null) _openButton(context),
          ]),
      const SizedBox(height: 12),
      Material(
          key: const ValueKey('home-diary-recent'),
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: entry == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Text(
                              'Keep your film nights, ratings and notes together.',
                              style: text.bodyMedium
                                  ?.copyWith(color: context.colors.light)),
                          _openButton(context),
                        ])
                  : _recentEntry(context, entry, day!))),
    ]);
  }

  Widget _openButton(BuildContext context) => TextButton.icon(
      key: const ValueKey('home-diary-open'),
      onPressed: widget.onOpen,
      style: TextButton.styleFrom(
          foregroundColor: context.colors.primaryText,
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.arrow_forward, size: 18),
      label: const Text('Open diary'));

  Widget _recentEntry(
      BuildContext context, MovieWatchEntry entry, DateTime day) {
    final text = Theme.of(context).textTheme;
    final note = entry.notes?.trim() ?? '';
    final longNote = note.length > 140 || '\n'.allMatches(note).length > 2;
    final firstSentence = longNote && !_expanded
        ? RegExp(r'^.{1,140}?[.!?](?=\s|$)').firstMatch(note)?.group(0)
        : note;
    final details =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(entry.movie?.title ?? 'Your film',
          style: text.titleMedium
              ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text('Your recent watch',
          style: text.bodySmall?.copyWith(color: context.colors.light)),
      const SizedBox(height: 4),
      Text(
          'Watched ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(day)}',
          style: text.bodySmall?.copyWith(color: context.colors.light)),
      if (entry.rating != null) ...[
        const SizedBox(height: 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star_rounded, color: context.colors.warningTint, size: 18),
          const SizedBox(width: 4),
          Text(
              '${entry.rating!.toStringAsFixed(entry.rating! % 1 == 0 ? 0 : 1)}/10',
              style: text.bodyMedium?.copyWith(
                  color: context.colors.warningTint,
                  fontWeight: FontWeight.w700)),
        ]),
      ],
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, box) {
        final large = box.maxWidth < 400 &&
            MediaQuery.textScalerOf(context).scale(14) > 20;
        final poster = SizedBox(
            width: large ? 94 : 70,
            child: AspectRatio(
                aspectRatio: 2 / 3,
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: _DiaryPoster(
                        path: entry.movie?.posterPath,
                        image: widget.posterImage))));
        return large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [poster, const SizedBox(height: 14), details])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                poster,
                const SizedBox(width: 14),
                Expanded(child: details),
              ]);
      }),
      if (note.isNotEmpty) ...[
        if (firstSentence?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          Text(firstSentence!, style: text.bodyMedium),
        ],
        if (longNote)
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                  expanded: _expanded,
                  child: TextButton(
                      onPressed: () => setState(() => _expanded = !_expanded),
                      style: TextButton.styleFrom(
                          foregroundColor: context.colors.primaryText,
                          minimumSize: const Size(44, 44),
                          padding: EdgeInsets.zero),
                      child: Text(
                          _expanded ? 'Show less' : 'Read your full note')))),
      ],
    ]);
  }
}

class _DiaryShortcut extends StatelessWidget {
  const _DiaryShortcut({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          key: const ValueKey('home-diary-open'),
          onTap: onOpen,
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(builder: (context, box) {
                final text = Theme.of(context).textTheme;
                return Row(children: [
                  if (box.maxWidth >= 310 ||
                      MediaQuery.textScalerOf(context).scale(14) <= 20) ...[
                    Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                            color: context.colors.surfaceElevated,
                            borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.menu_book_outlined,
                            color: context.colors.primaryText, size: 23)),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('Your film diary', style: text.titleMedium),
                        const SizedBox(height: 4),
                        Text('Your films, ratings and notes',
                            style: text.bodyMedium
                                ?.copyWith(color: context.colors.light)),
                      ])),
                  const SizedBox(width: 12),
                  Icon(Icons.arrow_forward,
                      size: 18, color: context.colors.primaryText),
                ]);
              }))));
}

class _DiaryPoster extends StatelessWidget {
  const _DiaryPoster({required this.path, this.image});
  final String? path;
  final ImageProvider<Object>? image;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
        color: context.colors.surfaceElevated,
        child: Icon(Icons.local_movies_outlined, color: context.colors.light));
    if (image != null) return Image(image: image!, fit: BoxFit.contain);
    final url = homeImageUrl(path, 'w185');
    return url == null
        ? fallback
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            placeholder: (_, __) => fallback,
            errorWidget: (_, __, ___) => fallback);
  }
}
