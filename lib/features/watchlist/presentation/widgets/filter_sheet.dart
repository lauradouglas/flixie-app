import 'dart:async';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import '../../domain/release_status.dart';
import '../controllers/watchlist_controller.dart';
import '../controllers/watchlist_opportunity_controller.dart';
import 'watchlist_opportunity_shortcuts.dart';
import 'recommendation_filter_button.dart';
import 'watchlist_services_sheet.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/genre_catalogue.dart';
import 'package:flixie_app/core/widgets/flixie_sheet_layout.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import '../../models/watchlist_filters.dart';

class WatchlistFilterSheet extends StatefulWidget {
  const WatchlistFilterSheet({
    super.key,
    required this.genres,
    required this.years,
    required this.initial,
    required this.countMatches,
    this.library,
    this.opportunities,
    this.onSetup,
  });

  final WatchlistController? library;
  final WatchlistOpportunityController? opportunities;
  final VoidCallback? onSetup;
  final List<String> genres;
  final List<int> years;
  final WatchlistFilters initial;
  final int Function(WatchlistFilters draft) countMatches;

  @override
  State<WatchlistFilterSheet> createState() => _WatchlistFilterSheetState();
}

enum _Field {
  sort('Sort by'),
  time('How much time?'),
  genre('Choose a genre'),
  rating('Minimum rating'),
  year('Release year');

  const _Field(this.title);
  final String title;
}

class _WatchlistFilterSheetState extends State<WatchlistFilterSheet> {
  late var _draft = WatchlistFilters.copy(widget.initial);
  _Field? _field;
  var _query = '';
  double? _edgeSwipeDistance;

  static const _sorts = {
    'recent': 'Recently added',
    'runtimeAsc': 'Shortest first',
    'titleAsc': 'Title A–Z',
    'titleDesc': 'Title Z–A',
    'ratingDesc': 'Highest rated',
    'yearDesc': 'Newest first',
    'yearAsc': 'Oldest first',
  };
  static const _times = <int?, String>{
    null: 'Any',
    30: 'Up to 30 min',
    45: 'Up to 45 min',
    60: 'Up to 1 hour',
    90: 'Up to 90 min',
    120: 'Up to 2 hours',
    150: 'Up to 2h 30m',
  };

