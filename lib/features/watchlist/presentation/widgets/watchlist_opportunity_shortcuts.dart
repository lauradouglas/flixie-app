import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import '../../models/watchlist_opportunity.dart';
import '../controllers/watchlist_opportunity_controller.dart';

class WatchlistOpportunityShortcuts extends StatelessWidget {
  const WatchlistOpportunityShortcuts(
      {super.key,
      required this.controller,
      required this.active,
      required this.onSelected,
      required this.onSetup});
  final WatchlistOpportunityController controller;
  final WatchlistOpportunityKind? active;
  final ValueChanged<WatchlistOpportunityKind?> onSelected;
  final VoidCallback onSetup;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('From your saved films'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final kind in WatchlistOpportunityKind.values)
            FlixiePill.action(
                selected: active == kind,
                label: Text(controller.requested
                    ? '${kind.label} · ${controller.count(kind)}'
                    : kind.label),
                onPressed: () {
                  if (!controller.servicesConfigured &&
                      kind != WatchlistOpportunityKind.cinema) {
                    onSetup();
                    return;
                  }
                  onSelected(active == kind ? null : kind);
                }),
          if (active != null)
            TextButton(
                onPressed: () => onSelected(null),
                child: const Text('All saved titles')),
        ]),
        if (controller.loading)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Checking your saved films…',
                  style: TextStyle(fontSize: 12, color: context.colors.light))),
        if (controller.requested &&
            !controller.loading &&
            (!controller.complete(WatchlistOpportunityKind.cinema) ||
                controller.servicesConfigured &&
                    WatchlistOpportunityKind.values
                        .any((k) => !controller.complete(k))))
          TextButton.icon(
              onPressed: controller.refresh,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Some updates couldn’t load · Retry')),
        if (active != null)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                  switch (active!) {
                    WatchlistOpportunityKind.newOnServices =>
                      'Confirmed changes spotted in the last 7 days. Tracking starts from your first check; notifications can stay off.',
                    WatchlistOpportunityKind.cinema =>
                      'Cinema releases in ${controller.region} in the last 28 days. Check your local showtimes.',
                    WatchlistOpportunityKind.onServices =>
                      'Films included with your selected subscriptions in ${controller.region}.',
                  },
                  style: Theme.of(context).textTheme.bodyMedium)),
      ]));
}
