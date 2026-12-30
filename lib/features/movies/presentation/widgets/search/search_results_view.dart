import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/models/search_result.dart';
import '../../controllers/search_controller.dart';
import 'search_entity_tile.dart';
import 'search_mode.dart';
import 'search_media_tile.dart';
import 'search_person_tile.dart';
import 'search_content.dart';

class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    super.key,
    required this.state,
    required this.onResult,
    this.onEntity,
    required this.onClear,
  });
  final VoidCallback onClear;
  final SearchScreenController state;
  final ValueChanged<SearchResultItem> onResult;
  final ValueChanged<SearchEntityResult>? onEntity;
  @override
  Widget build(BuildContext context) =>
      FlixieRefresh(onRefresh: state.refresh, child: _content(context));

  Widget _content(BuildContext context) {
    if (state.isSearching) {
      return const ContentListSkeleton(label: 'Loading search results');
    }

    if (state.searchFailed &&
        state.results == null &&
        state.entityResults == null) {
      return searchRetryMessage('Couldn’t load search results.', state.retry);
    }
    final results = state.results?.results ?? [];
    final entityResults = state.entityResults?.results ?? [];
    final hasSearchResponse =
        state.results != null || state.entityResults != null;

    if (hasSearchResponse && results.isEmpty && entityResults.isEmpty) {
      if (onEntity == null) {
        return ListView(children: [
          const SizedBox(height: 32),
          const Text('No films found for this studio.',
              textAlign: TextAlign.center),
          TextButton(onPressed: onClear, child: const Text('Back to studios')),
        ]);
      }
      return CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/icon/community_pips/pip-detective.png',
                    height: 100, excludeFromSemantics: true),
                const SizedBox(height: 16),
                Text('No results for "${state.query}"',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('Check the spelling or try a shorter name.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.colors.light)),
                const SizedBox(height: 16),
                TextButton.icon(
                    onPressed: state.mode == SearchMode.all
                        ? onClear
                        : () => state.setMode(SearchMode.all),
                    icon: const Icon(Icons.search),
                    label: Text(state.mode == SearchMode.all
                        ? 'Try another search'
                        : 'Search all')),
              ],
            ),
          ),
        ),
      ]);
    }

    if (results.isEmpty && entityResults.isEmpty) {
      return const SizedBox.shrink();
    }

    if (entityResults.isNotEmpty) {
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(
            0, 8, 0, 8 + MediaQuery.paddingOf(context).bottom),
        itemCount: entityResults.length +
            (state.searchFailed || state.hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (index == entityResults.length) {
            return _footer();
          }
          final item = entityResults[index];
          return SearchEntityTile(result: item, onTap: () => onEntity!(item));
        },
      );
    }

    final person = state.featured;
    final credits = state.credits;
    final other = person == null
        ? results
        : results.where((item) => item != person).toList(growable: false);
    final wide = MediaQuery.sizeOf(context).width >= 810 &&
        MediaQuery.textScalerOf(context).scale(14) < 18;
    final columns = wide ? 2 : 1;
    final count = (other.length / columns).ceil();
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
          top: 10, bottom: 28 + MediaQuery.paddingOf(context).bottom),
      itemCount: count + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          if (person == null) return const SizedBox.shrink();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SearchPersonTile(
                    person: person.person!,
                    query: state.query,
                    featured: true,
                    onTap: () => onResult(person)),
                if (credits != null) ...[
                  _heading(credits.heading),
                  for (int i = 0; i < credits.titles.length; i += columns)
                    _row(credits.titles, i, columns, ''),
                ],
                if (other.isNotEmpty) _heading('More results'),
              ]);
        }
        if (index == count + 1) return _footer();
        return _row(other, (index - 1) * columns, columns, state.query.trim());
      },
    );
  }

  Widget _row(
      List<SearchResultItem> items, int index, int columns, String query) {
    final first = _item(items[index], query);
    return Column(children: [
      if (index > 0) const Divider(height: 1),
      if (columns == 1)
        first
      else
        Row(children: [
          Expanded(child: first),
          const SizedBox(width: 26),
          Expanded(
              child: index + 1 < items.length
                  ? _item(items[index + 1], query)
                  : const SizedBox.shrink()),
        ]),
    ]);
  }

  Widget _footer() {
    if (state.searchFailed) {
      return searchRetryMessage(
          state.failedRefresh
              ? 'Couldn’t refresh results.'
              : 'Couldn’t load more results.',
          state.retry);
    }
    if (!state.hasMore) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: state.loadingMore
            ? const Center(child: CircularProgressIndicator())
            : TextButton(
                onPressed: state.loadMore, child: const Text('Load more')));
  }

  Widget _heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 4),
      child: Text(text,
          style: const TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.45)));

  Widget _item(SearchResultItem item, String query) {
    void open() => onResult(item);
    if (item.person case final person?) {
      return SearchPersonTile(person: person, query: query, onTap: open);
    }
    if (item.show case final show?) {
      return SearchMediaTile.show(show: show, query: query, onTap: open);
    }
    return SearchMediaTile.movie(movie: item.movie!, query: query, onTap: open);
  }
}
