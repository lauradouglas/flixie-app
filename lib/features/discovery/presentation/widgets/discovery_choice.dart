import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:go_router/go_router.dart';
import '../../models/discovery_topic.dart';

String discoveryPath({DiscoveryTopic? topic, bool returning = false}) => Uri(
        path: '/explore-flixie',
        queryParameters: topic != null
            ? {'topic': topic.name}
            : returning
                ? {'view': 'returning'}
                : null)
    .toString();

class DiscoveryChoice extends StatelessWidget {
  const DiscoveryChoice(
      {super.key,
      required this.title,
      required this.icon,
      required this.onTap,
      this.description,
      this.filled = false});
  final String title;
  final String? description;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  @override
  Widget build(BuildContext context) => Material(
        color: filled ? context.colors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: filled ? 16 : 0, vertical: 14),
              child: Row(children: [
                Icon(icon, color: context.colors.primaryText),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if (description != null) ...[
                        const SizedBox(height: 5),
                        Text(description!,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.colors.light))
                      ],
                    ])),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right_rounded, size: 20),
              ])),
        ),
      );
}

/// One optional choice sheet, then close it before opening a destination.
Future<void> showMoreDiscoveryChoices(BuildContext context) async {
  ModalRoute<dynamic>? choiceRoute;
  final result = await showFlixiePromptSheet<String>(
    context: context,
    maxHeightFraction: .85,
    builder: (sheet) {
      choiceRoute = ModalRoute.of(sheet);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
              child: Text('What else would you enjoy?',
                  style: Theme.of(sheet).textTheme.headlineSmall)),
          IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(sheet),
              icon: const Icon(Icons.close_rounded)),
        ]),
        const SizedBox(height: 8),
        const Text(
            'Pick one to take a look. You can always explore the rest later.'),
        const SizedBox(height: 16),
        for (final (topic, icon, title, description) in const [
          (
            DiscoveryTopic.communities,
            Icons.forum_outlined,
            'Find film people',
            'Talk films, join communities and vote.'
          ),
          (
            DiscoveryTopic.challenges,
            Icons.playlist_add_check_rounded,
            'Try a film challenge',
            'Find your next watch in a curated collection.'
          ),
          (
            DiscoveryTopic.arcade,
            Icons.sports_esports_outlined,
            'Have a little fun',
            'Play Pip games and try another round.'
          ),
          (
            DiscoveryTopic.pip,
            Icons.auto_awesome_outlined,
            'Make Flixie my own',
            'Favourite rankings, Pip looks and earned badges.'
          ),
        ])
          DiscoveryChoice(
              title: title,
              description: description,
              icon: icon,
              onTap: () => Navigator.pop(sheet, discoveryPath(topic: topic))),
        const SizedBox(height: 12),
        FilledButton(
            onPressed: () => Navigator.pop(sheet, discoveryPath()),
            child: const Text('Explore everything')),
        TextButton(
            onPressed: () =>
                Navigator.pop(sheet, discoveryPath(returning: true)),
            child: const Text('Reasons to return')),
        TextButton(
            onPressed: () => Navigator.pop(sheet),
            child: const Text('I’ll explore on my own')),
      ]);
    },
  );
  await choiceRoute?.completed;
  if (result != null && context.mounted) context.push(result);
}
