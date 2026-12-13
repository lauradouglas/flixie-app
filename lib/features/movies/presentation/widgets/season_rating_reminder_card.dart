import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/season_rating_reminder.dart';

class SeasonRatingReminderCard extends StatelessWidget {
  const SeasonRatingReminderCard(
      {super.key,
      required this.reminder,
      required this.onRate,
      required this.onDismiss,
      this.posterImage,
      this.busy = false});
  final SeasonRatingReminder reminder;
  final VoidCallback onRate, onDismiss;
  final ImageProvider? posterImage;
  final bool busy;

  @override
  Widget build(BuildContext context) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: Text('You finished Season ${reminder.seasonNumber}',
                      style: Theme.of(context).textTheme.titleLarge)),
              IconButton(
                  tooltip: 'Dismiss season rating reminder',
                  onPressed: busy ? null : onDismiss,
                  icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) {
              final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reminder.showTitle,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                        '${reminder.episodeIds.length} of ${reminder.episodeIds.length} episodes watched',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ]);
              final path = reminder.posterPath;
              final placeholder = ColoredBox(
                  color: context.colors.surfaceElevated,
                  child: const Center(child: Icon(Icons.tv_rounded)));
              final poster = SizedBox(
                  width: 72,
                  height: 108,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: posterImage != null
                          ? Image(
                              image: posterImage!,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true)
                          : path == null
                              ? placeholder
                              : CachedNetworkImage(
                                  imageUrl: path.startsWith('http')
                                      ? path
                                      : 'https://image.tmdb.org/t/p/w185$path',
                                  fit: BoxFit.contain,
                                  placeholder: (_, __) => placeholder,
                                  errorWidget: (_, __, ___) => placeholder)));
              if (box.maxWidth < 290 &&
                  MediaQuery.textScalerOf(context).scale(1) > 1.4) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [poster, const SizedBox(height: 12), details]);
              }
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    poster,
                    const SizedBox(width: 16),
                    Expanded(child: details)
                  ]);
            }),
            const SizedBox(height: 16),
            Text('Give this season a score while it’s fresh. No review needed.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: busy ? null : onRate,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('Rate Season ${reminder.seasonNumber}',
                        textAlign: TextAlign.center))),
            const SizedBox(height: 4),
            TextButton(
                onPressed: busy ? null : onDismiss,
                child: const Text('Not now')),
          ])));
}
