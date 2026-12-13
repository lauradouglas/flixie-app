import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/pip_reaction.dart';
import 'package:flixie_app/models/activity_reaction.dart';

/// Compact controls backed by the same activity state as full posts.
class ActivityReactionControls extends StatelessWidget {
  const ActivityReactionControls(
      {super.key,
      required this.reactions,
      required this.busy,
      this.onReact,
      this.onSelected});
  final ActivityReactionSummary reactions;
  final bool busy;
  final ValueChanged<BuildContext>? onReact;
  final ValueChanged<String?>? onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (onReact != null)
              Builder(
                  builder: (anchor) => IconButton(
                      key: const ValueKey('activity-react'),
                      tooltip: busy ? 'Saving reaction' : 'React',
                      onPressed: busy ? null : () => onReact!(anchor),
                      style: IconButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          foregroundColor: context.colors.primaryText),
                      icon: const Icon(Icons.add_reaction_outlined, size: 20))),
            for (final reaction in ActivityReaction.values)
              if ((reactions.counts[reaction.emoji] ?? 0) > 0)
                Semantics(
                    selected: reactions.mine == reaction.emoji,
                    child: TextButton.icon(
                        onPressed: busy || onSelected == null
                            ? null
                            : () => onSelected!(reactions.mine == reaction.emoji
                                ? null
                                : reaction.emoji),
                        style: TextButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            backgroundColor: reactions.mine == reaction.emoji
                                ? context.colors.primaryText
                                    .withValues(alpha: .12)
                                : null),
                        icon: PipReaction(reaction.emoji, size: 26),
                        label: Text('${reactions.counts[reaction.emoji]}',
                            semanticsLabel:
                                '${reaction.label}: ${reactions.counts[reaction.emoji]}${reactions.mine == reaction.emoji ? ', tap to remove' : ''}'))),
          ]);
}
