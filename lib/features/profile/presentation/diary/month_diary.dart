import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../../models/diary_episode.dart';
import 'diary_selection.dart';
import 'diary_calendar_sheet.dart';
import 'diary_watch_entry.dart';

class _Viewing {
  const _Viewing(this.day, {this.film, this.episode, this.rewatch = false});
  final DateTime? day;
  final MovieWatchEntry? film;
  final DiaryEpisode? episode;
  final bool rewatch;
  String get title => episode?.title ?? film?.movie?.title ?? 'View film';
  String? get poster => episode?.poster ?? film?.movie?.posterPath;
  double? get rating => episode?.rating ?? film?.rating;
  bool matches(String term) => [title, episode?.label, film?.notes]
      .any((s) => s?.toLowerCase().contains(term) == true);
}

class MonthDiary extends StatefulWidget {
  const MonthDiary(
      {super.key,
      required this.selection,
      required this.episodes,
      required this.today,
      required this.onEdit,
      required this.onLog,
      required this.onWeek});
  final DiarySelection selection;
  final List<DiaryEpisode> episodes;
  final DateTime today;
  final ValueChanged<MovieWatchEntry> onEdit;
  final ValueChanged<DateTime> onLog;
  final VoidCallback onWeek;
  @override
  State<MonthDiary> createState() => MonthDiaryState();
}

class MonthDiaryState extends State<MonthDiary> {
  late DateTime month = DateTime(widget.today.year, widget.today.month);
  DateTime? selected;
  bool calendar = false, searching = false, undated = false;
  int limit = 40;
  String query = '';
  late List<_Viewing> _all;
  @override
  void initState() {
    super.initState();
    index();
  }

