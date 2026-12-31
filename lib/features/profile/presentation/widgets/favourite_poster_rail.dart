import 'package:flixie_app/l10n/localization.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/core/utils/favourite_limits.dart';

List<FavouriteDisplayItem> favouriteMovieItems(List<FavoriteMovie> movies) {
  final ranked = movies.where((e) => e.removed != true).toList()
    ..sort((a, b) {
      final order = (a.rank ?? 999).compareTo(b.rank ?? 999);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
  return ranked.map((favorite) {
    final movie = favorite.movie ?? const <String, dynamic>{};
    return FavouriteDisplayItem(
      title: movie['title']?.toString() ?? 'Film',
      imagePath: movie['posterPath']?.toString(),
      route: '/movies/${favorite.movieId}',
    );
  }).toList(growable: false);
}

void showFavouriteMoviesSheet(
    BuildContext context, List<FavoriteMovie> movies) {
  FavouritePosterRail(
    title: context.l10n.favouriteMovies,
    items: favouriteMovieItems(movies),
    limit: maxFavouriteMovies,
  ).showAll(context);
}

List<FavouriteDisplayItem> favouriteShowItems(List<dynamic> shows) {
  final ranked = shows
      .whereType<Map>()
      .where((e) => e['removed'] != true)
      .toList()
    ..sort((a, b) => ((a['rank'] as num?)?.toInt() ?? 999)
        .compareTo((b['rank'] as num?)?.toInt() ?? 999));
  return ranked.map((outer) {
    final show = outer['show'] is Map ? outer['show'] as Map : outer;
    final id = show['id'] ?? outer['showId'];
    return FavouriteDisplayItem(
        title: (show['title'] ?? show['name'] ?? 'Show').toString(),
        imagePath: show['posterPath']?.toString(),
        route: id == null ? null : '/shows/$id');
  }).toList();
}

void showAllFavouritesSheet(
    BuildContext context, List<FavoriteMovie> movies, List<dynamic> shows) {
  showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheet) => SizedBox(
          height: MediaQuery.sizeOf(sheet).height * .8,
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(children: [
                  Expanded(
                      child: Text(context.l10n.favouriteFilmsShows,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800))),
                  IconButton(
                      tooltip: context.l10n.closeFavourites,
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close)),
                ])),
            Expanded(
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    children: [
                  for (final group in [
                    ('Films', favouriteMovieItems(movies)),
                    ('Shows', favouriteShowItems(shows))
                  ]) ...[
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text('${group.$1} (${group.$2.length})',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700))),
                    if (group.$2.isEmpty)
                      Text(context.l10n
                          .noFavouriteYet((group.$1.toLowerCase()).toString())),
                    for (final item in group.$2)
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.title),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: item.route == null
                              ? null
                              : () {
                                  final router = GoRouter.of(context);
                                  Navigator.pop(sheet);
                                  router.push(item.route!);
                                }),
                  ],
                ])),
          ])));
}

class FavouriteDisplayItem {
  const FavouriteDisplayItem({
    required this.title,
    required this.imagePath,
    required this.route,
    this.department,
    this.featuredRoles = const [],
  });

  final String title;
  final String? imagePath;
  final String? route;
  final String? department;
  final List<String> featuredRoles;
}

class FavouritePosterRail extends StatelessWidget {
  const FavouritePosterRail({
    super.key,
    required this.title,
    required this.items,
    this.limit,
    this.previewLimit,
    this.circular = false,
    this.onRank,
    this.onSeeAll,
  });

  final VoidCallback? onRank;
  final VoidCallback? onSeeAll;
  final String title;
  final List<FavouriteDisplayItem> items;
  final int? limit;

  /// Only non-favourite collections use a shortened preview on the profile.
  final int? previewLimit;
  final bool circular;

