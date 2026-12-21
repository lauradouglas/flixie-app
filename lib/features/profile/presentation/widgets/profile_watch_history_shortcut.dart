import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/user.dart';

class ProfileWatchHistoryShortcut extends StatelessWidget {
  const ProfileWatchHistoryShortcut({
    super.key,
    required this.user,
    required this.onOpen,
  });

  final User user;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final films = user.watchedMovies;
    final shows = user.watchedShows;
    final counts = films == null || shows == null
        ? null
        : '${films.where((item) => item.removed != true).length} films · '
            '${shows.where((item) => item is Map && item['removed'] != true).length} shows';
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('profile-watch-history'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(Icons.history_rounded,
                color: context.colors.primaryText, size: 25),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Watch history',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: context.colors.textPrimary,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  if (counts != null)
                    Text(counts,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light)),
                  Text('Search your watches and ratings',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.colors.light)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: context.colors.medium, size: 20),
          ]),
        ),
      ),
    );
  }
}