  @override
  void didUpdateWidget(MonthDiary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selection != widget.selection ||
        oldWidget.episodes != widget.episodes) {
      index();
    }
  }

  void index() {
    final data = widget.selection;
    final days = <DateTime, List<_Viewing>>{
      for (final e in data.days.entries)
        e.key: [
          for (final film in e.value)
            _Viewing(e.key,
                film: film, rewatch: data.rewatches.contains(film.id))
        ]
    };
    final unknown = [
      for (final film in data.undated) _Viewing(null, film: film)
    ];
    for (final ep in widget.episodes) {
      final day = ep.date == null ? null : diaryDay(ep.date!);
      (day == null ? unknown : days.putIfAbsent(day, () => []))
          .add(_Viewing(day, episode: ep));
    }
    _all = [
      for (final day in (days.keys.toList()..sort((a, b) => b.compareTo(a))))
        ...days[day]!,
      ...unknown
    ];
  }

  void go(DateTime date) => setState(() {
        month = DateTime(date.year, date.month);
        selected = null;
        searching = undated = false;
        query = '';
        limit = 40;
      });
  void toggleSearch() => setState(() {
        searching = !searching;
        query = '';
        selected = null;
        undated = false;
        limit = 40;
      });
  void log() => widget.onLog(selected ??
      (DateUtils.isSameMonth(month, widget.today) ? widget.today : month));

  Future<void> pickMonth() async {
    int year = month.year;
    final counts = <int, int>{};
    for (final item in _all) {
      final day = item.day;
      if (day != null) {
        counts.update(day.year * 12 + day.month, (n) => n + 1,
            ifAbsent: () => 1);
      }
    }
    final choice = await showModalBottomSheet<DateTime>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
            maxWidth: 520, maxHeight: MediaQuery.sizeOf(context).height * .85),
        builder: (sheet) => StatefulBuilder(
            builder: (context, update) => ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(20),
                    children: [
                      Row(children: [
                        const Expanded(
                            child: Text('Jump to month',
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800))),
                        IconButton(
                            tooltip: 'Close',
                            onPressed: () => Navigator.pop(sheet),
                            icon: const Icon(Icons.close))
                      ]),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                                tooltip: 'Previous year',
                                onPressed: year > 1
                                    ? () => update(() => year--)
                                    : null,
                                icon: const Icon(Icons.chevron_left)),
                            Text('$year',
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold)),
                            IconButton(
                                tooltip: 'Next year',
                                onPressed: () => update(() => year++),
                                icon: const Icon(Icons.chevron_right))
                          ]),
                      LayoutBuilder(builder: (context, box) {
                        final columns =
                            MediaQuery.textScalerOf(context).scale(14) > 20
                                ? 2
                                : 3;
                        return Wrap(spacing: 8, runSpacing: 8, children: [
                          for (int i = 1; i <= 12; i++)
                            SizedBox(
                                width: (box.maxWidth + 8) / columns - 8.1,
                                child: FilledButton.tonal(
                                    style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.all(10),
                                        backgroundColor: i == month.month &&
                                                year == month.year
                                            ? context.colors.primary
                                            : null,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12))),
                                    onPressed: () =>
                                        Navigator.pop(sheet, DateTime(year, i)),
                                    child: Column(children: [
                                      Text(DateFormat.MMM()
                                          .format(DateTime(year, i))),
                                      Text('${counts[year * 12 + i] ?? 0}',
                                          style: const TextStyle(fontSize: 12))
                                    ])))
                        ]);
                      })
                    ])));
    if (mounted && choice != null) go(choice);
  }

  @override
  Widget build(BuildContext context) {
    final term = query.trim().toLowerCase();
    final current =
        _all.where((v) => DateUtils.isSameMonth(v.day, month)).toList();
    final byDay = <int, List<_Viewing>>{};
    for (final v in current) {
      byDay.putIfAbsent(v.day!.day, () => []).add(v);
    }
    final entries = term.isNotEmpty
        ? _all.where((v) => v.matches(term)).toList()
        : undated
            ? _all.where((v) => v.day == null).toList()
            : selected != null
                ? byDay[selected!.day] ?? <_Viewing>[]
                : current;
    final films = entries.where((v) => v.film != null).length;
    final episodes = entries.length - films;
    final rewatches = entries.where((v) => v.rewatch).length;
    final unknown = _all.where((v) => v.day == null).length;
    final mode = term.isEmpty && !undated;
    String count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 760;
          final list =
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (selected != null || undated)
              TextButton(
                  onPressed: () => go(month),
                  child: const Text('Show whole month')),
            if (selected != null)
              Text(DateFormat.yMMMMd().format(selected!),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            if (entries.isEmpty)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                      _all.isEmpty
                          ? 'Dear film diary,'
                          : term.isNotEmpty
                              ? 'No matching watches.'
                              : 'No watches here yet.',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold))),
            for (final (i, v) in entries.take(limit).indexed) ...[
              if (i > 0) Divider(height: 1, color: context.colors.tabBarBorder),
              _row(context, v, term.isNotEmpty)
            ],
            if (entries.length > limit)
              TextButton(
                  onPressed: () => setState(() => limit += 40),
                  child: const Text('Show more'))
          ]);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (searching)
                  TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                          hintText: 'Search all titles and notes',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                              tooltip: 'Close search',
                              onPressed: toggleSearch,
                              icon: const Icon(Icons.close))),
                      onChanged: (q) => setState(() {
                            query = q;
                            limit = 40;
                          })),
                if (mode)
                  Row(children: [
                    IconButton(
                        tooltip: 'Previous month',
                        onPressed: () =>
                            go(DateTime(month.year, month.month - 1)),
                        icon: const Icon(Icons.chevron_left)),
                    Expanded(
                        child: TextButton(
                            onPressed: pickMonth,
                            child: Text(DateFormat.yMMMM().format(month),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: context.colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)))),
                    IconButton(
                        tooltip: 'Next month',
                        onPressed: () =>
                            go(DateTime(month.year, month.month + 1)),
                        icon: const Icon(Icons.chevron_right)),
                    TextButton(
                        onPressed: () => go(widget.today),
                        child: const Text('Today'))
                  ]),
                if (!mode)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(undated ? 'Without a date' : 'Search results',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18))),
                Text(
                    [
                      count(films, 'film'),
                      count(episodes, 'episode'),
                      count(rewatches, 'rewatch')
                          .replaceAll('watchs', 'watches')
                    ].join(' · '),
                    style:
                        TextStyle(color: context.colors.light, fontSize: 14)),
                const SizedBox(height: 14),
                if (!wide && mode)
                  Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          color: context.colors.surface,
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        for (final choice in [false, true])
                          Expanded(
                              child: TextButton(
                                  style: TextButton.styleFrom(
                                      backgroundColor: calendar == choice
                                          ? context.colors.primary
                                              .withValues(alpha: .27)
                                          : null,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(9))),
                                  onPressed: () =>
                                      setState(() => calendar = choice),
                                  child: Text(choice ? 'Calendar' : 'List',
                                      style: TextStyle(
                                          color: calendar == choice
                                              ? context.colors.white
                                              : context.colors.light))))
                      ])),
                if (wide && mode)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 5, child: list),
                    const SizedBox(width: 30),
                    Expanded(flex: 4, child: _calendar(context, byDay))
                  ])
                else ...[
                  if (calendar && mode) _calendar(context, byDay),
                  if (!calendar || !mode || selected != null) list
                ],
                Wrap(alignment: WrapAlignment.center, spacing: 10, children: [
                  TextButton(
                      onPressed: widget.onWeek, child: const Text('This week')),
                  if (unknown > 0)
                    TextButton(
                        onPressed: () => setState(() {
                              selected = null;
                              undated = true;
                              searching = false;
                              query = '';
                            }),
                        child: Text('Without a date ($unknown)'))
                ])
              ]);
        }));
  }

  Widget _calendar(BuildContext context, Map<int, List<_Viewing>> days) {
    final offset = month.weekday - 1;
    final total = DateUtils.getDaysInMonth(month.year, month.month);
    Widget cell(int day) {
      final entry = days[day];
      final date = DateTime(month.year, month.month, day);
      return Semantics(
          key: ValueKey('calendar-${date.toIso8601String()}'),
          label: MaterialLocalizations.of(context).formatFullDate(date),
          selected: selected == date,
          button: true,
          child: InkWell(
              onTap: () => setState(() {
                    selected = selected == date ? null : date;
                    if (selected != null) calendar = false;
                    limit = 40;
                  }),
              child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                      color: selected == date
                          ? context.colors.primary.withValues(alpha: .38)
                          : null,
                      borderRadius: BorderRadius.circular(8)),
                  child: Column(children: [
                    Text('$day',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: DateUtils.isSameDay(date, widget.today)
                                ? context.colors.primaryText
                                : entry == null
                                    ? context.colors.medium
                                    : context.colors.white)),
                    const SizedBox(height: 4),
                    AspectRatio(
                        aspectRatio: 2 / 3,
                        child: entry == null
                            ? null
                            : Stack(fit: StackFit.expand, children: [
                                _poster(context, entry.first.poster),
                                if (entry.length > 1)
                                  Align(
                                      alignment: Alignment.topRight,
                                      child: Badge(
                                          backgroundColor:
                                              context.colors.primary,
                                          label: Text('${entry.length}')))
                              ]))
                  ]))));
    }

    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Table(children: [
          TableRow(children: [
            for (final s in 'MTWTFSS'.split(''))
              Center(
                  child: Text(s, style: TextStyle(color: context.colors.light)))
          ]),
          for (int i = 1 - offset; i <= total; i += 7)
            TableRow(children: [
              for (int d = i; d < i + 7; d++)
                d < 1 || d > total ? const SizedBox.shrink() : cell(d)
            ])
        ]));
  }

  Widget _poster(BuildContext context, String? path) {
    final fallback = ColoredBox(
        color: context.colors.surface,
        child:
            const Center(child: Icon(Icons.local_movies_outlined, size: 18)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: path == null || path.isEmpty
            ? fallback
            : Image.network(
                path.startsWith('https://')
                    ? path
                    : 'https://image.tmdb.org/t/p/w185$path',
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => fallback));
  }

  Widget _row(BuildContext context, _Viewing v, bool search) {
    final film = v.film, day = v.day, rating = v.rating;
    final people = film == null
        ? false
        : film.allCompanions.isNotEmpty || film.groupCompanions.isNotEmpty;
    void open() => context.push(film == null
        ? '/shows/${v.episode!.showId}'
        : '/movies/${film.movieId}');
    final score = rating == null
        ? null
        : Text('★ ${rating.toStringAsFixed(rating % 1 == 0 ? 0 : 1)}/10',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xffffc454)));
    return LayoutBuilder(builder: (context, box) {
      final compact =
          box.maxWidth < 340 || MediaQuery.textScalerOf(context).scale(14) > 17;
      return InkWell(
          onTap: search && day != null
              ? () {
                  go(day);
                  setState(() {
                    selected = day;
                    calendar = false;
                  });
                }
              : film == null
                  ? open
                  : () => widget.onEdit(film),
          child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(children: [
                if (!compact && day != null)
                  SizedBox(
                      width: 42,
                      child: Column(children: [
                        Text('${day.day}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                        Text(DateFormat.E().format(day),
                            style: TextStyle(
                                color: context.colors.light, fontSize: 12))
                      ])),
                InkWell(
                    onTap: open,
                    child: SizedBox(
                        width: 52,
                        height: 78,
                        child: _poster(context, v.poster))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      if ((search || compact) && day != null)
                        Text(DateFormat.yMMMd().format(day),
                            style: TextStyle(
                                color: context.colors.light, fontSize: 12)),
                      Text(v.title,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      Text(
                          [
                            v.episode?.label ?? 'Film',
                            if (v.rewatch) 'Rewatch',
                            if (film?.reviewBody?.isNotEmpty == true) 'Review',
                            if (film?.watchedAtCinema == true) 'Cinema'
                          ].join(' · '),
                          style: TextStyle(
                              color: context.colors.light, fontSize: 13)),
                      if (film?.notes?.trim().isNotEmpty == true)
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lock_outline,
                                  size: 15, color: context.colors.primaryText),
                              const SizedBox(width: 4),
                              Expanded(
                                  child: Text(film!.notes!,
                                      style: TextStyle(
                                          color: context.colors.primaryText,
                                          fontSize: 14)))
                            ]),
                      if (people)
                        TextButton(
                            onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                useRootNavigator: true,
                                useSafeArea: true,
                                isScrollControlled: true,
                                backgroundColor: diaryPaper,
                                constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * .8),
                                builder: (_) => ListView(
                                        shrinkWrap: true,
                                        padding: const EdgeInsets.all(18),
                                        children: [
                                          DiaryWatchEntry(
                                              entry: film, rewatch: v.rewatch)
                                        ])),
                            child: const Text('Watched with')),
                      if (compact && score != null) score
                    ])),
                if (!compact && score != null) score
              ])));
    });
  }
}
