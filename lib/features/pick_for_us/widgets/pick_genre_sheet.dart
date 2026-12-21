import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

const pickGenres = <int, String>{
  28: 'Action',
  12: 'Adventure',
  16: 'Animation',
  35: 'Comedy',
  80: 'Crime',
  99: 'Documentary',
  18: 'Drama',
  10751: 'Family',
  14: 'Fantasy',
  36: 'History',
  27: 'Horror',
  10402: 'Music',
  9648: 'Mystery',
  10749: 'Romance',
  878: 'Sci-fi',
  53: 'Thriller',
  10752: 'War',
  37: 'Western',
};

class PickGenreSheet extends StatefulWidget {
  const PickGenreSheet({super.key, required this.ids, required this.match});
  final List<int> ids;
  final String match;
  @override
  State<PickGenreSheet> createState() => _PickGenreSheetState();
}

class _PickGenreSheetState extends State<PickGenreSheet> {
  late final ids = widget.ids.toSet();
  late String match = widget.match;
  static const lavender = Color(0xffb694f5);
  String get explanation {
    final labels = ids.map((id) => pickGenres[id]!).toList();
    if (labels.isEmpty) return 'Pick a genre or keep your options open.';
    if (labels.length == 1) return 'A ${labels.first.toLowerCase()} film.';
    return labels.join(match == 'any' ? ' or ' : ' + ') +
        (match == 'any' ? '.' : ' in the same film.');
  }

  Widget _mode(String value, String title, String subtitle) {
    final selected = match == value;
    return Semantics(
        selected: selected,
        button: true,
        child: Material(
          color:
              selected ? lavender.withValues(alpha: .09) : Colors.transparent,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                  color: selected ? lavender : Theme.of(context).dividerColor,
                  width: selected ? 1.5 : 1)),
          child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => match = value),
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 22,
                        color: selected
                            ? lavender
                            : Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(subtitle,
                              style:
                                  const TextStyle(fontSize: 12, height: 1.4)),
                        ])),
                  ]))),
        ));
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Expanded(
                                  child: Padding(
                                      padding: EdgeInsets.only(top: 8),
                                      child: Text('What kind of film?',
                                          style: TextStyle(
                                              fontSize: 24,
                                              height: 1.2,
                                              fontWeight: FontWeight.w800)))),
                              IconButton(
                                  tooltip: 'Close genres',
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(Icons.close, size: 22)),
                            ]),
                        const SizedBox(height: 4),
                        Row(children: [
                          const Expanded(
                              child: Text('Choose up to 3 genres.',
                                  style: TextStyle(fontSize: 14, height: 1.5))),
                          Semantics(
                              liveRegion: true,
                              child: Text('${ids.length} / 3',
                                  style: const TextStyle(fontSize: 14))),
                        ]),
                        const SizedBox(height: 18),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final genre in pickGenres.entries)
                            Semantics(
                                selected: ids.contains(genre.key),
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 10),
                                      foregroundColor: ids.contains(genre.key)
                                          ? const Color(0xff181323)
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                      backgroundColor: ids.contains(genre.key)
                                          ? lavender
                                          : Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: .06),
                                      side: BorderSide.none,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      textStyle: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500)),
                                  onPressed: !ids.contains(genre.key) &&
                                          ids.length == 3
                                      ? null
                                      : () => setState(() {
                                            if (!ids.add(genre.key)) {
                                              ids.remove(genre.key);
                                            }
                                          }),
                                  child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 6,
                                      children: [
                                        if (ids.contains(genre.key))
                                          const Icon(Icons.check, size: 14),
                                        Text(genre.value,
                                            textAlign: TextAlign.center),
                                      ]),
                                )),
                        ]),
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(height: 1)),
                        const Text('How should they match?',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        LayoutBuilder(builder: (context, constraints) {
                          final choices = [
                            _mode('any', 'Any of these', 'Match at least one'),
                            _mode('all', 'All together', 'Combine every genre')
                          ];
                          return constraints.maxWidth < 320 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      20
                              ? Column(children: [
                                  choices[0],
                                  const SizedBox(height: 8),
                                  choices[1]
                                ])
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                      Expanded(child: choices[0]),
                                      const SizedBox(width: 8),
                                      Expanded(child: choices[1])
                                    ]);
                        }),
                        const SizedBox(height: 12),
                        Text(explanation,
                            style: const TextStyle(fontSize: 14, height: 1.5)),
                        const SizedBox(height: 14),
                        OutlinedButton(
                            onPressed: () => setState(() {
                                  ids.clear();
                                  ids.addAll([35, 10749]);
                                  match = 'all';
                                }),
                            style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12))),
                            child: Row(children: [
                              const Icon(Icons.auto_awesome_outlined, size: 20),
                              const SizedBox(width: 10),
                              const Expanded(
                                  child: Text('Try a romantic comedy',
                                      style: TextStyle(fontSize: 14))),
                              Icon(Icons.chevron_right,
                                  size: 20, color: context.colors.primaryText)
                            ])),
                      ]))),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: LayoutBuilder(builder: (context, constraints) {
                final reset = TextButton(
                    onPressed: () => setState(() {
                          ids.clear();
                          match = 'any';
                        }),
                    child: const Text('Reset'));
                final apply = FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                        backgroundColor: const Color(0xff7542ff),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    onPressed: () =>
                        Navigator.pop(context, (ids.toList(), match)),
                    child: Text(
                        ids.isEmpty
                            ? 'Keep it open'
                            : 'Apply ${ids.length} ${ids.length == 1 ? 'genre' : 'genres'}',
                        textAlign: TextAlign.center));
                return MediaQuery.textScalerOf(context).scale(14) > 20
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [apply, reset])
                    : Row(children: [
                        reset,
                        const SizedBox(width: 20),
                        Expanded(child: apply)
                      ]);
              })),
        ]),
      );
}
