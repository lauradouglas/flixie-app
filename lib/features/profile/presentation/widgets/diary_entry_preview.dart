import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../diary/diary_calendar_sheet.dart';
import '../diary/diary_selection.dart';

/// Own saved memory, shared by the log confirmation and Home's diary cue.
/// A long private note can be expanded instead of being silently truncated.
class DiaryEntryPreview extends StatefulWidget {
  const DiaryEntryPreview(
      {super.key,
      required this.entry,
      this.title,
      this.posterPath,
      this.posterWidth = 58});
  final double posterWidth;
  final MovieWatchEntry entry;
  final String? title, posterPath;
  @override
  State<DiaryEntryPreview> createState() => _DiaryEntryPreviewState();
}

class _DiaryEntryPreviewState extends State<DiaryEntryPreview> {
  bool _expanded = false;
  @override
  void didUpdateWidget(DiaryEntryPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.id != widget.entry.id) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final path = entry.movie?.posterPath ?? widget.posterPath;
    final date = diaryWatchDay(entry);
    final note = entry.notes?.trim();
    final hasNote = note != null && note.isNotEmpty;
    return DefaultTextStyle(
        style: const TextStyle(
            fontFamily: 'Manrope', color: diaryInk, fontSize: 14, height: 1.5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                width: widget.posterWidth,
                height: widget.posterWidth * 1.5,
                child: path == null || path.isEmpty
                    ? const ColoredBox(
                        color: Color(0xffe2d5ef),
                        child: Icon(Icons.local_movies_outlined,
                            color: diaryMuted))
                    : CachedNetworkImage(
                        imageUrl: path.startsWith('http')
                            ? path
                            : 'https://image.tmdb.org/t/p/w185$path',
                        fit: BoxFit.contain,
                        errorWidget: (_, __, ___) => const Icon(
                            Icons.local_movies_outlined,
                            color: diaryMuted))),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(entry.movie?.title ?? widget.title ?? 'Your film',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          height: 1.4)),
                  const SizedBox(height: 4),
                  Text(
                      date == null
                          ? 'Date not set'
                          : MaterialLocalizations.of(context)
                              .formatFullDate(date),
                      style: const TextStyle(color: diaryMuted, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 12, runSpacing: 6, children: [
                    if (entry.rating != null)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.star_rounded,
                            size: 17, color: Color(0xff8b5b13)),
                        const SizedBox(width: 4),
                        Text(
                            '${entry.rating!.toStringAsFixed(entry.rating! % 1 == 0 ? 0 : 1)}/10',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xff8b5b13)))
                      ]),
                    if (entry.watchedAtCinema)
                      const Text('Cinema',
                          style: TextStyle(color: diaryMuted, fontSize: 12)),
                  ]),
                ])),
          ]),
          if (hasNote) ...[
            const SizedBox(height: 12),
            if (note.length <= 140 || _expanded)
              Text(note)
            else
              TextButton(
                  style: TextButton.styleFrom(foregroundColor: diaryInk),
                  onPressed: () => setState(() => _expanded = true),
                  child: const Text('Read your diary note')),
          ],
        ]));
  }
}
