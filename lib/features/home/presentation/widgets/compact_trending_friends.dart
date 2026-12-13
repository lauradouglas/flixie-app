import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/skeleton.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import '../home_friend_activity_selection.dart';
import '../models/home_section.dart';

/// Compact counts lead to a live, account-scoped list of the actual people.
class CompactTrendingFriends extends StatelessWidget {
  const CompactTrendingFriends({
    super.key,
    required this.title,
    required this.activity,
    required this.onRetry,
    this.isCurrent,
  });
  final String title;
  final HomeSection<List<FriendMediaInteraction>> activity;
  final VoidCallback onRetry;
  final bool Function()? isCurrent;

  Future<void> _showPeople(BuildContext context) => showFlixiePromptSheet<void>(
      context: context,
      maxHeightFraction: .85,
      builder: (context) => ListenableBuilder(
          listenable: activity,
          builder: (context, _) {
            if (isCurrent?.call() == false) {
              return const Text('This activity is no longer available.');
            }
            final people = selectHomeFriendActivity(activity.value.data);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('Friends’ activity',
                            style: Theme.of(context).textTheme.titleLarge)),
                    IconButton(
                        tooltip: 'Close friends’ activity',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close)),
                  ]),
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  if (people.isEmpty)
                    const Text(
                        'No friends have watchlisted or favourited this yet.'),
                  for (var i = 0; i < people.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, color: context.colors.tabBarBorder),
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(children: [
                          _Avatar(person: people[i], size: 38),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(people[i].username,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            fontWeight: FontWeight.w700)),
                                const SizedBox(height: 4),
                                Wrap(spacing: 12, runSpacing: 6, children: [
                                  if (people[i].onWatchlist)
                                    const _Signal(
                                        watchlist: true, label: 'On watchlist'),
                                  if (people[i].favourited)
                                    const _Signal(
                                        watchlist: false, label: 'Favourited'),
                                ]),
                              ])),
                        ])),
                  ],
                ]);
          }));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: activity,
      builder: (context, _) {
        final state = activity.value;
        final people = selectHomeFriendActivity(state.data);
        if (people.isEmpty) {
          if (state.error != null) {
            return TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry friends’ activity'));
          }
          return ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: state.loading
                      ? Semantics(
                          label: 'Loading friends’ activity',
                          child: const ExcludeSemantics(
                              child: Row(children: [
                            SkeletonBox(
                                width: 26, height: 26, borderRadius: 13),
                            SizedBox(width: 10),
                            Expanded(child: SkeletonBox(height: 12)),
                          ])))
                      : Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                              'No friends’ watchlists or favourites yet',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: context.colors.light)))));
        }
        final watchlists = people.where((p) => p.onWatchlist).length;
        final favourites = people.where((p) => p.favourited).length;
        return Semantics(
            button: true,
            label:
                'Friends for $title: $watchlists on watchlist, $favourites favourited',
            child: InkWell(
                onTap: () => _showPeople(context),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        child: Row(children: [
                          ExcludeSemantics(
                              child: SizedBox(
                                  width: people.length > 1 ? 48 : 28,
                                  height: 28,
                                  child:
                                      Stack(clipBehavior: Clip.none, children: [
                                    for (var i = 0;
                                        i < people.take(2).length;
                                        i++)
                                      PositionedDirectional(
                                          start: i * 20,
                                          child: _Avatar(
                                              person: people[i], size: 28)),
                                  ]))),
                          const SizedBox(width: 10),
                          Expanded(
                              child:
                                  Wrap(spacing: 12, runSpacing: 5, children: [
                            if (watchlists > 0)
                              _Signal(
                                  watchlist: true,
                                  label: '$watchlists on watchlist'),
                            if (favourites > 0)
                              _Signal(
                                  watchlist: false,
                                  label: '$favourites favourited'),
                          ])),
                          const SizedBox(width: 6),
                          Icon(Icons.chevron_right,
                              size: 18, color: context.colors.light),
                        ])))));
      });
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.person, required this.size});
  final FriendMediaInteraction person;
  final double size;
  @override
  Widget build(BuildContext context) => ProfileAvatarView(
      avatar: person.avatar,
      profileBadges: person.profileBadges,
      fallbackText: person.username.characters.firstOrNull ?? '?',
      fallbackColor: context.colors.surfaceElevated,
      size: size);
}

class _Signal extends StatelessWidget {
  const _Signal({required this.watchlist, required this.label});
  final bool watchlist;
  final String label;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
            watchlist ? Icons.bookmark_outline_rounded : Icons.favorite_rounded,
            size: 14,
            color: watchlist ? context.colors.primary : context.colors.danger),
        const SizedBox(width: 4),
        Flexible(
            child: Text(label,
                style: TextStyle(fontSize: 12, color: context.colors.light))),
      ]);
}
