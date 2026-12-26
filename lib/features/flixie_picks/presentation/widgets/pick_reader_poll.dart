import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import '../../data/flixie_picks_catalog.dart';
import '../../models/flixie_pick.dart';
import '../../models/pick_poll.dart';

/// Remount for each article and account. Never persist a guest's selection.
class PickReaderPoll extends StatefulWidget {
  PickReaderPoll(
      {required this.pick, required this.ownerId, required this.onMatch})
      : super(key: ValueKey((pick.slug, pick.poll, ownerId)));
  final FlixiePick pick;
  final String? ownerId;
  final ValueChanged<String> onMatch;
  @override
  State<PickReaderPoll> createState() => _PickReaderPollState();
}

class _PickReaderPollState extends State<PickReaderPoll> {
  PickVote? _vote;
  String? _choice;
  bool _editing = false,
      _busy = false,
      _readFailed = false,
      _saveFailed = false;

  @override
  void initState() {
    super.initState();
    if (widget.ownerId != null) _request();
  }

  Future<void> _request({String? filmId}) async {
    if (_busy || widget.ownerId == null) return;
    setState(() {
      _busy = true;
      _readFailed = _saveFailed = false;
    });
    final catalog =
        context.read<FlixiePicksCatalog?>() ?? FlixiePicksCatalog.instance;
    try {
      final vote = await catalog.readerVote(widget.pick, filmId: filmId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _vote = vote;
        _choice = vote?.filmId;
        _editing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _readFailed = filmId == null;
        _saveFailed = filmId != null;
      });
    }
  }

  void _submit() {
    if (widget.ownerId == null) {
      GuestAccess.require(context,
          path: widget.pick.path,
          title: 'Sign in to vote',
          message:
              'Come back to this poll after signing in to confirm your vote and see the results.');
      return;
    }
    if (_choice != null) _request(filmId: _choice);
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.pick.poll!, vote = _vote;
    final result = vote != null && !_editing;
    final theme = Theme.of(context).textTheme;
    final match =
        widget.pick.films.where((film) => film.id == _choice).firstOrNull;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Reader poll',
          style: theme.labelLarge?.copyWith(color: context.colors.primaryText)),
      const SizedBox(height: 6),
      Text(poll.question, style: theme.titleLarge),
      const SizedBox(height: 12),
      if (_readFailed)
        OutlinedButton(
            onPressed: _request, child: const Text('Retry loading your vote'))
      else if (_busy && _choice == null)
        const LinearProgressIndicator(semanticsLabel: 'Checking your vote')
      else ...[
        if (result) ...[
          for (final option in poll.options)
            _PollResult(
                label: option.label,
                percentage: vote.percentages[option.filmId]!,
                selected: option.filmId == vote.filmId),
          Text(vote.totalVotes == 1 ? '1 vote' : '${vote.totalVotes} votes',
              style: theme.bodySmall),
          Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  onPressed: () => setState(() => _editing = true),
                  child: const Text('Change vote'))),
        ] else ...[
          for (final option in poll.options)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: _choice == option.filmId,
              leading: Icon(_choice == option.filmId
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off),
              title: Text(option.label, style: theme.bodyMedium),
              onTap: _busy
                  ? null
                  : () => setState(() {
                        _choice = option.filmId;
                        _saveFailed = false;
                      }),
            ),
          if (_saveFailed)
            const Text('Couldn’t confirm your vote. Please try again.'),
          FilledButton(
              onPressed: _busy || _choice == null || _choice == vote?.filmId
                  ? null
                  : _submit,
              child: Text(_busy
                  ? 'Saving…'
                  : widget.ownerId == null
                      ? 'Sign in to vote'
                      : _editing
                          ? 'Update vote'
                          : 'Vote')),
          if (_editing)
            TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _choice = vote?.filmId;
                          _editing = _saveFailed = false;
                        }),
                child: const Text('Cancel')),
        ],
        if (match != null && !poll.titles)
          TextButton.icon(
              onPressed: () => widget.onMatch(match.id),
              icon: const Icon(Icons.arrow_upward, size: 18),
              label: Text('Your next recommended watch · ${match.title}')),
      ]
    ]);
  }
}

class _PollResult extends StatelessWidget {
  const _PollResult(
      {required this.label, required this.percentage, required this.selected});
  final String label;
  final int percentage;
  final bool selected;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(children: [
        Row(children: [
          if (selected) ...[
            Icon(Icons.check_circle,
                size: 18,
                color: context.colors.primaryText,
                semanticLabel: 'Your vote'),
            const SizedBox(width: 6),
          ],
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text('$percentage%', style: Theme.of(context).textTheme.labelLarge),
        ]),
        const SizedBox(height: 6),
        ExcludeSemantics(
            child: LinearProgressIndicator(
                value: percentage / 100,
                borderRadius: BorderRadius.circular(4),
                minHeight: 6)),
      ]));
}
