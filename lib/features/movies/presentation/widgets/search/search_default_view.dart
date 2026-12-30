import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import '../../controllers/search_controller.dart';
import 'search_mode.dart';
import 'search_artwork.dart';

/// Device-local history and guidance; opening Search makes no catalogue read.
class SearchDefaultView extends StatelessWidget {
  const SearchDefaultView(
      {super.key,
      required this.state,
      required this.onHistory,
      this.onAdvanced});
  final SearchScreenController state;
  final ValueChanged<String> onHistory;
  final VoidCallback? onAdvanced;

  void _remove(BuildContext context, [String? term]) {
    final undo = state.removeWithUndo(term);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content:
              Text(term == null ? 'Recent searches cleared' : 'Search removed'),
          persist: false,
          action: SnackBarAction(label: 'Undo', onPressed: undo)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 685 &&
            MediaQuery.textScalerOf(context).scale(14) < 20;
        final history = state.recentSearches.isEmpty
            ? _EmptySearch(mode: state.mode, onSearch: onHistory)
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.start,
                    children: [
                      const Text('Recent searches',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5)),
                      TextButton(
                          onPressed: () => _remove(context),
                          style: TextButton.styleFrom(
                              foregroundColor: context.colors.primaryText,
                              padding: EdgeInsets.zero),
                          child: const Text('Clear all')),
                    ]),
                for (final term in state.recentSearches) ...[
                  if (term != state.recentSearches.first)
                    const Divider(height: 1),
                  _row(context, term),
                ],
              ]);
        final invite = onAdvanced == null
            ? const SizedBox.shrink()
            : _PairInvitation(onTap: onAdvanced!, wide: wide);
        return FlixieRefresh(
            onRefresh: state.refresh,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(
                  top: 16, bottom: 28 + MediaQuery.paddingOf(context).bottom),
              children: wide
                  ? [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: history),
                            const SizedBox(width: 36),
                            Expanded(flex: 6, child: invite)
                          ])
                    ]
                  : [history, const SizedBox(height: 21), invite],
            ));
      });

  Widget _row(BuildContext context, String term) {
    final info = state.detailsFor(term);
    final caption = info?.description;
    return Row(children: [
      Expanded(
          child: InkWell(
              onTap: () => onHistory(term),
              child: Container(
                constraints:
                    BoxConstraints(minHeight: info?.kind == null ? 60 : 86),
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  SizedBox(
                      width: 48,
                      child: Center(
                          child: info?.kind == null
                              ? Icon(Icons.history_rounded,
                                  color: context.colors.medium)
                              : SearchArtwork(
                                  path: info?.image,
                                  width: info?.kind == 'person' ? 48 : 44,
                                  kind: info!.kind!))),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(term,
                            style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.35)),
                        if (caption != null) ...[
                          const SizedBox(height: 4),
                          Text(caption,
                              style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: context.colors.light))
                        ],
                      ])),
                ]),
              ))),
      IconButton(
          tooltip: 'Remove $term from recent searches',
          onPressed: () => _remove(context, term),
          icon: Icon(Icons.close_rounded,
              size: 19, color: context.colors.medium)),
    ]);
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.mode, required this.onSearch});
  final SearchMode mode;
  final ValueChanged<String> onSearch;
  @override
  Widget build(BuildContext context) {
    final (prompt, examples) = switch (mode) {
      SearchMode.all => (
          'Search films, shows and people',
          ['Interstellar', 'Severance', 'Christopher Nolan']
        ),
      SearchMode.movies => ('Search for a film', ['Arrival', 'The Odyssey']),
      SearchMode.shows => ('Search for a show', ['Severance', 'The Bear']),
      SearchMode.people => (
          'Search for an actor or director',
          ['Florence Pugh', 'Christopher Nolan']
        ),
      SearchMode.companies => (
          'Search for a production company',
          ['Warner Bros.', 'A24']
        ),
      SearchMode.collections => (
          'Search for a collection',
          ['Alien', 'Spider-Man']
        ),
    };
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(children: [
          Image.asset('assets/icon/community_pips/pip-detective.png',
              height: 100, excludeFromSemantics: true),
          const SizedBox(height: 15),
          const Text('What are you looking for?',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(prompt,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.colors.light)),
          const SizedBox(height: 12),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final example in examples)
                  TextButton(
                      onPressed: () => onSearch(example),
                      style: TextButton.styleFrom(
                          backgroundColor: context.colors.surfaceElevated,
                          foregroundColor: context.colors.primaryText,
                          minimumSize: const Size(44, 46),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      child: Text(example, textAlign: TextAlign.center)),
              ]),
        ]));
  }
}

class _PairInvitation extends StatelessWidget {
  const _PairInvitation({required this.onTap, required this.wide});
  final VoidCallback onTap;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final stack = wide || MediaQuery.textScalerOf(context).scale(14) > 19;
    final pip = Image.asset('assets/icon/community_pips/pip-director.png',
        width: wide ? 114 : 88, excludeFromSemantics: true);
    final copy = Column(
        crossAxisAlignment:
            stack ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Text('Who worked together?',
              textAlign: stack ? TextAlign.center : TextAlign.start,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.45)),
          const SizedBox(height: 6),
          Text('Pick two people to see the films and shows they share.',
              textAlign: stack ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                  color: context.colors.light, height: 1.5, fontSize: 14)),
          const SizedBox(height: 11),
          Wrap(
              spacing: 7,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Choose people',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context.colors.primaryText)),
                Icon(Icons.arrow_forward_rounded,
                    size: 19, color: context.colors.primaryText),
              ]),
        ]);
    return Material(
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        color: Color.alphaBlend(FlixieColors.primary.withValues(alpha: .09),
            context.colors.surface),
        child: InkWell(
            onTap: onTap,
            child: Padding(
                padding: const EdgeInsets.all(17),
                child: stack
                    ? Column(children: [pip, const SizedBox(height: 10), copy])
                    : Row(children: [
                        Expanded(child: copy),
                        const SizedBox(width: 6),
                        pip
                      ]))));
  }
}
