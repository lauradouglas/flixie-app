import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import '../../models/unified_watch_plan.dart';
import 'shared/plan_summary_rows.dart';

class PlanTicket extends StatelessWidget {
  const PlanTicket({super.key, required this.header, required this.details});
  final Widget header, details;
  @override
  Widget build(BuildContext context) => DecoratedBox(
      decoration: BoxDecoration(
          color: Color.alphaBlend(
              context.colors.primary.withValues(alpha: .075),
              context.colors.surface),
          border: Border.all(color: context.colors.tabBarBorder),
          borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(padding: const EdgeInsets.all(16), child: header),
        Row(children: [
          for (final side in [false, true]) ...[
            if (side)
              Expanded(
                  child: LayoutBuilder(
                      builder: (context, box) => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(
                              (box.maxWidth / 10).floor(),
                              (_) => Container(
                                  width: 5,
                                  height: 1,
                                  color: context.colors.medium))))),
            Container(
                width: 8,
                height: 16,
                decoration: BoxDecoration(
                    color: context.colors.background,
                    borderRadius: BorderRadius.horizontal(
                        left: Radius.circular(side ? 8 : 0),
                        right: Radius.circular(side ? 0 : 8))))
          ]
        ]),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16), child: details)
      ]));
}

class PlanRecap extends StatelessWidget {
  const PlanRecap(
      {super.key, required this.plan, required this.me, required this.onShare});
  final UnifiedWatchPlan plan;
  final PlanPerson me;
  final ValueChanged<bool>? onShare;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: MovieRatingPrivacy.instance,
      builder: (context, _) {
        final hide = MovieRatingPrivacy.instance.hides(plan.selectedMovieId);
        final entries = plan.going.where((p) => p.logged).toList();
        final scores =
            entries.map((p) => p.recapRating).whereType<int>().toList();
        final date = me.watchedAt;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(
                  hide || scores.isEmpty
                      ? 'Your film night'
                      : 'One film. ${scores.length} shared ${scores.length == 1 ? 'rating' : 'ratings'}.',
                  style: Theme.of(context).textTheme.titleLarge),
              Text(date == null
                  ? 'Your watch date is unknown'
                  : 'You watched on ${MaterialLocalizations.of(context).formatMediumDate(date.toLocal())}'),
              if (!hide && scores.isNotEmpty)
                Text(
                    '${(scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(1)}/10 · shared average',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: context.colors.primaryText)),
              PlanSummaryRows(children: [
                for (final p in entries)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: PlanAvatar(user: p.user),
                      title: Text(p.id == me.id ? 'You' : p.user.displayName),
                      subtitle: Text(p.hasReview
                          ? 'Watch logged · review available'
                          : 'Watch logged'),
                      trailing: !hide && p.recapRating != null
                          ? Text('${p.recapRating}/10')
                          : null)
              ]),
              if (me.rated &&
                  !plan.closed &&
                  !plan.solo &&
                  (me.canShareRating || me.shareRating))
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Share my rating with this plan'),
                    subtitle: const Text(
                        'Only shared ratings count towards the average.'),
                    value: me.shareRating,
                    onChanged: onShare),
            ]);
      });
}
