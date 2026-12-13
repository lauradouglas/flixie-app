import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/curated_list.dart';
import 'curated_list_views.dart';

/// Home's open collection preview; the full catalogue keeps its existing cards.
class CuratedListHomePreview extends StatelessWidget {
  const CuratedListHomePreview(
      {super.key,
      required this.list,
      required this.onTap,
      this.progress,
      this.compact = false});
  final CuratedList list;
  final CuratedProgress? progress;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (compact) {
      return Material(
          color: Colors.transparent,
          child: InkWell(
              onTap: onTap,
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    if (list.films.isNotEmpty) ...[
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var i = 0;
                            i < (list.films.length >= 4 ? 4 : 1);
                            i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          CuratedPoster(
                              film: list.films[i],
                              width: list.films.length >= 4 ? 24 : 44),
                        ],
                      ]),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(list.title,
                              style: text.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(list.dates,
                              style: text.bodySmall
                                  ?.copyWith(color: context.colors.light)),
                        ])),
                    const SizedBox(width: 12),
                    const Icon(Icons.chevron_right, size: 20),
                  ]))));
    }
    final films = list.films.take(4).toList(growable: false);
    final reward = list.rewards.where((r) => r.isPip).firstOrNull ??
        list.rewards.firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(list.title,
          style: text.titleMedium?.copyWith(
              fontSize: 18, height: 1.3, fontWeight: FontWeight.w700)),
      if (films.isNotEmpty) ...[
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, box) {
          // Artwork owns its height. No landscape cover or expanding child
          // can crop these four complete portrait posters.
          final width = (box.maxWidth - 6 * (films.length - 1)) / 4;
          return Material(
              color: Colors.transparent,
              child: InkWell(
                  onTap: onTap,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < films.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          CuratedPoster(film: films[i], width: width),
                        ]
                      ])));
        }),
      ],
      const SizedBox(height: 12),
      Text('Watch & rate ${list.requiredCount} films',
          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
      const SizedBox(height: 4),
      Text(
          '${list.completionTarget == null ? 'Complete all ${list.filmCount} films' : 'Choose from ${list.filmCount} films'} · ${list.dates}',
          style: text.bodySmall?.copyWith(color: context.colors.light)),
      if (progress?.joined == true) ...[
        const SizedBox(height: 12),
        Text(progress!.completedAt != null ? 'Goal complete' : progress!.label,
            style: text.bodyMedium),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: progress!.completedAt != null ? 1 : progress!.fraction,
            minHeight: 4),
      ],
      const SizedBox(height: 8),
      LayoutBuilder(builder: (context, box) {
        final summary = Row(mainAxisSize: MainAxisSize.min, children: [
          if (reward != null) ...[
            CuratedRewardArt(reward: reward, size: 36),
            const SizedBox(width: 8),
          ],
          Flexible(
              child: Text(
                  '${list.rewards.length} ${list.rewards.length == 1 ? 'reward' : 'rewards'} to collect',
                  style: text.bodyMedium)),
        ]);
        final action = TextButton.icon(
            onPressed: onTap,
            style: TextButton.styleFrom(
                minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward, size: 18),
            label: const Text('View list'));
        if (box.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 330) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [summary, action]);
        }
        return Row(children: [
          Expanded(child: summary),
          const SizedBox(width: 12),
          action,
        ]);
      }),
    ]);
  }
}
