import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/favourite_poster_rail.dart';
import 'package:flixie_app/models/user.dart';

enum ProfileLibrary { watched, watchlist, favourites }

extension on ProfileLibrary {
  Color color(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return switch (this) {
      ProfileLibrary.watched => context.colors.primaryText,
      ProfileLibrary.watchlist =>
        light ? const Color(0xFF2863A6) : const Color(0xFF8EBEFF),
      ProfileLibrary.favourites =>
        light ? const Color(0xFFA33783) : const Color(0xFFEEA0D5),
    };
  }

  String title(BuildContext context) => switch (this) {
        ProfileLibrary.watched => 'Watched',
        ProfileLibrary.watchlist => 'Watchlist',
        ProfileLibrary.favourites => context.l10n.favourites,
      };
}

List<Map<String, dynamic>> _entries(
    User user, ProfileLibrary library, bool shows) {
  final List<dynamic> entries = shows
      ? switch (library) {
          ProfileLibrary.watched => user.watchedShows ?? [],
          ProfileLibrary.watchlist => user.showWatchlist ?? [],
          ProfileLibrary.favourites => user.favoriteShows ?? [],
        }
      : switch (library) {
          ProfileLibrary.watched =>
            (user.watchedMovies ?? []).map((e) => e.toJson()).toList(),
          ProfileLibrary.watchlist =>
            (user.movieWatchlist ?? []).map((e) => e.toJson()).toList(),
          ProfileLibrary.favourites =>
            (user.favoriteMovies ?? []).map((e) => e.toJson()).toList(),
        };
  return entries
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .where((e) => e['removed'] != true)
      .toList();
}

/// The whole column is a shortcut, including its movie/show breakdown.
class ProfileLibraryTotals extends StatelessWidget {
  const ProfileLibraryTotals(
      {super.key, required this.user, this.tablet = false});
  final User user;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    if (tablet ||
        MediaQuery.textScalerOf(context).scale(1) > 1.4 ||
        MediaQuery.sizeOf(context).width < 360) {
      return Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final library in ProfileLibrary.values)
              _tabletRow(context, library),
          ],
        )),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        for (final library in ProfileLibrary.values) ...[
          if (library != ProfileLibrary.watched)
            Container(width: 1, height: 48, color: context.colors.tabBarBorder),
          Expanded(child: Builder(builder: (context) {
            final movies = _entries(user, library, false).length;
            final shows = _entries(user, library, true).length;
            return Semantics(
              button: true,
              label:
                  '${library.title(context)}, ${movies + shows} titles. Open ${library.title(context).toLowerCase()}',
              child: InkWell(
                key: ValueKey('profile-total-${library.name}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  switch (library) {
                    case ProfileLibrary.watched:
                      context.push('/watch-history');
                    case ProfileLibrary.watchlist:
                      context.go('/watchlist');
                    case ProfileLibrary.favourites:
                      showAllFavouritesSheet(context, user.favoriteMovies ?? [],
                          user.favoriteShows ?? []);
                  }
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${movies + shows}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: library.color(context),
                            fontWeight: FontWeight.w900,
                            fontSize: 24)),
                    Text(library.title(context),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: context.colors.medium,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 5),
                    Text(
                        '$movies ${movies == 1 ? 'film' : 'films'} · $shows ${shows == 1 ? 'show' : 'shows'}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: context.colors.light)),
                  ]),
                ),
              ),
            );
          })),
        ],
      ]),
    );
  }

  void _open(BuildContext context, ProfileLibrary library) {
    switch (library) {
      case ProfileLibrary.watched:
        context.push('/watch-history');
      case ProfileLibrary.watchlist:
        context.go('/watchlist');
      case ProfileLibrary.favourites:
        showAllFavouritesSheet(
            context, user.favoriteMovies ?? [], user.favoriteShows ?? []);
    }
  }

  Widget _tabletRow(BuildContext context, ProfileLibrary library) {
    final movies = _entries(user, library, false).length;
    final shows = _entries(user, library, true).length;
    return Semantics(
      button: true,
      label:
          '${library.title(context)}, ${movies + shows} titles. Open ${library.title(context).toLowerCase()}',
      child: InkWell(
        key: ValueKey('profile-total-${library.name}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(context, library),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(library.title(context),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: context.colors.medium))),
                Text('${movies + shows}',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: library.color(context))),
                const SizedBox(width: 12),
                Icon(Icons.chevron_right,
                    size: 20, color: context.colors.medium),
              ]),
              const SizedBox(height: 4),
              Text(
                  '$movies ${movies == 1 ? 'film' : 'films'} · $shows ${shows == 1 ? 'show' : 'shows'}',
                  style: TextStyle(
                      fontSize: 13, height: 1.4, color: context.colors.medium)),
            ],
          ),
        ),
      ),
    );
  }
}
