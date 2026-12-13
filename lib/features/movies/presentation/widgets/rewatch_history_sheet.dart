import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/profile/presentation/widgets/watched_with_row.dart';
import '../../models/rewatch_reflection.dart';
import 'rewatch_reflection_sheet.dart';

class RewatchHistorySheet extends StatefulWidget {
  const RewatchHistorySheet(
      {super.key,
      required this.movieTitle,
      required this.loadHistory,
      required this.loadReflections,
      required this.onReflect});
  final String movieTitle;
  final Future<List<MovieWatchEntry>> Function() loadHistory;
  final Future<List<RewatchReflection>> Function() loadReflections;
  final Future<void> Function(
      MovieWatchEntry current, MovieWatchEntry previous, String body) onReflect;
  @override
  State<RewatchHistorySheet> createState() => _RewatchHistorySheetState();
}

class _RewatchHistorySheetState extends State<RewatchHistorySheet> {
  List<MovieWatchEntry> _history = [];
  List<RewatchReflection> _reflections = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final history = await widget.loadHistory();
      if (!mounted) return;
      setState(() => _history = history.where((e) => !e.removed).toList()
        ..sort((a, b) => (b.watchedAt ?? '').compareTo(a.watchedAt ?? '')));
      final reflections = await widget.loadReflections();
      if (mounted) setState(() => _reflections = reflections);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Couldn’t load all of your reflections. Your watches are still saved.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
        height: MediaQuery.sizeOf(context).height * .9,
        decoration: BoxDecoration(
            color: colors.background,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28))),
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 8),
              child: Row(children: [
                Expanded(
                    child: Text(widget.movieTitle,
                        style: TextStyle(
                            color: colors.light,
                            fontWeight: FontWeight.w800,
                            fontSize: 22))),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close watch history',
                    icon: const Icon(Icons.close))
              ])),
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Your history with this film',
                            style: TextStyle(
                                color: colors.medium,
                                fontSize: 14,
                                height: 1.5)),
                        const SizedBox(height: 24),
                        if (_loading)
                          const Center(child: CircularProgressIndicator()),
                        if (_error != null) ...[
                          Text(_error!,
                              style: TextStyle(
                                  color: colors.medium, fontSize: 14)),
                          TextButton(
                              onPressed: _loading ? null : _load,
                              child: const Text('Retry reflections'))
                        ],
                        if (!_loading && _history.isEmpty && _error == null)
                          Text('No watches logged yet.',
                              style: TextStyle(color: colors.medium)),
                        for (final entry in _history)
                          Builder(builder: (context) {
                            final reflection = _reflections
                                .where((r) => r.watchEntryId == entry.id)
                                .firstOrNull;
                            final previous = previousWatchFor(
                                entry,
                                reflection == null
                                    ? _history
                                    : _history
                                        .where((watch) =>
                                            watch.id ==
                                            reflection.previousWatchEntryId)
                                        .toList());
                            final people = {
                              for (final person in [
                                ...entry.allCompanions,
                                ...entry.groupCompanions
                              ])
                                person.id: person
                            }.values.toList();
                            return Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    top: 4, right: 14),
                                                child: Icon(
                                                    Icons.radio_button_checked,
                                                    size: 17,
                                                    color: colors.primary)),
                                            Expanded(
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                  Text(
                                                      reflectionDate(
                                                          entry.watchedAt),
                                                      style: TextStyle(
                                                          color: colors.light,
                                                          fontSize: 16,
                                                          fontWeight:
                                                              FontWeight.w700)),
                                                  const SizedBox(height: 4),
                                                  Wrap(
                                                      spacing: 12,
                                                      runSpacing: 6,
                                                      children: [
                                                        Text(
                                                            reflectionRating(
                                                                entry.rating),
                                                            style: TextStyle(
                                                                color: colors
                                                                    .primary,
                                                                fontSize: 14,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700)),
                                                        if (entry
                                                            .watchedAtCinema)
                                                          Text('Cinema',
                                                              style: TextStyle(
                                                                  color: colors
                                                                      .medium,
                                                                  fontSize:
                                                                      14)),
                                                        if (previous != null)
                                                          Text('Rewatch',
                                                              style: TextStyle(
                                                                  color: colors
                                                                      .medium,
                                                                  fontSize: 14))
                                                      ]),
                                                  if (people.isNotEmpty) ...[
                                                    const SizedBox(height: 10),
                                                    WatchedWithRow(
                                                        companions: people)
                                                  ],
                                                  if (entry.externalInvite !=
                                                      null) ...[
                                                    const SizedBox(height: 10),
                                                    Text(
                                                        'With ${entry.externalInvite!.displayName}',
                                                        style: TextStyle(
                                                            color:
                                                                colors.medium,
                                                            fontSize: 14)),
                                                  ],
                                                  if (entry.notes
                                                          ?.trim()
                                                          .isNotEmpty ==
                                                      true) ...[
                                                    const SizedBox(height: 12),
                                                    Text(entry.notes!,
                                                        style: TextStyle(
                                                            color: colors.light,
                                                            fontSize: 14,
                                                            height: 1.5))
                                                  ],
                                                  if (reflection != null) ...[
                                                    const SizedBox(height: 14),
                                                    Row(children: [
                                                      Icon(Icons.lock_outline,
                                                          size: 14,
                                                          color: colors.medium),
                                                      const SizedBox(width: 6),
                                                      Text('Private reflection',
                                                          style: TextStyle(
                                                              color:
                                                                  colors.medium,
                                                              fontSize: 12))
                                                    ]),
                                                    const SizedBox(height: 6),
                                                    Text(reflection.body,
                                                        style: TextStyle(
                                                            color: colors.light,
                                                            fontSize: 14,
                                                            height: 1.5))
                                                  ],
                                                  if (previous != null)
                                                    TextButton(
                                                        onPressed: _loading
                                                            ? null
                                                            : () async {
                                                                await widget.onReflect(
                                                                    entry,
                                                                    previous,
                                                                    reflection
                                                                            ?.body ??
                                                                        '');
                                                                if (mounted) {
                                                                  _load();
                                                                }
                                                              },
                                                        child: Text(reflection ==
                                                                null
                                                            ? 'Compare this rewatch'
                                                            : 'Edit reflection'))
                                                ]))
                                          ]),
                                      const SizedBox(height: 16),
                                      Divider(
                                          color: colors.medium
                                              .withValues(alpha: .2))
                                    ]));
                          })
                      ])))
        ]));
  }
}
