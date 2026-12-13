import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../data/offline_poster_store.dart';
import '../../models/offline_library_snapshot.dart';
import '../offline_library_selection.dart';

String offlineSavedDate(BuildContext context, DateTime? date) => date == null
    ? 'Not saved yet'
    : DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(date.toLocal());

String offlineTitleMetadata(OfflineSavedTitle title) => [
      if (offlineReleaseYear(title) case final year?) '$year',
      title.isShow ? 'Show' : 'Film',
    ].join(' · ');

TextStyle _titleStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium!.copyWith(height: 1.35);
TextStyle _metaStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.5);

/// One measured extent for this projection; long titles grow every row equally.
/// List children remain lazy, and no meaning is clipped at larger text sizes.
double offlineWatchlistCardHeight(BuildContext context, double width,
    List<OfflineSavedTitle> titles, OfflineLibrarySnapshot snapshot) {
  final textWidth = math.max(1.0, width - 24 - 76 - 14);
  double measure(String text, TextStyle style, [double reserve = 0]) {
    final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
        locale: Localizations.localeOf(context))
      ..layout(maxWidth: math.max(1, textWidth - reserve));
    final height = painter.height;
    painter.dispose();
    return height;
  }

  final titleStyle = _titleStyle(context), metaStyle = _metaStyle(context);
  var height = 114.0;
  for (final title in titles) {
    final saved = offlineTitleAvailability(snapshot, title);
    final checked = saved == null
        ? 'In your saved watchlist'
        : 'Checked ${offlineSavedDate(context, saved.savedAt)}';
    final onYourServices = offlineYourServiceOffers(snapshot, title).isNotEmpty;
    final content = measure(title.title, titleStyle) +
        2 +
        measure(offlineTitleMetadata(title), metaStyle) +
        8 +
        (onYourServices ? measure('On your services', metaStyle, 21) + 2 : 0) +
        math.max(
            16, measure(offlineOfferSummary(snapshot, title), metaStyle, 21)) +
        4 +
        math.max(16, measure(checked, metaStyle, 20));
    height = math.max(height, content);
  }
  return (height + 24).ceilToDouble();
}

class OfflinePoster extends StatefulWidget {
  const OfflinePoster(
      {super.key, required this.path, required this.store, this.width = 76});
  final String? path;
  final OfflinePosterStore store;
  final double width;
  @override
  State<OfflinePoster> createState() => _OfflinePosterState();
}

class _OfflinePosterState extends State<OfflinePoster> {
  late Future<File?> _file = widget.store.read(widget.path);
  @override
  void didUpdateWidget(covariant OfflinePoster oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A refresh can finish caching this same poster after the first local read.
    // Re-read on parent updates; this store never fetches missing artwork.
    _file = widget.store.read(widget.path);
  }

  Widget _missing(BuildContext context) => ColoredBox(
      color: context.colors.surfaceElevated,
      child: Center(
          child: Icon(Icons.image_not_supported_outlined,
              color: context.colors.medium, size: 24)));

  @override
  Widget build(BuildContext context) => SizedBox(
      width: widget.width,
      height: widget.width * 1.5,
      child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: FutureBuilder<File?>(
              future: _file,
              builder: (_, state) => state.data == null
                  ? Semantics(
                      label: 'Poster not saved', child: _missing(context))
                  : Image.file(state.data!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Semantics(
                          label: 'Poster not saved',
                          child: _missing(context))))));
}

class OfflineWatchlistCard extends StatelessWidget {
  const OfflineWatchlistCard(
      {super.key,
      required this.title,
      required this.snapshot,
      required this.posters,
      required this.onOpen});
  final OfflineSavedTitle title;
  final OfflineLibrarySnapshot snapshot;
  final OfflinePosterStore posters;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final saved = offlineTitleAvailability(snapshot, title);
    final onYourServices = offlineYourServiceOffers(snapshot, title).isNotEmpty;
    return Semantics(
      button: true,
      label: 'Saved details for ${title.title}',
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('offline-title-${title.key}'),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              OfflinePoster(path: title.posterPath, store: posters),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(title.title, style: _titleStyle(context)),
                    const SizedBox(height: 2),
                    Text(offlineTitleMetadata(title),
                        style: _metaStyle(context)),
                    const SizedBox(height: 8),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                  onYourServices
                                      ? Icons.check_circle_outline
                                      : saved == null
                                          ? Icons.cloud_off_outlined
                                          : Icons.tv_outlined,
                                  size: 16,
                                  color: context.colors.primaryText)),
                          const SizedBox(width: 5),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                if (onYourServices) ...[
                                  Text('On your services',
                                      style: _metaStyle(context).copyWith(
                                          color: context.colors.primaryText)),
                                  const SizedBox(height: 2),
                                ],
                                Text(offlineOfferSummary(snapshot, title),
                                    style: _metaStyle(context).copyWith(
                                        color: context.colors.textPrimary)),
                              ])),
                        ]),
                    const SizedBox(height: 4),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Text(
                                  saved == null
                                      ? 'In your saved watchlist'
                                      : 'Checked ${offlineSavedDate(context, saved.savedAt)}',
                                  style: _metaStyle(context))),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right,
                              size: 16, color: context.colors.primaryText),
                        ]),
                  ])),
            ]),
          ),
        ),
      ),
    );
  }
}