  void showAll(BuildContext context) {
    if (!circular) {
      showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: context.colors.background,
          constraints: const BoxConstraints(maxWidth: 760),
          builder: (sheet) => SafeArea(
              top: false,
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(sheet).height * .88),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
                        child: Row(children: [
                          Expanded(child: FlixieSectionHeader(title: title)),
                          IconButton(
                              tooltip: 'Close',
                              onPressed: () => Navigator.pop(sheet),
                              icon: const Icon(Icons.close))
                        ])),
                    Flexible(
                        child: ListView(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                            children: [
                          Text(
                              limit == null
                                  ? '${items.length} titles'
                                  : '${items.length} of $limit spots filled',
                              style: TextStyle(color: context.colors.light)),
                          const SizedBox(height: 12),
                          _posters(sheet, full: true),
                        ]))
                  ]))));
      return;
    }
    showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (context) => SizedBox(
            height: MediaQuery.sizeOf(context).height * .8,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 8, 12),
                child: Row(children: [
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: context.colors.textPrimary)),
                      const SizedBox(height: 4),
                      Text(
                          limit == null
                              ? context.l10n
                                  .favouriteCount((items.length).toString())
                              : context.l10n.ofFavourites(
                                  (items.length).toString(),
                                  (limit).toString()),
                          style: TextStyle(
                              fontSize: circular ? 12 : 13,
                              color: circular
                                  ? context.colors.primaryText
                                  : context.colors.light)),
                    ],
                  )),
                  IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context)),
                ]),
              ),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                      circular ? 12 : 20, 0, circular ? 12 : 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => circular
                      ? Divider(
                          height: 1,
                          thickness: .5,
                          color: context.colors.tabBarBorder)
                      : const SizedBox(height: 8),
                  itemBuilder: (sheetContext, index) {
                    final item = items[index];
                    final raw = item.imagePath;
                    final url = raw == null
                        ? null
                        : raw.startsWith('http')
                            ? raw
                            : 'https://image.tmdb.org/t/p/w185$raw';
                    return Material(
                      color: circular
                          ? item.featuredRoles.isEmpty
                              ? Colors.transparent
                              : context.colors.primaryText
                                  .withValues(alpha: .08)
                          : context.colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(circular ? 4 : 14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: item.route == null
                            ? null
                            : () {
                                final router = GoRouter.of(context);
                                Navigator.pop(sheetContext);
                                router.push(item.route!);
                              },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: circular ? 12 : 10,
                              vertical: circular ? 6 : 10),
                          child: Row(children: [
                            if (!circular) ...[
                              SizedBox(
                                  width: 26,
                                  child: Text('${index + 1}',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: context.colors.primaryText))),
                              const SizedBox(width: 10),
                            ],
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: SizedBox(
                                  width: circular ? 40 : 44,
                                  height: circular ? 60 : 66,
                                  child: url == null
                                      ? const Icon(Icons.movie_outlined)
                                      : Image.network(url,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                                  Icons.movie_outlined))),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(item.title,
                                      style: TextStyle(
                                          fontSize: circular ? 15 : 14,
                                          fontWeight: FontWeight.w700,
                                          color: context.colors.textPrimary)),
                                  if (item.department?.isNotEmpty == true) ...[
                                    const SizedBox(height: 4),
                                    Text(item.department!,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: context.colors.light)),
                                  ],
                                ])),
                            if (item.featuredRoles.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              SizedBox(
                                  width: 80,
                                  child: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        for (final role in item.featuredRoles)
                                          Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.check,
                                                    size: 16,
                                                    color: context
                                                        .colors.primaryText),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                    child: Text(role,
                                                        style: TextStyle(
                                                            fontSize: 12,
                                                            color: context
                                                                .colors
                                                                .primaryText))),
                                              ]),
                                      ])),
                            ],
                            const SizedBox(width: 8),
                            Icon(Icons.chevron_right,
                                size: 20,
                                color: circular
                                    ? context.colors.primaryText
                                    : context.colors.light),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ])));
  }

  Widget _posters(BuildContext context, {required bool full}) =>
      LayoutBuilder(builder: (c, box) {
        final scale = MediaQuery.textScalerOf(c).scale(14) / 14;
        final posters =
            full || previewLimit == null ? items : items.take(previewLimit!);
        final maxColumns = posters.length == 5 || posters.length > 8 ? 5 : 4;
        final gap = full ? 10.0 : 8.0;
        final hasLabels =
            posters.any((item) => item.imagePath?.isNotEmpty != true);
        final minWidth = hasLabels && scale > 1 ? 48 * scale : 48.0;
        final columns = full
            ? (box.maxWidth / (84 * scale)).floor().clamp(2, 5)
            : ((box.maxWidth + gap) / (minWidth + gap))
                .floor()
                .clamp(1, maxColumns);
        final w = (box.maxWidth - gap * (columns - 1)) / columns - .01;
        return Wrap(spacing: gap, runSpacing: full ? 18 : gap, children: [
          for (final (j, item) in posters.indexed)
            SizedBox(
                width: w,
                child: Semantics(
                    label: full ? null : item.title,
                    button: true,
                    child: InkWell(
                        onTap: item.route == null
                            ? null
                            : () {
                                final router = GoRouter.of(c);
                                if (full) Navigator.pop(context);
                                router.push(item.route!);
                              },
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: AspectRatio(
                                      aspectRatio: 2 / 3,
                                      child: ColoredBox(
                                          color: c.colors.surface,
                                          child: item.imagePath?.isNotEmpty ==
                                                  true
                                              ? Image.network(
                                                  item.imagePath!
                                                          .startsWith('http')
                                                      ? item.imagePath!
                                                      : 'https://image.tmdb.org/t/p/w342${item.imagePath}',
                                                  fit: BoxFit.contain,
                                                  excludeFromSemantics: true,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Icon(
                                                          Icons.movie_outlined))
                                              : const Icon(
                                                  Icons.movie_outlined)))),
                              if (full ||
                                  item.imagePath?.isNotEmpty != true) ...[
                                const SizedBox(height: 7),
                                Wrap(spacing: 4, children: [
                                  Text('${j + 1}',
                                      style: TextStyle(
                                          color: c.colors.primaryText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800)),
                                  Text(item.title,
                                      style: TextStyle(
                                          color: c.colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13))
                                ])
                              ]
                            ]))))
        ]);
      });
  @override
  Widget build(BuildContext context) {
    final editLabel = title == context.l10n.favouriteShows
        ? context.l10n.editFavourite('shows')
        : context.l10n.editFavourite('films');
    if (!circular) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, box) {
          final heading = FlixieSectionHeader(title: title);
          // Recently watched and Saved for us open their own collections.
          final opensRanking = onSeeAll == null && items.length > 1;
          final label = opensRanking
              ? (onRank == null ? 'View ranking' : 'Edit ranking')
              : items.length == 1
                  ? 'All (1)'
                  : 'See all ${items.length}';
          final button = TextButton(
              style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  alignment: AlignmentDirectional.centerEnd),
              onPressed: onRank ?? onSeeAll ?? () => showAll(context),
              child: Text(label,
                  semanticsLabel:
                      opensRanking ? '$label for ${title.toLowerCase()}' : null,
                  textAlign: TextAlign.end));
          final action = onRank == null
              ? button
              : Tooltip(message: editLabel, child: button);
          if (box.maxWidth <
              270 * MediaQuery.textScalerOf(context).scale(16) / 16) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  heading,
                  Align(
                      alignment: AlignmentDirectional.centerEnd, child: action)
                ]);
          }
          return Row(children: [
            Expanded(child: heading),
            const SizedBox(width: 8),
            action
          ]);
        }),
        const SizedBox(height: 8),
        _posters(context, full: false)
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: FlixieSectionHeader(title: title)),
          if (onRank != null)
            IconButton(
              tooltip: editLabel,
              onPressed: onRank,
              icon: Icon(Icons.edit_outlined,
                  color: context.colors.primaryText, size: 22),
            ),
          TextButton(
            onPressed: onSeeAll ?? () => showAll(context),
            child: Text(
                [
                  context.l10n.favouriteFilms,
                  context.l10n.favouriteMovies,
                  context.l10n.favouriteShows,
                  context.l10n.favouritePeople
                ].contains(title)
                    ? 'All (${items.length})'
                    : 'See all',
                style:
                    TextStyle(color: context.colors.primaryText, fontSize: 14)),
          ),
        ]),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, constraints) {
          final tablet = constraints.maxWidth >= 550;
          final width = tablet
              ? ((constraints.maxWidth - 40) / 5).clamp(104.0, 160.0)
              : 104.0;
          final posterHeight = circular ? width - 8 : width * 1.5;
          final scaler = MediaQuery.textScalerOf(context);
          final titleStyle = TextStyle(
              inherit: false,
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              color: context.colors.light,
              fontSize: 13,
              height: 1.4,
              fontWeight: FontWeight.w600);
          var titleHeight = scaler.scale(36);
          {
            for (final item in (circular ? items : items.take(10))) {
              final painter = TextPainter(
                text: TextSpan(text: item.title, style: titleStyle),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout(
                  maxWidth: circular ? width : width - scaler.scale(20) - 6);
              if (painter.height > titleHeight) titleHeight = painter.height;
              painter.dispose();
            }
          }
          return SizedBox(
            height: posterHeight + 6 + titleHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: circular ? items.length : items.length.clamp(0, 10),
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                final rawPath = item.imagePath;
                final imageUrl = rawPath == null
                    ? null
                    : rawPath.startsWith('http')
                        ? rawPath
                        : 'https://image.tmdb.org/t/p/w342$rawPath';
                return SizedBox(
                  width: width,
                  child: InkWell(
                    onTap: item.route == null
                        ? null
                        : () => context.push(item.route!),
                    borderRadius: BorderRadius.circular(12),
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            circular ? 999 : 10,
                          ),
                          child: SizedBox(
                            width: circular ? width - 8 : width,
                            height: posterHeight,
                            child: imageUrl == null
                                ? ColoredBox(
                                    color: context.colors.surfaceElevated,
                                    child: Icon(
                                      Icons.favorite_outline_rounded,
                                      color: context.colors.medium,
                                    ),
                                  )
                                : Image.network(
                                    imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.image_not_supported_outlined,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!circular) ...[
                                Text('${index + 1}',
                                    style: TextStyle(
                                        color: context.colors.primaryText,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                  child: Text(item.title,
                                      textAlign: circular
                                          ? TextAlign.center
                                          : TextAlign.start,
                                      style: titleStyle)),
                            ]),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        }),
      ],
    );
  }
}
