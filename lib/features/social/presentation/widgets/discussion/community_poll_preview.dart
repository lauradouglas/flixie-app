import 'package:flutter/material.dart';
import 'community_poll_deadline.dart';

/// Read-only results in the feed; voting remains in the full discussion.
class CommunityPollPreview extends StatelessWidget {
  const CommunityPollPreview(
      {super.key, required this.poll, required this.onOpen});
  final Map<String, dynamic> poll;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final count = poll['optionCount'] as int?;
    var options = (poll['options'] as List? ?? []).cast<Map<String, dynamic>>();
    // Older servers return every option in nomination order. Rank a copy
    // once per preview build, outside the deadline's periodic updates.
    if (count == null) {
      options = options.toList()
        ..sort((a, b) {
          final votes = (b['votes'] as int).compareTo(a['votes'] as int);
          return votes != 0
              ? votes
              : '${a['title']}'.compareTo('${b['title']}');
        });
    }
    return CommunityPollDeadline(
        poll: poll,
        builder: (closed, label) =>
            _content(context, closed, label, options, count ?? options.length));
  }

  Widget _content(BuildContext context, bool closed, Widget label,
      List<Map<String, dynamic>> options, int optionCount) {
    final scheme = Theme.of(context).colorScheme;
    final total = poll['totalVotes'] as int? ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final option in options.take(3))
        TextButton(
            onPressed: onOpen,
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 9),
                foregroundColor: scheme.onSurface,
                alignment: Alignment.centerLeft),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Text('${option['title']}',
                        style: const TextStyle(fontWeight: FontWeight.w700))),
                const SizedBox(width: 12),
                Text(
                    '${total == 0 ? 0 : ((option['votes'] as int) / total * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              if (poll['selectedOptionId'] == option['id'])
                Text('Your pick',
                    style: TextStyle(fontSize: 12, color: scheme.primary)),
              const SizedBox(height: 7),
              ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : (option['votes'] as int) / total,
                    minHeight: 5,
                    color: scheme.primary,
                    backgroundColor: scheme.primaryContainer,
                    semanticsLabel: '${option['title']} share of votes',
                    semanticsValue:
                        '${total == 0 ? 0 : ((option['votes'] as int) / total * 100).round()}',
                  )),
            ])),
      if (optionCount > 3)
        Text('+${optionCount - 3} more titles',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
      for (final option in options.skip(3))
        if (option['id'] == poll['selectedOptionId'])
          Text('Your pick: ${option['title']}',
              style: TextStyle(
                  color: scheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Text(
          total == 0
              ? 'No votes yet'
              : '$total ${total == 1 ? 'vote' : 'votes'}',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
      const SizedBox(height: 8),
      label,
      const SizedBox(height: 12),
      SizedBox(
          width: double.infinity,
          child: FilledButton(
              onPressed: onOpen,
              child: Text(closed ? 'View results' : 'Vote or add a title'))),
    ]);
  }
}