  void _open(_Field? field) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _field = field;
      _query = '';
    });
  }

  String _genreLabel(String genre) =>
      genre.toLowerCase() == 'science fiction' ? 'Sci-fi' : genre;

  Widget _chip(String label, bool selected, VoidCallback choose) =>
      FlixiePill.choice(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(choose),
      );

  Widget _sectionTitle(String label) => Text(label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800, color: context.colors.textPrimary));

  Widget _line(String title, Widget control) => SizedBox(
      width: double.infinity,
      child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [_sectionTitle(title), control]));

  Widget _picker(_Field field, String label, {bool wide = false}) => TextButton(
        onPressed: () => _open(field),
        style: TextButton.styleFrom(
            foregroundColor: context.colors.textPrimary,
            backgroundColor: context.colors.surfaceElevated,
            minimumSize: const Size(48, 46),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10))),
        child: Row(
            mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (wide) ...[
                const Icon(Icons.swap_vert_rounded, size: 18),
                const SizedBox(width: 8)
              ],
              if (wide)
                Expanded(child: Text(label))
              else
                Flexible(child: Text(label)),
              const SizedBox(width: 6),
              const Icon(Icons.expand_more, size: 18),
            ]),
      );

  void _services(WatchlistController library) {
    final owner = library.user?.id;
    if (owner == null) return;
    showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
            maxWidth: 560, maxHeight: MediaQuery.sizeOf(context).height * .9),
        builder: (_) => AccountPromptGuard(
            owner: owner,
            child: WatchlistServicesSheet(
              providers: {
                for (final p in [
                  ...library.savedProviders,
                  ...library.searchProviders,
                  ..._draft.serviceCatalog
                ])
                  p.id: p
              }.values.toList(),
              selected: _draft.providerIds ?? library.userWatchProviderIds,
              saved: library.userWatchProviderIds,
              rentals: _draft.includeRentals,
              region: library.user?.watchProviderRegion ?? 'GB',
              onApply: (catalog, ids, enabled, rentals) {
                if (!mounted || library.user?.id != owner) return;
                setState(() {
                  _draft
                    ..serviceCatalog = List.unmodifiable(catalog)
                    ..providerIds = ids.toSet()
                    ..servicesOnly = enabled
                    ..includeRentals = rentals
                    ..opportunity = null
                    ..opportunityMovieIds = null;
                });
              },
            )));
  }

  Widget _availability(WatchlistController library) {
    final mine = library.userWatchProviderIds;
    final custom = _draft.servicesOnly && _draft.providerIds != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle('Availability'),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 4, children: [
        _chip('Anywhere', !_draft.servicesOnly && _draft.opportunity == null,
            () {
          _draft
            ..servicesOnly = false
            ..includeRentals = false
            ..providerIds = null
            ..opportunity = null
            ..opportunityMovieIds = null;
        }),
        FlixiePill.choice(
            label: const Text('On my services'),
            selected: _draft.servicesOnly && !custom,
            onSelected: (selected) {
              if (mine.isEmpty) {
                _services(library);
                return;
              }
              setState(() {
                _draft
                  ..servicesOnly = selected
                  ..providerIds = null
                  ..includeRentals = false
                  ..opportunity = null
                  ..opportunityMovieIds = null;
              });
            }),
        FlixiePill.action(
            label: Text(custom
                ? 'Services · ${_draft.providerIds!.length}'
                : 'Services'),
            selected: custom,
            onPressed: () => _services(library)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 4, children: [
        for (final (value, label) in [
          (null, 'All releases'),
          (ReleaseStatus.outNow, 'Out now'),
          (ReleaseStatus.comingSoon, 'Coming soon')
        ])
          _chip(label, _draft.release == value, () {
            _draft.release = value;
            if (_draft.tab == 2) _draft.tab = 0;
          }),
      ]),
    ]);
  }

  Widget _controls() {
    final genres = widget.genres.where(isVisibleGenre).toList();
    final commonGenres = {
      ...genres.where(
          (g) => ['Drama', 'Sci-fi', 'Thriller'].contains(_genreLabel(g))),
      ...genres,
    }.take(3);
    final time = _draft.maxRuntime;
    final genre = _draft.genre;
    final sections = <Widget>[
      if (widget.library case final library?) _availability(library),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _sectionTitle('Sort by'),
        const SizedBox(height: 6),
        _picker(_Field.sort, _sorts[_draft.sort] ?? 'Recently added',
            wide: true),
      ]),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _line(
            'How much time?',
            TextButton(
                onPressed: () => _open(_Field.time),
                child: const Text('More times'))),
        Wrap(spacing: 6, children: [
          for (final t in <int?>{null, 45, 90, 120, if (time != null) time})
            _chip(_times[t] ?? 'Up to $t min', t == time,
                () => _draft.maxRuntime = t),
        ]),
      ]),
      if (widget.library case final library?) ...[
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _sectionTitle('Friends and activity'),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [
            _chip('Friends watched', _draft.friendsOnly,
                () => _draft.friendsOnly = !_draft.friendsOnly),
            if (context.read<CloseFriendsController?>() != null)
              RecommendationFilterButton(
                  watchlist: library,
                  draft: _draft,
                  onChanged: (value) {
                    if (mounted) setState(() => _draft.recommendations = value);
                  }),
            _chip('Watched', _draft.tab == 3,
                () => _draft.tab = _draft.tab == 3 ? 0 : 3),
          ])
        ]),
        if (widget.opportunities != null &&
            library.movieIds.isNotEmpty &&
            !library.newlyAvailableOnly)
          WatchlistOpportunityShortcuts(
              controller: widget.opportunities!,
              active: _draft.opportunity,
              onSetup: () {
                Navigator.pop(context);
                widget.onSetup?.call();
              },
              onSelected: (kind) {
                setState(() {
                  _draft
                    ..opportunity = kind
                    ..servicesOnly = false
                    ..includeRentals = false
                    ..providerIds = null;
                });
                if (kind != null) {
                  unawaited(widget.opportunities!.ensureLoaded());
                }
              }),
      ],
      if (genres.isNotEmpty || genre != null)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _line(
              'Genre',
              TextButton(
                  onPressed: () => _open(_Field.genre),
                  child: const Text('All genres'))),
          Wrap(spacing: 6, children: [
            _chip('All', genre == null, () => _draft.genre = null),
            for (final g in {...commonGenres, if (genre != null) genre})
              _chip(_genreLabel(g), genre == g, () => _draft.genre = g),
          ]),
        ]),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _line(
            'Minimum rating',
            _picker(
                _Field.rating,
                _draft.minRating == null
                    ? 'Any'
                    : '${_draft.minRating!.round()}+')),
        Text('TMDB average · out of 10',
            style: Theme.of(context).textTheme.bodyMedium),
      ]),
      if (widget.years.isNotEmpty || _draft.year != null)
        _line('Release year',
            _picker(_Field.year, _draft.year?.toString() ?? 'Any year')),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < sections.length; i++) ...[
        if (i > 0) const Divider(height: 28),
        sections[i],
      ]
    ]);
  }

  Widget _options<T>(
          Map<T, String> options, T current, ValueChanged<T> choose) =>
      Column(children: [
        for (final entry in options.entries)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            selected: entry.key == current,
            title: Text(entry.value),
            trailing:
                entry.key == current ? const Icon(Icons.check_rounded) : null,
            onTap: () {
              choose(entry.key);
              _open(null);
            },
          ),
      ]);

  Widget _choices(_Field field) {
    switch (field) {
      case _Field.sort:
        return _options(_sorts, _draft.sort, (v) => _draft.sort = v);
      case _Field.time:
        return _options(
            _times, _draft.maxRuntime, (v) => _draft.maxRuntime = v);
      case _Field.rating:
        return _options(<double?, String>{
          null: 'Any rating',
          for (final r in [5, 6, 7, 8]) r.toDouble(): '$r or higher'
        }, _draft.minRating, (v) => _draft.minRating = v);
      case _Field.year:
        return _options(<int?, String>{
          null: 'Any year',
          for (final y in widget.years) y: '$y'
        }, _draft.year, (v) => _draft.year = v);
      case _Field.genre:
        final options = <String?, String>{
          if (_query.isEmpty) null: 'All genres',
          for (final g in widget.genres.where(isVisibleGenre))
            if ('$g ${_genreLabel(g)}'
                .toLowerCase()
                .contains(_query.trim().toLowerCase()))
              g: g,
        };
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                  decoration: const InputDecoration(
                      labelText: 'Search genres',
                      prefixIcon: Icon(Icons.search)),
                  onChanged: (v) => setState(() => _query = v)),
              if (options.isEmpty)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text('No matching genres.')),
              _options(options, _draft.genre, (v) => _draft.genre = v),
            ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = _field;
    final kind = _draft.opportunity;
    _draft.opportunityMovieIds =
        kind == null ? null : widget.opportunities?.matching(kind);
    final count = field == null ? widget.countMatches(_draft) : 0;
    final checking = kind != null && widget.opportunities?.loading == true ||
        (_draft.friendsOnly || _draft.servicesOnly) &&
            widget.library?.hasPendingEnrichment == true;
    final scrollTitle = MediaQuery.sizeOf(context).width < 400 &&
        MediaQuery.textScalerOf(context).scale(14) > 21;
    final title = Semantics(
        header: true,
        child: Text(field?.title ?? 'Sort & filter',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800)));
    final content = field == null ? _controls() : _choices(field);
    final sheet = FlixieSheetLayout(
      bodyKey: ValueKey(field),
      header: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
          child: Row(children: [
            if (field != null)
              IconButton(
                  tooltip: 'Back to filters',
                  onPressed: () => _open(null),
                  icon: const Icon(Icons.arrow_back)),
            if (scrollTitle) const Spacer() else Expanded(child: title),
            if (field == null)
              TextButton(
                  onPressed: () => setState(() => _draft = WatchlistFilters()),
                  child: const Text('Reset')),
            IconButton(
                tooltip: 'Cancel filters',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close)),
          ])),
      body: scrollTitle
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [title, const SizedBox(height: 12), content])
          : content,
      footer: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('watchlist-apply-filters'),
            iconAlignment: IconAlignment.end,
            icon: field == null
                ? const Icon(Icons.arrow_forward_rounded, size: 17)
                : null,
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () =>
                field == null ? Navigator.pop(context, _draft) : _open(null),
            label: Text(
                field == null
                    ? checking
                        ? 'Check matches'
                        : 'Show $count ${count == 1 ? 'title' : 'titles'}'
                    : 'Done',
                textAlign: TextAlign.center),
          )),
    );
    return GestureDetector(
      onHorizontalDragStart: (d) =>
          _edgeSwipeDistance = d.globalPosition.dx <= 32 ? 0 : null,
      onHorizontalDragUpdate: (d) {
        if (_edgeSwipeDistance != null) {
          setState(() => _edgeSwipeDistance =
              (_edgeSwipeDistance! + d.delta.dx).clamp(0, 120));
        }
      },
      onHorizontalDragEnd: (d) {
        final distance = _edgeSwipeDistance;
        setState(() => _edgeSwipeDistance = null);
        if (distance != null &&
            (distance >= 72 || (d.primaryVelocity ?? 0) > 500)) {
          Navigator.pop(context);
        }
      },
      onHorizontalDragCancel: () => setState(() => _edgeSwipeDistance = null),
      child: Transform.translate(
          offset: Offset(_edgeSwipeDistance ?? 0, 0), child: sheet),
    );
  }
}