class OfflineDiaryCard extends StatelessWidget {
  const OfflineDiaryCard(
      {super.key,
      required this.entry,
      required this.posters,
      required this.onOpen,
      this.guestName,
      this.rewatch = false});
  final MovieWatchEntry entry;
  final OfflinePosterStore posters;
  final VoidCallback onOpen;
  final String? guestName;
  final bool rewatch;
  @override
  Widget build(BuildContext context) {
    final date = offlineDiaryDay(entry);
    final people = offlineCompanionNames(entry, guestName);
    final names = people.take(2).join(' & ');
    final note = offlineNotePreview(entry.notes);
    return Semantics(
        button: true,
        label:
            'Read ${entry.movie?.title ?? 'film ${entry.movieId}'} diary entry',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (date != null) ...[
              SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(28),
                  child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(children: [
                        Text('${date.day}',
                            style: Theme.of(context).textTheme.titleLarge),
                        Text(
                            DateFormat.E(
                                    Localizations.localeOf(context).toString())
                                .format(date),
                            style: _metaStyle(context)),
                      ]))),
              const SizedBox(width: 12),
            ],
            Expanded(
                child: Material(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: ValueKey('offline-diary-${entry.id}'),
                      onTap: onOpen,
                      child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      OfflinePoster(
                                          path: entry.movie?.posterPath,
                                          store: posters,
                                          width: 62),
                                      const SizedBox(width: 12),
                                      Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                            Text(
                                                entry.movie?.title ??
                                                    'Film ${entry.movieId}',
                                                style: _titleStyle(context)),
                                            if (DateTime.tryParse(
                                                    entry.movie?.releaseDate ??
                                                        '')
                                                case final released?)
                                              Text('${released.year}',
                                                  style: _metaStyle(context)),
                                            const SizedBox(height: 6),
                                            OfflineDiaryRating(
                                                rating: entry.rating),
                                            const SizedBox(height: 5),
                                            Wrap(
                                                spacing: 5,
                                                runSpacing: 3,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Icon(
                                                      entry.watchedAtCinema
                                                          ? Icons
                                                              .theaters_outlined
                                                          : Icons.home_outlined,
                                                      size: 14,
                                                      color: context
                                                          .colors.medium),
                                                  Text(
                                                      entry.watchedAtCinema
                                                          ? 'Cinema'
                                                          : 'At home',
                                                      style:
                                                          _metaStyle(context)),
                                                  if (rewatch)
                                                    Text('· Rewatch',
                                                        style: _metaStyle(
                                                            context)),
                                                ]),
                                          ])),
                                    ]),
                                if (note != null) ...[
                                  const SizedBox(height: 10),
                                  Text(note,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                          child: Text(
                                              people.isEmpty
                                                  ? 'Your diary entry'
                                                  : 'With $names${people.length > 2 ? ' +${people.length - 2}' : ''}',
                                              style: _metaStyle(context))),
                                      const SizedBox(width: 4),
                                      Icon(Icons.north_east,
                                          size: 16,
                                          color: context.colors.primaryText),
                                    ]),
                              ])),
                    ))),
          ]),
        ));
  }
}

class OfflineDiaryRating extends StatelessWidget {
  const OfflineDiaryRating({super.key, required this.rating});
  final double? rating;
  @override
  Widget build(BuildContext context) {
    if (rating == null || !rating!.isFinite) {
      return Text('Not rated', style: _metaStyle(context));
    }
    final value = rating! % 1 == 0
        ? rating!.toStringAsFixed(0)
        : rating!.toStringAsFixed(1);
    return Semantics(
        label: 'Rated $value out of 10',
        child: ExcludeSemantics(
            child: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
              Icon(Icons.star_rounded, size: 18, color: context.colors.warning),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text('/10', style: _metaStyle(context)),
            ])));
  }
}
