import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../../data/movie_service.dart';
import '../../../data/show_service.dart';

/// Restores artwork when a compact watch/plan supplied only the title and ID.
class ReviewEditorMediaHeader extends StatefulWidget {
  const ReviewEditorMediaHeader(
      {super.key,
      required this.title,
      this.poster,
      this.movieId,
      this.showId,
      this.watchDate,
      this.loadPoster});
  final String title;
  final String? poster, watchDate;
  final int? movieId, showId;
  final Future<String?> Function()? loadPoster;

  @override
  State<ReviewEditorMediaHeader> createState() =>
      _ReviewEditorMediaHeaderState();
}

class _ReviewEditorMediaHeaderState extends State<ReviewEditorMediaHeader> {
  late Future<String?> _poster = _resolve();

  Future<String?> _resolve() async {
    if (widget.poster?.trim().isNotEmpty == true) return widget.poster;
    try {
      if (widget.loadPoster != null) return await widget.loadPoster!();
      if (widget.movieId != null) {
        return (await MovieService().getMovieById(widget.movieId!)).posterPath;
      }
      if (widget.showId != null) {
        return (await ShowService.getShowSummary(widget.showId!)).posterPath;
      }
    } catch (_) {
      // Missing artwork must never interrupt or reset the review form.
    }
    return null;
  }

  @override
  void didUpdateWidget(covariant ReviewEditorMediaHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movieId != widget.movieId ||
        oldWidget.showId != widget.showId ||
        oldWidget.poster != widget.poster) {
      _poster = _resolve();
    }
  }

  @override
  Widget build(BuildContext context) => Container(
      key: const ValueKey('review-media-context-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        SizedBox(
            key: const ValueKey('review-film-poster'),
            width: 56,
            height: 84,
            child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: FutureBuilder<String?>(
                    future: _poster,
                    builder: (context, snapshot) {
                      final path = snapshot.data;
                      if (path == null || path.isEmpty) {
                        return ColoredBox(
                            color: context.colors.surfaceElevated,
                            child: Center(
                                child: snapshot.connectionState ==
                                        ConnectionState.waiting
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2))
                                    : Icon(
                                        widget.showId == null
                                            ? Icons.movie_outlined
                                            : Icons.tv_outlined,
                                        color: context.colors.light)));
                      }
                      return Image.network(
                          path.startsWith('http')
                              ? path
                              : 'https://image.tmdb.org/t/p/w185$path',
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => ColoredBox(
                              color: context.colors.surfaceElevated,
                              child: Icon(Icons.movie_outlined,
                                  color: context.colors.light)));
                    }))),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: context.colors.primaryTint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Text(widget.showId == null ? 'Film review' : 'Show review',
                  style: TextStyle(
                      fontSize: 11, color: context.colors.primaryTint))),
          if (widget.watchDate != null) ...[
            const SizedBox(height: 4),
            Text(widget.watchDate!,
                style: TextStyle(fontSize: 12, color: context.colors.light)),
          ],
        ])),
      ]));
}
