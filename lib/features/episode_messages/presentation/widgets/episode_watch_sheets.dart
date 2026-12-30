import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/episode_message.dart';
import '../controllers/episode_thread_controller.dart';
import 'episode_message_widgets.dart';

Future<void> logEpisode(BuildContext context,
    EpisodeThreadController controller, EpisodeEnvelope entry) async {
  final target = entry.target;
  var yesterday = false;
  var includeEarlier = false;
  final selection = await messageSheet<(DateTime, bool)>(
      context, controller.owner, StatefulBuilder(builder: (context, update) {
    Widget option(bool all, String title, String detail) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(detail),
        trailing: Icon(
            includeEarlier == all
                ? Icons.check_circle
                : Icons.radio_button_unchecked,
            color: context.colors.primaryText),
        onTap: () => update(() => includeEarlier = all));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MessageHeading('Log episode ${target.number}'),
      const SizedBox(height: 10),
      const Text('When did you watch it?',
          style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 10, children: [
        for (final (i, day) in ['Today', 'Yesterday'].indexed)
          FlixiePill.choice(
              label: Text(day),
              selected: yesterday == (i == 1),
              onSelected: (_) => update(() => yesterday = i == 1))
      ]),
      if (entry.earlier.isNotEmpty) ...[
        const SizedBox(height: 16),
        const Text('What did you watch?',
            style: TextStyle(fontWeight: FontWeight.bold)),
        option(false, 'Just episode ${target.number}',
            'Leave earlier episodes unchanged'),
        const Divider(height: 1),
        option(true, 'Through episode ${target.number}',
            'Include ${entry.earlier.length} earlier ${entry.earlier.length == 1 ? 'episode' : 'episodes'} in season ${target.season}'),
      ],
      const SizedBox(height: 16),
      const Text('This unlocks the message. You decide when to open it.'),
      const SizedBox(height: 20),
      FilledButton.icon(
          onPressed: () {
            final now = DateTime.now();
            Navigator.pop(context, (
              yesterday ? DateTime(now.year, now.month, now.day - 1, 12) : now,
              includeEarlier
            ));
          },
          icon: const Icon(Icons.check),
          label: Text(
              includeEarlier ? 'Mark episodes as watched' : 'Mark as watched',
              textAlign: TextAlign.center)),
      TextButton(
          onPressed: () => Navigator.pop(context), child: const Text('Not yet'))
    ]);
  }));
  if (context.mounted && selection != null && controller.envelope == entry) {
    await controller.changeWatch(date: selection.$1, catchUp: selection.$2);
  }
}

Future<void> removeEpisodeWatch(BuildContext context,
    EpisodeThreadController controller, EpisodeEnvelope entry) async {
  final remove = await messageSheet<bool>(
      context,
      controller.owner,
      Builder(
          builder: (context) =>
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const MessageHeading('Remove this watch?'),
                const SizedBox(height: 12),
                Text(
                    'Removing ${entry.target.code} hides the message and any replies until you log this episode again. Other episodes won’t change.'),
                const SizedBox(height: 20),
                FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: context.colors.danger),
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Remove watch')),
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Keep as watched'))
              ])));
  if (context.mounted && remove == true && controller.envelope == entry) {
    await controller.changeWatch();
  }
}
