String discussionBoundary(Map<String, dynamic> row) => switch (row['spoiler']) {
      'episode' => 'Spoilers through S${row['season']} E${row['episode']}',
      'full' => 'Full-title spoilers',
      _ => 'Spoiler-free'
    };

String communityRelativeTime(DateTime created, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(created);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes}m ago';
  if (age.inDays < 1) return '${age.inHours}h ago';
  if (age.inDays == 1) return 'Yesterday';
  return '${age.inDays}d ago';
}
