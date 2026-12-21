import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_refresh.dart';
import '../../controllers/search_controller.dart';
import 'search_mode.dart';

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

  @override
  Widget build(BuildContext context) => FlixieRefresh(
        onRefresh: state.refresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            if (state.recentSearches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                    switch (state.mode) {
                      SearchMode.all => 'Search films, shows and people',
                      SearchMode.movies => 'Search for a film',
                      SearchMode.shows => 'Search for a show',
                      SearchMode.people => 'Search for an actor or director',
                      SearchMode.collections => 'Search for a collection',
                      SearchMode.companies => 'Search for a production company',
                    },
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.colors.light)),
              )
            else ...[
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.start,
                children: [
                  const Text('Recent searches',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  TextButton(
                      onPressed: () => state.removeHistory(),
                      child: const Text('Clear all')),
                ],
              ),
              for (final query in state.recentSearches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded, size: 20),
                  title: Text(query),
                  trailing: IconButton(
                    tooltip: 'Remove $query from recent searches',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => state.removeHistory(query),
                  ),
                  onTap: () => onHistory(query),
                ),
            ],
            if (onAdvanced != null) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.people_outline, color: context.colors.primaryText),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Who worked together?',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text(
                        'Find films and shows two people have in common.'),
                    TextButton.icon(
                      onPressed: onAdvanced,
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      label: const Text('Try advanced search'),
                      icon: const Icon(Icons.chevron_right),
                      iconAlignment: IconAlignment.end,
                    ),
                  ],
                )),
              ]),
            ],
          ],
        ),
      );
}
