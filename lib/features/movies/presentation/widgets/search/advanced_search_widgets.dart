import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/person.dart';
import '../../../models/shared_title.dart';
import 'search_content.dart';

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
    return ClipRRect(
      borderRadius: BorderRadius.circular(compact ? 6 : 8),
      child: SizedBox(
        width: compact ? 30 : 46,
        height: compact ? 40 : 60,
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
        color: context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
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
    final path = title.posterPath;
    final year = searchReleaseYear(title.releaseDate);
    final placeholder = ColoredBox(
      color: context.colors.surfaceElevated,
      child: Center(
          child: Icon(title.isShow ? Icons.live_tv : Icons.movie_outlined,
              color: context.colors.medium)),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 78,
                height: 117,
                child: path == null
                    ? placeholder
                    : CachedNetworkImage(
                        imageUrl: path.startsWith('https://') ||
                                path.startsWith('http://')
                            ? path
                            : 'https://image.tmdb.org/t/p/w185$path',
                        fit: BoxFit.contain,
                        memCacheWidth: 240,
                        placeholder: (_, __) => placeholder,
                        errorWidget: (_, __, ___) => placeholder,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text(
                      '${title.isShow ? 'Show' : 'Film'}${year == null ? '' : ' · $year'}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: context.colors.medium)),
                  const SizedBox(height: 10),
                  _credit(context, first.name, title.firstRoles),
                  _credit(context, second.name, title.secondRoles),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: context.colors.medium, size: 20),
          ]),
        ),
      ),
    );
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
