import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_calendar_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/diary_entry_preview.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';

/// Called after the composer closes, using the committed entry, never a draft.
/// Explicit reviews/invitations take precedence over an automatic introduction.
Future<bool> showWatchLogFeedback(BuildContext context,
    {required MovieWatchEntry entry,
    required bool Function() isCurrent,
    String? title,
    String? posterPath,
    bool allowGuidance = true,
    AccountGuidanceStore store = const AccountGuidanceStore()}) async {
  bool active() =>
      context.mounted &&
      isCurrent() &&
      context.read<AuthProvider>().dbUser?.id == entry.userId;
  if (!active() ||
      entry.removed ||
      ModalRoute.of(context)?.isCurrent == false) {
    return false;
  }
  final ready = context.read<AuthProvider>().dbUser?.completedSetup == true;
  final first = allowGuidance &&
      ready &&
      await store.claim(entry.userId, 'film-logged', isCurrent: active);
  if (!context.mounted ||
      !active() ||
      ModalRoute.of(context)?.isCurrent == false) {
    return false;
  }
  if (first && ModalRoute.of(context)?.isCurrent != false) {
    var openDiary = false;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .88,
        maxWidth: 560,
        builder: (_) => AccountPromptGuard(
            owner: entry.userId,
            child: LoggedFilmGuidance(
                entry: entry,
                title: title,
                posterPath: posterPath,
                onDiary: () => openDiary = true)));
    if (context.mounted && openDiary && active()) {
      context.push('/profile/diary');
    }
    return true;
  }
  ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: FlixieToastType.success,
      content: const Text('Watch saved to your diary'),
      action: SnackBarAction(
          label: 'View diary',
          onPressed: () {
            if (active()) context.push('/profile/diary');
          })));
  return false;
}

class LoggedFilmGuidance extends StatelessWidget {
  const LoggedFilmGuidance(
      {super.key,
      required this.entry,
      required this.onDiary,
      this.title,
      this.posterPath});
  final MovieWatchEntry entry;
  final VoidCallback onDiary;
  final String? title, posterPath;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Icon(Icons.check, color: context.colors.secondary, size: 18),
                  const SizedBox(width: 6),
                  Text('Watch saved',
                      style: TextStyle(color: context.colors.secondary))
                ]),
                const SizedBox(height: 10),
                Text('Added to your diary',
                    style: Theme.of(context).textTheme.headlineSmall),
              ])),
          if (MediaQuery.textScalerOf(context).scale(1) <= 1.4) ...[
            const SizedBox(width: 12),
            Image.asset('assets/splash/pip/ticket.png',
                width: 62,
                height: 66,
                fit: BoxFit.contain,
                excludeFromSemantics: true),
          ]
        ]),
        const SizedBox(height: 18),
        Text('Your film night has a place to come back to.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 18),
        Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: diaryPaper, borderRadius: BorderRadius.circular(14)),
            child: DiaryEntryPreview(
                entry: entry, title: title, posterPath: posterPath)),
        const SizedBox(height: 20),
        FilledButton.icon(
            onPressed: () {
              onDiary();
              Navigator.pop(context);
            },
            icon: const Icon(Icons.auto_stories_outlined),
            label: const Text('View in diary')),
        const SizedBox(height: 6),
        TextButton(
            onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ]);
}
