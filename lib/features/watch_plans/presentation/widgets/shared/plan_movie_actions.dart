import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/features/movies/presentation/trailers/trailer_player_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../data/plan_movie_trailers.dart';

class PlanMovieLink extends StatelessWidget {
  const PlanMovieLink(
      {super.key,
      required this.movieId,
      required this.title,
      required this.child});
  final int? movieId;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (movieId == null || movieId! <= 0) return child;
    return Semantics(
      button: true,
      label: 'View $title details',
      child: InkWell(
        onTap: () => _open(context),
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48), child: child),
      ),
    );
  }

  void _open(BuildContext context) =>
      context.push(movieDetailPath(movieId!, source: DetailSource.watchPlan));
}

class PlanTrailerButton extends StatefulWidget {
  const PlanTrailerButton(
      {super.key, required this.movieId, required this.title, this.trailers});
  final int? movieId;
  final String title;
  final PlanMovieTrailers? trailers;

  @override
  State<PlanTrailerButton> createState() => _PlanTrailerButtonState();
}

class _PlanTrailerButtonState extends State<PlanTrailerButton> {
  late final _local = PlanMovieTrailers();

  @override
  Widget build(BuildContext context) {
    final id = widget.movieId;
    if (id == null || id <= 0) return const SizedBox.shrink();
    return FutureBuilder<List<String>>(
      key: ValueKey(id),
      future: (widget.trailers ?? _local).forMovie(id),
      builder: (context, snapshot) {
        final video =
            snapshot.data?.map(trailerVideoId).whereType<String>().firstOrNull;
        if (video == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.surfaceElevated,
              foregroundColor: context.colors.textPrimary,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: () => showTrailerPlayerSheet(context,
                source: video, title: '${widget.title} trailer'),
            icon: const Icon(Icons.play_arrow_rounded, size: 22),
            label: const Text('Trailer'),
          ),
        );
      },
    );
  }
}
