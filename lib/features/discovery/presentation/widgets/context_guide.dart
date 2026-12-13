import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_sheet_layout.dart';
part 'context_guide_example.dart';

typedef ContextGuideLesson = (IconData, String, String);

enum ContextGuide {
  diary(
    'Diary guide',
    'Every watch has a story.',
    'A place for what you watched, when you watched it and what stayed with you.',
    (
      Icons.calendar_today_outlined,
      'Keep the date',
      'Log a film on the day you saw it. Ratings and reviews are optional.'
    ),
    (
      Icons.repeat_rounded,
      'Come back to a film',
      'Each rewatch gets its own diary entry, so you can revisit what you thought the first time.'
    ),
    'What’s private?',
    'Diary notes are private. You can write a separate review and mark spoilers before sharing.',
    'Log a watch',
  ),
  lists(
    'Lists guide',
    'Make a list that’s yours.',
    'A theme, a mood, a pile of favourites. Keep your collections together.',
    (
      Icons.playlist_add_rounded,
      'Build around an idea',
      'Name your list, then add the films that belong together.'
    ),
    (
      Icons.group_outlined,
      'Choose who’s involved',
      'Keep a list private, share it or invite friends to add films.'
    ),
    'Making a list for a streaming service?',
    'Choose Services in your Watchlist to see which saved titles are included with your subscriptions.',
    'Create a list',
  ),
  plans(
    'Watch Plans guide',
    'Pick a film. Make a plan.',
    'Bring the film and the people together. Work out the date when you’re ready.',
    (
      Icons.event_outlined,
      'Leave room for real life',
      'Plan a solo watch or invite your people. You can choose the date later.'
    ),
    (
      Icons.check_circle_outline,
      'Keep your own take',
      'After watching together, everyone can add their own rating and review.'
    ),
    'Is this the same as Watch soon?',
    'Watch soon marks a personal priority. A Watch Plan keeps the film, people and arrangements for an upcoming watch together.',
    'Make a watch plan',
  ),
  tv(
    'Episode progress guide',
    'Pick up where you left off.',
    'Log the episodes you finish. See what comes next without keeping count yourself.',
    (
      Icons.check_circle_outline,
      'Log the episode you’ve seen',
      'Mark an episode watched to update your place. You can add a show or season rating separately.'
    ),
    (
      Icons.checklist_rounded,
      'Watched a few more?',
      'Mark episodes individually or use Mark season watched for the released episodes in a season.'
    ),
    'Do season ratings change progress?',
    'A season rating records your opinion. Marking episodes watched updates your progress.',
    'See episode progress',
  ),
  ratings(
    'Ratings & reviews guide',
    'Your take, in a number.',
    'Give a film or show a score. Add the words if you have more to say.',
    (
      Icons.star_border_rounded,
      'Make it your opinion',
      'Choose a score from 1 to 10. You can also log a watch without rating it.'
    ),
    (
      Icons.chat_bubble_outline_rounded,
      'Say why it stayed with you',
      'Write a review when you want to go further. Mark spoilers before sharing.'
    ),
    'Which score am I looking at?',
    'Your rating is your own. FlixScore averages Flixie ratings, and TMDB shows its community’s average. A season rating applies to that season.',
    'Try a rating',
  );

  const ContextGuide(this.tooltip, this.title, this.intro, this.first,
      this.second, this.question, this.answer, this.action);
  final String tooltip, title, intro, question, answer, action;
  final ContextGuideLesson first, second;
}

enum _Result { start, watchlist }

/// Instructional examples are local. The launching feature owns the real action.
class ContextGuideButton extends StatelessWidget {
  const ContextGuideButton(
      {super.key,
      required this.guide,
      required this.onStart,
      this.onOpenWatchlist,
      this.color,
      this.actionLabel});
  final ContextGuide guide;
  final VoidCallback onStart;
  final VoidCallback? onOpenWatchlist;
  final Color? color;
  final String? actionLabel;

  Future<void> _open(BuildContext context) async {
    final auth = context.read<AuthProvider?>();
    final owner = auth?.dbUser?.id;
    final result = await showModalBottomSheet<_Result>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: context.colors.surface,
      constraints: BoxConstraints(
          maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .92),
      builder: (_) => _GuideSheet(
          guide: guide,
          actionLabel: actionLabel ?? guide.action,
          hasWatchlistLink: onOpenWatchlist != null),
    );
    if (!context.mounted ||
        result == null ||
        !identical(auth, context.read<AuthProvider?>()) ||
        auth?.dbUser?.id != owner) {
      return;
    }
    if (result == _Result.watchlist) {
      onOpenWatchlist?.call();
    } else {
      onStart();
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: guide.tooltip,
        icon: Icon(Icons.help_outline_rounded, color: color),
        onPressed: () => _open(context),
      );
}

class _GuideSheet extends StatelessWidget {
  const _GuideSheet(
      {required this.guide,
      required this.hasWatchlistLink,
      required this.actionLabel});
  final ContextGuide guide;
  final bool hasWatchlistLink;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final body = theme.bodyMedium
        ?.copyWith(fontSize: 14, height: 1.5, color: context.colors.light);
    return FlixieSheetLayout(
      header: Stack(alignment: Alignment.topCenter, children: [
        Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                    color: context.colors.medium,
                    borderRadius: BorderRadius.circular(4)))),
        Align(
            alignment: Alignment.centerRight,
            child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: IconButton(
                    tooltip: 'Close guide',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded)))),
      ]),
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
            header: true,
            child: Text(guide.title,
                style: theme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800))),
        const SizedBox(height: 8),
        Text(guide.intro, style: body),
        const Divider(height: 30),
        _ContextGuideExample(guide: guide),
        const Divider(height: 30),
        for (final (icon, title, description) in [
          guide.first,
          guide.second
        ]) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 18, color: context.colors.primaryText)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: theme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: context.colors.textPrimary)),
                  const SizedBox(height: 3),
                  Text(description, style: body),
                ])),
          ]),
          const SizedBox(height: 14),
        ],
        const Divider(height: 1),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(guide.question,
              style: theme.titleSmall
                  ?.copyWith(color: context.colors.primaryText)),
          children: [
            Text(guide.answer, style: body),
            if (hasWatchlistLink)
              TextButton(
                  onPressed: () => Navigator.pop(context, _Result.watchlist),
                  child: const Text('Open Watchlist')),
          ],
        ),
      ]),
      footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
                onPressed: () => Navigator.pop(context, _Result.start),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: Text(actionLabel, textAlign: TextAlign.center)),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it')),
          ]),
    );
  }
}
