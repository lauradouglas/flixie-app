import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'controllers/offline_library_controller.dart';
import 'offline_library_selection.dart';
import 'widgets/offline_library_cards.dart';
import 'widgets/offline_library_sheets.dart';

export 'widgets/offline_library_cards.dart' show OfflinePoster;

/// Only the current device copy is rendered; local browsing never sends writes.
class OfflineLibraryScreen extends StatefulWidget {
  const OfflineLibraryScreen({super.key});
  @override
  State<OfflineLibraryScreen> createState() => _OfflineLibraryScreenState();
}

class _OfflineLibraryScreenState extends State<OfflineLibraryScreen> {
  bool _diary = false;
  String _query = '';
  String? _genre;
  String? _viewer;
  int _searchRevision = 0;
  OfflineTitleFilter _filter = OfflineTitleFilter.all;
  OfflineTitleSort _sort = OfflineTitleSort.library;

  void _resetSearch() {
    _query = '';
    _searchRevision++;
  }

  Future<void> _clear(OfflineLibraryController controller) async {
    final owner = controller.snapshot;
    if (owner == null) return;
    final clear = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (sheet) => FlixiePromptSheetContent(
                title: const Text('Clear the saved copy?'),
                content: const Text(
                    'This removes the watchlist, diary and offline posters from this device. Your account stays unchanged. A new copy can be saved when you refresh or reopen Flixie.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(sheet),
                      child: const Text('Keep copy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(sheet, true),
                      child: const Text('Clear copy')),
                ]));
    final current = controller.snapshot;
    if (clear == true &&
        mounted &&
        current?.identity == owner.identity &&
        current?.scope == owner.scope &&
        current?.userId == owner.userId) {
      await controller.clear();
    }
  }

  void _copyDetails(OfflineLibraryController controller) =>
      showOfflineCopyDetails(context, controller,
          onClear: () => _clear(controller));

  Future<void> _chooseSort() async {
    final owner = context.read<OfflineLibraryController>().snapshot;
    final value = await showFlixiePromptSheet<OfflineTitleSort>(
        context: context,
        builder: (sheet) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Sort saved titles',
                      style: Theme.of(sheet).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  for (final option in OfflineTitleSort.values) ...[
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(_sortName(option)),
                        trailing:
                            _sort == option ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.pop(sheet, option)),
                    if (option != OfflineTitleSort.values.last)
                      const Divider(height: 1),
                  ],
                ]));
    if (!mounted || value == null) return;
    final current = context.read<OfflineLibraryController>().snapshot;
    if (current?.identity == owner?.identity &&
        current?.userId == owner?.userId &&
        current?.scope == owner?.scope) {
      setState(() => _sort = value);
    }
  }

  Future<void> _chooseGenre() async {
    final controller = context.read<OfflineLibraryController>();
    final owner = controller.snapshot;
    if (owner == null) return;
    final choice = await showFlixiePromptSheet<({String? genre})>(
        context: context,
        maxWidth: 680,
        maxHeightFraction: .8,
        builder: (sheet) => ListenableBuilder(
            listenable: controller,
            builder: (_, __) {
              final saved = controller.snapshot;
              if (saved == null ||
                  saved.identity != owner.identity ||
                  saved.userId != owner.userId ||
                  saved.scope != owner.scope) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (sheet.mounted &&
                      (ModalRoute.isCurrentOf(sheet) ?? false)) {
                    Navigator.of(sheet).pop();
                  }
                });
                return const SizedBox.shrink();
              }
              final genres = offlineGenres(saved);
              final options = <String?>[null, ...genres];
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('Filter by genre',
                              style: Theme.of(sheet).textTheme.titleLarge)),
                      IconButton(
                          tooltip: 'Close',
                          onPressed: () => Navigator.of(sheet).pop(),
                          icon: const Icon(Icons.close)),
                    ]),
                    if (genres.isEmpty)
                      Text(
                          'Genre details aren’t saved yet. Update your saved copy when connected.',
                          style: Theme.of(sheet).textTheme.bodyMedium)
                    else if (saved.titles.any((title) => title.genres.isEmpty))
                      Text(
                          'Titles without saved genres stay visible under All genres.',
                          style: Theme.of(sheet).textTheme.bodyMedium),
                    for (var i = 0; i < options.length; i++) ...[
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(options[i] ?? 'All genres'),
                          selected: _genre == options[i],
                          selectedColor: sheet.colors.primaryText,
                          trailing: _genre == options[i]
                              ? const Icon(Icons.check)
                              : null,
                          onTap: () =>
                              Navigator.of(sheet).pop((genre: options[i]))),
                      if (i < options.length - 1) const Divider(height: 1),
                    ],
                  ]);
            }));
    if (!mounted || choice == null) return;
    final current = controller.snapshot;
    if (current?.identity == owner.identity &&
        current?.userId == owner.userId &&
        current?.scope == owner.scope &&
        (choice.genre == null ||
            offlineGenres(current!).contains(choice.genre))) {
      setState(() => _genre = choice.genre);
    }
  }

  String _sortName(OfflineTitleSort value) => switch (value) {
        OfflineTitleSort.library => 'Library order',
        OfflineTitleSort.title => 'Title A–Z',
        OfflineTitleSort.year => 'Release year',
      };

  Widget _bounded(Widget child) => Center(
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SizedBox(width: double.infinity, child: child)));

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OfflineLibraryController>();
    final snapshot = controller.snapshot;
    if (_viewer != snapshot?.identity) {
      _viewer = snapshot?.identity;
      _resetSearch();
      _diary = false;
      _filter = OfflineTitleFilter.all;
      _genre = null;
      _sort = OfflineTitleSort.library;
    }
    final titles = snapshot == null
        ? null
        : selectOfflineTitles(snapshot,
            query: _query, genre: _genre, filter: _filter, sort: _sort);
    final allDiary =
        snapshot == null ? <MovieWatchEntry>[] : selectOfflineDiary(snapshot);
    final diary = snapshot == null
        ? <MovieWatchEntry>[]
        : selectOfflineDiary(snapshot, query: _query);
    final rewatches = offlineRewatchIds(allDiary);
    final rows = <Object>[];
    String? lastMonth;
    for (final entry in diary) {
      final date = offlineDiaryDay(entry);
      final month = date == null ? 'undated' : '${date.year}-${date.month}';
      if (lastMonth != month) {
        rows.add(date == null
            ? 'Date not recorded'
            : DateTime(date.year, date.month));
      }
      rows.add(entry);
      lastMonth = month;
    }
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(title: const FlixieWordmark(), actions: [
        IconButton(
            key: const ValueKey('offline-copy-details'),
            tooltip: 'Saved copy details',
            icon: const Icon(Icons.more_horiz),
            onPressed: () => _copyDetails(controller)),
      ]),
      body: SafeArea(
          child: CustomScrollView(
              key: const ValueKey('offline-library-scroll'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
            SliverToBoxAdapter(
                child: _bounded(Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Saved library',
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          TextButton(
                              onPressed: () => _copyDetails(controller),
                              style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  alignment: Alignment.centerLeft,
                                  foregroundColor: context.colors.light),
                              child: Row(children: [
                                const Icon(Icons.offline_pin_outlined,
                                    size: 16),
                                const SizedBox(width: 7),
                                Expanded(
                                    child: Text(
                                        controller.restoring
                                            ? 'Loading saved library…'
                                            : snapshot == null
                                                ? 'Available offline · No saved copy'
                                                : 'Available offline · Copy from ${offlineSavedDate(context, snapshot.savedAt)}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall)),
                                const Icon(Icons.info_outline, size: 16),
                              ])),
                          if (controller.restoring || controller.syncing) ...[
                            const LinearProgressIndicator(),
                            const SizedBox(height: 6),
                          ],
                          if (controller.syncing)
                            Text(
                                controller.providersTotal > 0
                                    ? 'Updating saved copy · ${controller.providersDone} of ${controller.providersTotal} provider details'
                                    : 'Updating saved copy…',
                                style: Theme.of(context).textTheme.bodySmall),
                          if (controller.notice != null)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(controller.notice!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium)),
                          if (snapshot != null) ...[
                            _tabs(context, snapshot.titles.length,
                                allDiary.length),
                            const SizedBox(height: 16),
                            TextField(
                                key: ValueKey(
                                    'offline-search-${snapshot.identity}-$_searchRevision'),
                                decoration: InputDecoration(
                                    hintText: _diary
                                        ? 'Search your film diary'
                                        : 'Search your watchlist',
                                    prefixIcon: const Icon(Icons.search),
                                    suffixIcon: _query.isEmpty
                                        ? null
                                        : IconButton(
                                            tooltip: 'Clear search',
                                            icon: const Icon(Icons.close),
                                            onPressed: () =>
                                                setState(_resetSearch))),
                                onChanged: (value) =>
                                    setState(() => _query = value)),
                            const SizedBox(height: 12),
                            if (!_diary)
                              Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    Wrap(spacing: 6, runSpacing: 6, children: [
                                      for (final filter
                                          in OfflineTitleFilter.values)
                                        FlixiePill.choice(
                                            label: Text(switch (filter) {
                                              OfflineTitleFilter.all => 'All',
                                              OfflineTitleFilter.films =>
                                                'Films',
                                              OfflineTitleFilter.shows =>
                                                'Shows',
                                            }),
                                            selected: filter == _filter,
                                            onSelected: (_) => setState(
                                                () => _filter = filter)),
                                    ]),
                                    Wrap(spacing: 6, runSpacing: 6, children: [
                                      TextButton.icon(
                                          key: const ValueKey(
                                              'offline-genre-filter'),
                                          onPressed: _chooseGenre,
                                          icon: const Icon(Icons.filter_list,
                                              size: 18),
                                          label: Text(_genre ?? 'Genre')),
                                      TextButton.icon(
                                          onPressed: _chooseSort,
                                          icon:
                                              const Icon(Icons.sort, size: 18),
                                          label: Text(
                                              _sort == OfflineTitleSort.title
                                                  ? 'A–Z'
                                                  : 'Sort')),
                                    ]),
                                  ]),
                            const SizedBox(height: 12),
                          ],
                        ])))),
            if (!controller.restoring &&
                (snapshot == null ||
                    (_diary ? diary.isEmpty : titles!.isEmpty)))
              SliverToBoxAdapter(
                  child: _bounded(_empty(
                      context,
                      controller,
                      snapshot == null
                          ? 'Your library, ready to go'
                          : _query.isNotEmpty
                              ? 'No saved titles found'
                              : _diary && snapshot.diarySavedAt == null
                                  ? 'Your diary isn’t saved yet'
                                  : _diary
                                      ? 'Your film diary is empty'
                                      : 'No saved titles here',
                      snapshot == null
                          ? 'Open Flixie while connected to save a copy of your watchlist and film diary here.'
                          : _query.isNotEmpty
                              ? 'Try another title or browse all your saved titles.'
                              : _diary && snapshot.diarySavedAt == null
                                  ? 'Your watchlist is here. Connect to save your film diary too.'
                                  : _diary
                                      ? 'Your next logged film can become your first diary entry.'
                                      : _filter == OfflineTitleFilter.all &&
                                              _genre == null
                                          ? 'Your saved watchlist is empty.'
                                          : 'Try another filter to browse your saved watchlist.'))),
            if (snapshot != null && !_diary && titles!.isNotEmpty)
              SliverLayoutBuilder(builder: (context, constraints) {
                final inset = math.max(
                    16.0, (constraints.crossAxisExtent - 680) / 2 + 16);
                final width = constraints.crossAxisExtent - inset * 2;
                final height = offlineWatchlistCardHeight(
                    context, width, titles, snapshot);
                return SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    sliver: SliverFixedExtentList(
                        itemExtent: height + 10,
                        delegate: SliverChildBuilderDelegate(
                            (_, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: OfflineWatchlistCard(
                                    title: titles[i],
                                    snapshot: snapshot,
                                    posters: controller.posters,
                                    onOpen: () => showOfflineTitleDetails(
                                        context, controller, titles[i].key))),
                            childCount: titles.length)));
              }),
            if (snapshot != null && _diary && rows.isNotEmpty)
              SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final row = rows[i];
                    return _bounded(Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: row is MovieWatchEntry
                            ? OfflineDiaryCard(
                                entry: row,
                                posters: controller.posters,
                                guestName: snapshot.guestNames[row.id],
                                rewatch: rewatches.contains(row.id),
                                onOpen: () => showOfflineDiaryDetails(
                                    context, controller, row.id))
                            : Padding(
                                padding: EdgeInsets.only(
                                    top: i == 0 ? 0 : 8, bottom: 12),
                                child: Text(
                                    row is DateTime
                                        ? MaterialLocalizations.of(context)
                                            .formatMonthYear(row)
                                        : row as String,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium))));
                  }),
            if (snapshot != null &&
                (_diary ? diary.isNotEmpty : titles!.isNotEmpty))
              SliverToBoxAdapter(
                  child: _bounded(Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.offline_pin_outlined,
                                size: 15, color: context.colors.light),
                            const SizedBox(width: 7),
                            Expanded(
                                child: Text(
                                    _diary
                                        ? 'Your saved watches, ratings and private notes.'
                                        : 'Saved details only. Availability may have changed.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall)),
                          ])))),
          ])),
    );
  }

  Widget _tab(BuildContext context, String label, bool diary) {
    final selected = diary == _diary;
    return Semantics(
        selected: selected,
        child: DecoratedBox(
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: selected
                            ? context.colors.primaryText
                            : context.colors.tabBarBorder,
                        width: selected ? 3 : 1))),
            child: TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    shape: const RoundedRectangleBorder(),
                    foregroundColor: selected
                        ? context.colors.primaryText
                        : context.colors.light),
                onPressed: () => setState(() {
                      _diary = diary;
                      _resetSearch();
                    }),
                child: Text(label, textAlign: TextAlign.center))));
  }

  Widget _tabs(BuildContext context, int titles, int entries) =>
      LayoutBuilder(builder: (context, constraints) {
        final choices = [
          _tab(context, 'Watchlist ($titles)', false),
          _tab(context, 'Film diary ($entries)', true),
        ];
        if (constraints.maxWidth < 440 &&
            MediaQuery.textScalerOf(context).scale(14) > 21) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: choices);
        }
        return IntrinsicHeight(
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              for (final choice in choices) Expanded(child: choice)
            ]));
      });

  Widget _empty(BuildContext context, OfflineLibraryController controller,
          String title, String message) =>
      Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
          child: Column(children: [
            Icon(_diary ? Icons.menu_book_outlined : Icons.bookmarks_outlined,
                color: context.colors.primaryText, size: 32),
            const SizedBox(height: 14),
            Text(title,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center),
            if (_query.isNotEmpty ||
                _filter != OfflineTitleFilter.all ||
                _genre != null)
              TextButton(
                  onPressed: () => setState(() {
                        _resetSearch();
                        _filter = OfflineTitleFilter.all;
                        _genre = null;
                      }),
                  child: const Text('Show all saved titles')),
            if (controller.snapshot == null && controller.canRefresh)
              TextButton.icon(
                  onPressed: controller.syncing ? null : controller.refresh,
                  icon: const Icon(Icons.sync),
                  label: const Text('Update saved copy')),
          ]));
}

class OfflineLibraryButton extends StatelessWidget {
  const OfflineLibraryButton({super.key, this.requireSavedCopy = true});
  final bool requireSavedCopy;
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OfflineLibraryController?>();
    if (controller == null ||
        (requireSavedCopy && controller.snapshot == null)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
        onPressed: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
                builder: (_) => const OfflineLibraryScreen())),
        icon: const Icon(Icons.offline_pin_outlined),
        label: const Text('Browse saved library'));
  }
}
