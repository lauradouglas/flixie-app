import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_section_header.dart';
import 'package:flixie_app/models/user.dart';
import 'favourite_poster_rail.dart';

/// Only explicitly chosen, still-favourited people appear on a public profile.
List<FavouriteDisplayItem> featuredProfilePeople(User user) {
  final people = <int, Map>{};
  for (final outer in (user.favoritePeople ?? const []).whereType<Map>()) {
    if (outer['removed'] == true) continue;
    final person = outer['person'] is Map ? outer['person'] as Map : outer;
    final id = person['id'] ?? outer['personId'];
    if (id is int && person['removed'] != true) people[id] = person;
  }
  final roles = <int, List<String>>{};
  for (final role in const ['director', 'actor', 'actress']) {
    final id = user.featuredPeople[role];
    if (id != null && people.containsKey(id)) {
      roles
          .putIfAbsent(id, () => [])
          .add('${role[0].toUpperCase()}${role.substring(1)}');
    }
  }
  return [
    for (final entry in roles.entries)
      FavouriteDisplayItem(
        title: people[entry.key]!['name']?.toString() ?? 'Person',
        imagePath: (people[entry.key]!['profileImgUrl'] ??
                people[entry.key]!['profilePath'])
            ?.toString(),
        route: '/people/${entry.key}',
        featuredRoles: entry.value,
        department: people[entry.key]!['department']?.toString(),
      ),
  ];
}

class FriendProfileFavourites extends StatelessWidget {
  const FriendProfileFavourites({super.key, required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    final movies = favouriteMovieItems(user.favoriteMovies ?? []);
    final shows = favouriteShowItems(user.favoriteShows ?? []);
    final people = featuredProfilePeople(user);
    final sections = <Widget>[
      if (movies.isNotEmpty)
        FavouritePosterRail(title: context.l10n.favouriteFilms, items: movies),
      if (shows.isNotEmpty)
        FavouritePosterRail(title: context.l10n.favouriteShows, items: shows),
      if (people.isNotEmpty) _ChosenPeople(people: people),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < sections.length; i++) ...[
        if (i > 0) const SizedBox(height: 24),
        sections[i],
      ],
    ]);
  }
}

class _ChosenPeople extends StatelessWidget {
  const _ChosenPeople({required this.people});
  final List<FavouriteDisplayItem> people;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FlixieSectionHeader(title: context.l10n.favouritePeople),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
            final columns = largeText
                ? (constraints.maxWidth / 160).floor().clamp(1, 3)
                : 3;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(spacing: 12, runSpacing: 16, children: [
              for (final person in people)
                SizedBox(
                    width: width,
                    child: InkWell(
                      onTap: () => context.push(person.route!),
                      borderRadius: BorderRadius.circular(10),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: AspectRatio(
                                  aspectRatio: 2 / 3,
                                  child: person.imagePath?.isNotEmpty == true
                                      ? Image.network(
                                          person.imagePath!.startsWith('http')
                                              ? person.imagePath!
                                              : 'https://image.tmdb.org/t/p/w342${person.imagePath}',
                                          fit: BoxFit.cover,
                                          alignment: Alignment.topCenter,
                                          errorBuilder: (_, __, ___) =>
                                              const _PersonPlaceholder())
                                      : const _PersonPlaceholder(),
                                )),
                            const SizedBox(height: 8),
                            Text(person.title,
                                style: TextStyle(
                                    fontSize: 14,
                                    height: 1.3,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.textPrimary)),
                            const SizedBox(height: 3),
                            Text(person.featuredRoles.join(' · '),
                                style: TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: context.colors.primaryText)),
                          ]),
                    )),
            ]);
          }),
        ],
      );
}

class _PersonPlaceholder extends StatelessWidget {
  const _PersonPlaceholder();
  @override
  Widget build(BuildContext context) => ColoredBox(
      color: context.colors.surfaceElevated,
      child:
          Icon(Icons.person_outline, color: context.colors.medium, size: 32));
}
