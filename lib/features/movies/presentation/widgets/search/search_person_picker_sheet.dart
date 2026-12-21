import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/person.dart';
import '../../controllers/search_controller.dart';
import 'advanced_search_widgets.dart';
import 'search_mode.dart';

Future<Person?> showSearchPersonPicker(BuildContext context,
        {required bool first, int? excludedId}) =>
    showModalBottomSheet<Person>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      constraints: const BoxConstraints(maxWidth: 640),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) =>
          SearchPersonPickerSheet(first: first, excludedId: excludedId),
    );

class SearchPersonPickerSheet extends StatefulWidget {
  const SearchPersonPickerSheet(
      {super.key, required this.first, this.excludedId});
  final bool first;
  final int? excludedId;

  @override
  State<SearchPersonPickerSheet> createState() =>
      _SearchPersonPickerSheetState();
}

class _SearchPersonPickerSheetState extends State<SearchPersonPickerSheet> {
  late final _search = SearchScreenController()..setMode(SearchMode.people);
  final _text = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .78,
          child: SafeArea(
            top: false,
            child: ListenableBuilder(
              listenable: _search,
              builder: (_, __) {
                final people = _search.results?.results
                        .map((item) => item.person)
                        .whereType<Person>()
                        .where((p) => p.id > 0 && p.id != widget.excludedId)
                        .toList(growable: false) ??
                    const <Person>[];
                return CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                      sliver: SliverToBoxAdapter(
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  'Choose ${widget.first ? 'first' : 'second'} person',
                                  style:
                                      Theme.of(context).textTheme.titleLarge)),
                          IconButton(
                              tooltip: 'Close person picker',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close)),
                        ]),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      sliver: SliverToBoxAdapter(
                        child: TextField(
                          key: const ValueKey('advanced-person-query'),
                          controller: _text,
                          autofocus: true,
                          onChanged: _search.changeQuery,
                          onSubmitted: (_) => _search.refresh(),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: 'Search people',
                            hintText: 'Actor, director or crew member',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _search.query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear people search',
                                    onPressed: () {
                                      _text.clear();
                                      _search.changeQuery('');
                                    },
                                    icon: const Icon(Icons.close)),
                          ),
                        ),
                      ),
                    ),
                    if (_search.isSearching)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: LinearProgressIndicator(
                              semanticsLabel: 'Searching people'),
                        ),
                      )
                    else ...[
                      if (_search.query.trim().isEmpty ||
                          (people.isEmpty && !_search.searchFailed))
                        SliverToBoxAdapter(
                            child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(_search.query.trim().isEmpty
                              ? 'Search for an actor, director or crew member.'
                              : 'No other people found. Try another name.'),
                        )),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverList.separated(
                          itemCount: people.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, index) {
                            final person = people[index];
                            return ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 8),
                              leading: SearchPersonPortrait(
                                  person: person, compact: true),
                              title: Text(person.name),
                              subtitle: person.department == null
                                  ? null
                                  : Text(person.department!),
                              trailing: Icon(Icons.add,
                                  color: context.colors.primaryText),
                              onTap: () => Navigator.pop(context, person),
                            );
                          },
                        ),
                      ),
                    ],
                    if (_search.searchFailed)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(children: [
                            Text(people.isEmpty
                                ? 'Couldn’t search people.'
                                : 'Couldn’t load more people.'),
                            TextButton(
                                onPressed: _search.retry,
                                child: const Text('Try again')),
                          ]),
                        ),
                      )
                    else if (_search.hasMore && !_search.isSearching)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: TextButton(
                            onPressed:
                                _search.loadingMore ? null : _search.loadMore,
                            child: Text(_search.loadingMore
                                ? 'Loading…'
                                : 'Load more people'),
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                );
              },
            ),
          ),
        ),
      );
}
