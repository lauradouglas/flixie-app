import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/models/show.dart';
import '../../models/home_episode_progress.dart';
import '../controllers/home_continue_watching_controller.dart';

class HomeEpisodeCatchUpChoice {
  const HomeEpisodeCatchUpChoice(this.endpoint, this.watchedAt);
  final int endpoint;
  final DateTime? watchedAt;
}

class HomeEpisodeCatchUpSheet extends StatefulWidget {
  const HomeEpisodeCatchUpSheet(
      {super.key, required this.controller, required this.userId});
  final HomeContinueWatchingController controller;
  final String userId;
  @override
  State<HomeEpisodeCatchUpSheet> createState() =>
      _HomeEpisodeCatchUpSheetState();
}

class _HomeEpisodeCatchUpSheetState extends State<HomeEpisodeCatchUpSheet> {
  int? _endpoint;
  String _date = 'Not recorded';

  Future<void> _chooseEpisode(
      List<TvEpisode> options, TvEpisode selected) async {
    final owner = widget.userId;
    final showId = widget.controller.snapshot?.show.id;
    final choice = await showFlixiePromptSheet<int>(
        context: context,
        maxHeightFraction: .82,
        maxWidth: 600,
        builder: (sheetContext) {
          if (sheetContext.watch<AuthProvider>().dbUser?.id != owner ||
              widget.controller.snapshot?.show.id != showId) {
            return const Text('This progress is no longer available.');
          }
          return SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .6,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('You’re up to',
                              style:
                                  Theme.of(sheetContext).textTheme.titleLarge)),
                      IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          tooltip: 'Close episode picker',
                          icon: const Icon(Icons.close)),
                    ]),
                    const SizedBox(height: 8),
                    Expanded(
                        child: ListView.separated(
                            key: const ValueKey('catch-up-episodes'),
                            itemCount: options.length,
                            separatorBuilder: (_, __) => const Divider(),
                            itemBuilder: (context, i) {
                              final episode = options[i];
                              return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                      'Season ${episode.seasonNumber} · Episode ${episode.episodeNumber}'),
                                  selected: episode.id == selected.id,
                                  trailing: episode.id == selected.id
                                      ? const Icon(Icons.check)
                                      : null,
                                  onTap: () =>
                                      Navigator.pop(sheetContext, episode.id));
                            })),
                  ]));
        });
    if (!mounted ||
        choice == null ||
        context.read<AuthProvider>().dbUser?.id != owner ||
        widget.controller.snapshot?.show.id != showId) {
      return;
    }
    setState(() => _endpoint = choice);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final owner = context.watch<AuthProvider>().dbUser?.id;
        final snapshot = widget.controller.snapshot;
        if (owner != widget.userId ||
            snapshot == null ||
            !snapshot.supportsQuickActions) {
          return const Text('This progress is no longer available.');
        }
        final progress = HomeEpisodeProgress(snapshot.show);
        final options = progress.catchUpOptions;
        if (options.isEmpty) return const Text('No new episodes to log.');
        final selected = options.where((e) => e.id == _endpoint).firstOrNull ??
            options[(options.length < 5 ? options.length : 5) - 1];
        final range = progress.rangeTo(selected.id);
        final changes = progress.changesTo(selected.id);
        final skipped = range.length - changes.length;
        final theme = Theme.of(context).textTheme;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child:
                        Text('Watched a few more?', style: theme.titleLarge)),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close catch-up',
                    icon: const Icon(Icons.close)),
              ]),
              Text(
                  '${snapshot.show.name} · starting at ${HomeEpisodeProgress.code(options.first)}',
                  style: theme.bodyMedium),
              const SizedBox(height: 18),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final count in [1, 3, 5])
                  FlixiePill.choice(
                      label: Text('Next $count'),
                      selected: range.length == count,
                      onSelected: options.length < count
                          ? null
                          : (_) => setState(
                              () => _endpoint = options[count - 1].id)),
              ]),
              const SizedBox(height: 18),
              OutlinedButton(
                  key: const ValueKey('choose-catch-up-episode'),
                  onPressed: () => _chooseEpisode(options, selected),
                  style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(12)),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('You’re up to', style: theme.bodySmall),
                          Text(HomeEpisodeProgress.code(selected),
                              style: theme.titleMedium),
                        ])),
                    const Icon(Icons.expand_more),
                  ])),
              const SizedBox(height: 18),
              Text('Watched date', style: theme.bodySmall),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final value in ['Not recorded', 'Today', 'Yesterday'])
                  FlixiePill.choice(
                      label: Text(value),
                      selected: _date == value,
                      onSelected: (_) => setState(() => _date = value)),
              ]),
              const SizedBox(height: 20),
              Text(
                  '${changes.length} ${changes.length == 1 ? 'episode' : 'episodes'} to log',
                  style: theme.titleMedium),
              const SizedBox(height: 6),
              Text(
                  '${HomeEpisodeProgress.code(range.first)}${range.length > 1 ? ' → ${HomeEpisodeProgress.code(range.last)}' : ''}'),
              const SizedBox(height: 6),
              Text(
                  skipped > 0
                      ? '$skipped already logged · will be skipped'
                      : 'Only episodes in this range are added.',
                  style: theme.bodyMedium),
              if (options.length == 100) ...[
                const SizedBox(height: 8),
                const Text(
                    'Showing the next 100 episodes. Manage episodes to update further.'),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                  onPressed: changes.isEmpty
                      ? null
                      : () {
                          final now = DateTime.now();
                          final date = _date == 'Today'
                              ? now
                              : _date == 'Yesterday'
                                  ? DateTime(
                                      now.year, now.month, now.day - 1, 12)
                                  : null;
                          Navigator.pop(context,
                              HomeEpisodeCatchUpChoice(selected.id, date));
                        },
                  icon: const Icon(Icons.check),
                  label: Text(
                      'Log ${changes.length} ${changes.length == 1 ? 'episode' : 'episodes'}')),
            ]);
      });
}
