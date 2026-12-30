import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/analytics/detail_source.dart';
import '../../models/shared_title.dart';
import '../controllers/advanced_search_controller.dart';
import '../widgets/search/advanced_search_widgets.dart';
import '../widgets/search/search_save_button.dart';
import '../widgets/search/search_person_picker_sheet.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final _search = AdvancedSearchController();
  final _scroll = ScrollController();
  bool _picking = false;

  Future<void> _findTitles() async {
    final pending = _search.search();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await pending;
  }

  Future<void> _pick(bool first) async {
    if (_picking) return;
    _picking = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final person = await showSearchPersonPicker(context,
          first: first,
          excludedId: (first ? _search.second : _search.first)?.id);
      if (mounted && person != null) _search.selectPerson(person, first: first);
    } finally {
      _picking = false;
    }
  }

  void _openTitle(SharedTitle title) {
    context.push(
      title.isShow
          ? showDetailPath(title.id, source: DetailSource.search)
          : movieDetailPath(title.id, source: DetailSource.search),
      extra: {'title': title.title, 'poster': title.posterPath},
    );
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SearchWatchlistScope(
          child: Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
          title: const Text('Advanced search'),
          leading: BackButton(onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/search');
            }
          }),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListenableBuilder(
                listenable: _search,
                builder: (_, __) {
                  final titles = _search.visibleTitles;
                  return CustomScrollView(
                    controller: _scroll,
                    key: const ValueKey('advanced-search-scroll'),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverToBoxAdapter(child: _controls(context)),
                      ),
                      if (_search.hasSearched) ...[
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Titles in common',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                            fontWeight: FontWeight.w800)),
                                if (!_search.isLoading && !_search.failed) ...[
                                  const SizedBox(height: 5),
                                  Text(_countLabel(titles),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                              color: context.colors.medium)),
                                ],
                                const SizedBox(height: 14),
                                Wrap(spacing: 16, children: [
                                  for (final filter in SharedTitleFilter.values)
                                    Semantics(
                                        selected: _search.filter == filter,
                                        button: true,
                                        child: InkWell(
                                            onTap: () =>
                                                _search.setFilter(filter),
                                            child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 12),
                                                decoration: BoxDecoration(
                                                    border: Border(
                                                        bottom: BorderSide(
                                                            width: 3,
                                                            color: _search.filter ==
                                                                    filter
                                                                ? context.colors
                                                                    .primaryText
                                                                : Colors
                                                                    .transparent))),
                                                child: Text(filter.label,
                                                    style: TextStyle(
                                                        fontWeight: FontWeight.w800,
                                                        fontSize: 15,
                                                        color: _search.filter == filter ? context.colors.white : context.colors.medium))))),
                                ]),
                              ],
                            ),
                          ),
                        ),
                        if (_search.isLoading)
                          const SliverToBoxAdapter(
                              child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: LinearProgressIndicator(
                                      semanticsLabel: 'Finding shared titles')))
                        else if (_search.failed)
                          SliverToBoxAdapter(
                              child: _message(
                                  context,
                                  'Couldn’t load shared titles.',
                                  'Check your connection and try again.',
                                  'Try again',
                                  _findTitles))
                        else if (titles.isEmpty)
                          SliverToBoxAdapter(child: _empty(context))
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList.separated(
                              itemCount: titles.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) => SharedTitleTile(
                                title: titles[i],
                                first: _search.first!,
                                second: _search.second!,
                                onTap: () => _openTitle(titles[i]),
                              ),
                            ),
                          ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ));

  Widget _controls(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!_search.hasSearched ||
              (MediaQuery.textScalerOf(context).scale(14) < 19 &&
                  MediaQuery.sizeOf(context).height >= 600)) ...[
            Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Who worked together?',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 25, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text(
                        'Choose two people to find films and shows they share. Cast and crew both count.'),
                  ])),
              if (MediaQuery.textScalerOf(context).scale(14) < 19)
                Image.asset('assets/icon/community_pips/pip-director.png',
                    width: 74, excludeFromSemantics: true),
            ]),
            const SizedBox(height: 20),
          ],
          AdvancedSearchPersonField(
              key: const ValueKey('advanced-first-person'),
              person: _search.first,
              first: true,
              compact: _search.hasSearched,
              onTap: () => _pick(true)),
          const SizedBox(height: 10),
          AdvancedSearchPersonField(
              key: const ValueKey('advanced-second-person'),
              person: _search.second,
              first: false,
              compact: _search.hasSearched,
              onTap: () => _pick(false)),
          if (!_search.hasSearched) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const ValueKey('advanced-find-titles'),
              onPressed: _search.canSearch && !_search.exampleLoading
                  ? _findTitles
                  : null,
              icon: const Icon(Icons.search),
              label: const Text('Find shared titles'),
            ),
            const SizedBox(height: 28),
            Text('Try a pair',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800)),
            TextButton(
              onPressed: _search.exampleLoading ? null : _search.useExample,
              style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(vertical: 12)),
              child: Row(children: [
                Expanded(
                    child: Text(_search.exampleLoading
                        ? 'Finding people…'
                        : 'Robert Pattinson\n+ Christopher Nolan')),
                const Icon(Icons.chevron_right),
              ]),
            ),
            if (_search.exampleFailed)
              const Text(
                  'Couldn’t find this pair. Try again or choose people above.'),
          ],
        ],
      );

  String _countLabel(List<SharedTitle> titles) {
    final noun = switch (_search.filter) {
      SharedTitleFilter.all => 'title',
      SharedTitleFilter.films => 'film',
      SharedTitleFilter.shows => 'show',
    };
    return '${titles.length} shared $noun${titles.length == 1 ? '' : 's'}';
  }

  Widget _empty(BuildContext context) {
    final hasOther = _search.titles.isNotEmpty;
    final heading = switch (_search.filter) {
      SharedTitleFilter.all => 'No shared titles found',
      SharedTitleFilter.films => 'No shared films found',
      SharedTitleFilter.shows => 'No shared TV shows found',
    };
    return _message(
        context,
        heading,
        hasOther
            ? 'This pair has other titles in common.'
            : 'Try changing one person to explore another collaboration.',
        hasOther ? 'Show all shared titles' : 'Change people',
        hasOther
            ? () => _search.setFilter(SharedTitleFilter.all)
            : () => _pick(false));
  }

  Widget _message(BuildContext context, String title, String body,
          String action, VoidCallback onTap) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(body),
          const SizedBox(height: 8),
          TextButton(onPressed: onTap, child: Text(action)),
        ]),
      );
}
