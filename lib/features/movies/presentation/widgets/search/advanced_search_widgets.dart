import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/person.dart';
import '../../../models/shared_title.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'search_media_tile.dart';

class SearchPersonPortrait extends StatelessWidget {
  const SearchPersonPortrait({super.key, this.person, this.compact = false});
  final Person? person;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final path = person?.profileImgUrl;
    final placeholder = ColoredBox(
      color: context.colors.surfaceElevated,
      child: Center(
        child: Icon(person == null ? Icons.add : Icons.person_outline,
            color: context.colors.primaryText, size: compact ? 20 : 24),
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: compact ? 40 : 46,
        height: compact ? 40 : 46,
        child: path == null || path.isEmpty
            ? placeholder
            : CachedNetworkImage(
                imageUrl:
                    path.startsWith('https://') || path.startsWith('http://')
                        ? path
                        : 'https://image.tmdb.org/t/p/w185$path',
                fit: BoxFit.cover,
                memCacheWidth: 160,
                placeholder: (_, __) => placeholder,
                errorWidget: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}

class AdvancedSearchPersonField extends StatelessWidget {
  const AdvancedSearchPersonField({
    super.key,
    required this.person,
    required this.first,
    required this.onTap,
    this.compact = false,
  });
  final Person? person;
  final bool first, compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = person?.name ?? 'Choose ${first ? 'first' : 'second'} person';
    return Semantics(
      label: person == null ? label : 'Change ${person!.name}',
      button: true,
      child: Material(
        color: context.colors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(compact ? 12 : 14),
            child: Row(children: [
              SearchPersonPortrait(person: person, compact: compact),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    if (!compact) ...[
                      const SizedBox(height: 3),
                      Text(
                          person?.department ??
                              'Actor, director or crew member',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.colors.medium)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(compact ? Icons.tune : Icons.chevron_right,
                  color: context.colors.primaryText, size: 20),
            ]),
          ),
        ),
      ),
    );
  }
}

class SharedTitleTile extends StatelessWidget {
  const SharedTitleTile({
    super.key,
    required this.title,
    required this.first,
    required this.second,
    required this.onTap,
  });
  final SharedTitle title;
  final Person first, second;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SearchMediaTile.movie(
        movie: MovieShort(
            id: title.id,
            name: title.title,
            poster: title.posterPath,
            releaseDate: title.releaseDate,
            mediaType: title.isShow ? 'tv' : 'movie',
            voteAverage: title.rating),
        query: '',
        onTap: onTap,
        credits:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _credit(context, first.name, title.firstRoles),
          _credit(context, second.name, title.secondRoles),
        ]));
  }

  Widget _credit(BuildContext context, String name, List<String> roles) =>
      Text.rich(
          TextSpan(children: [
            TextSpan(
                text: name,
                style: TextStyle(color: context.colors.textPrimary)),
            TextSpan(text: ' · ${roles.join(' · ')}'),
          ]),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.colors.medium, height: 1.5));
}
