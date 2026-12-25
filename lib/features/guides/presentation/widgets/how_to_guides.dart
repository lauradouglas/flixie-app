import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';
import 'guide_sheet.dart';

/// The host owns the scroll view so closing a guide returns to the same row.
class HowToGuides extends StatelessWidget {
  const HowToGuides({super.key, this.enabled = true, this.showHeading = true});
  final bool enabled, showHeading;

  IconData _icon(Walkthrough guide) => switch (guide) {
        Walkthrough.rateAndLog => Icons.star_outline_rounded,
        Walkthrough.addFavourite => Icons.favorite_border_rounded,
        Walkthrough.rankFavourites => Icons.format_list_numbered_rounded,
        Walkthrough.rewatch => Icons.replay_rounded,
        Walkthrough.services => Icons.live_tv_rounded,
        Walkthrough.episodeCatchUp => Icons.done_all_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (showHeading) ...[
        Semantics(
            header: true,
            child: Text('How-to guides', style: theme.headlineSmall)),
        const SizedBox(height: 6),
        Text(
            'Read the steps, watch a ${Walkthrough.trailerSeconds}-second trailer or practise with an example.',
            style: theme.bodyMedium?.copyWith(color: context.colors.light)),
        const SizedBox(height: 14),
      ],
      Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (final guide in Walkthrough.values) ...[
              if (guide.index > 0)
                Divider(
                    height: 1,
                    indent: 54,
                    endIndent: 14,
                    color: context.colors.tabBarBorder),
              InkWell(
                key: ValueKey(guide),
                onTap: enabled ? () => showGuide(context, guide) : null,
                child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 16),
                    child: Row(children: [
                      Icon(_icon(guide), color: context.colors.primaryText),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Text(guide.title,
                              style: theme.titleSmall?.copyWith(
                                  color: enabled
                                      ? context.colors.textPrimary
                                      : context.colors.medium,
                                  fontWeight: FontWeight.w700))),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right_rounded,
                          color: context.colors.light, size: 20),
                    ])),
              ),
            ],
          ])),
    ]);
  }
}
