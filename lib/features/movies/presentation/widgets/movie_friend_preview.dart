import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/domain/movie_friend_groups.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'movie_social_opinions.dart';

class MovieFriendPreview extends StatelessWidget {
  const MovieFriendPreview(
      {super.key,
      required this.groups,
      required this.onActivity,
      required this.onRatings,
      this.onRate});

  final MovieFriendGroups groups;
  final ValueChanged<FriendActivityTab> onActivity;
  final VoidCallback onRatings;
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tabs = groups.tabs;
    final rows = <Widget>[];
    void add(FriendActivityTab tab, IconData icon, Color color,
        String Function(int) label) {
      final members = tabs[tab]!;
      if (members.isEmpty) return;
      rows.add(_FriendGroupRow(
          icon: icon,
          color: color,
          label: label(members.length),
          friends: members,
          onTap: () => onActivity(tab)));
    }

    add(FriendActivityTab.recommend, Icons.thumb_up_outlined, c.primaryText,
        (n) => n == 1 ? '1 recommends it' : '$n recommend it');
    add(FriendActivityTab.favourites, Icons.favorite_outline_rounded, c.danger,
        (n) => '$n favourited it');
    add(FriendActivityTab.rewatched, Icons.repeat_rounded, c.secondary,
        (n) => '$n rewatched it');
    add(FriendActivityTab.watchlist, Icons.bookmark_outline_rounded, c.warning,
        (n) => n == 1 ? 'On 1 watchlist' : 'On $n watchlists');
    if (rows.isEmpty) {
      add(FriendActivityTab.watched, Icons.check_rounded, c.secondary,
          (n) => '$n watched it');
    }

    final score = groups.average;
    final count = groups.rated.length;
    final shown = score != null;
    final action = shown ? onRatings : onRate;
    return OpinionGroup(children: [
      SizedBox(
          width: double.infinity,
          child: Material(
              color: c.surfaceElevated.withValues(alpha: .68),
              child: InkWell(
                  onTap: count == 0 ? null : action,
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 14),
                      child: count == 0
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: Text('No ratings yet',
                                  style: TextStyle(color: c.light)))
                          : Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                  if (score != null)
                                    Text.rich(TextSpan(children: [
                                      TextSpan(
                                          text: score.toStringAsFixed(1),
                                          style: TextStyle(
                                              fontSize: 29,
                                              fontWeight: FontWeight.w800,
                                              color: c.warning)),
                                      TextSpan(
                                          text: ' /10',
                                          style: TextStyle(
                                              fontSize: 12, color: c.light)),
                                    ]))
                                  else
                                    Icon(Icons.lock_outline_rounded,
                                        color: c.primaryText),
                                  Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            shown
                                                ? 'Friends’ average'
                                                : 'Ratings hidden',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: c.white)),
                                        Text(
                                            shown
                                                ? (count == 1
                                                    ? 'From 1 rating'
                                                    : 'From $count ratings')
                                                : 'Rate this film to see scores',
                                            style: TextStyle(
                                                fontSize: 13, color: c.light)),
                                      ]),
                                  if (action != null)
                                    Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                              child: Text(
                                                  shown
                                                      ? 'See ratings'
                                                      : 'Rate it',
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14,
                                                      color: c.primaryText))),
                                          Icon(Icons.chevron_right_rounded,
                                              size: 18, color: c.primaryText)
                                        ])
                                ]))))),
      ...rows
    ]);
  }
}

String scoreLabel(FriendScoreGroup group) {
  if (group.low == null) return 'Unrated';
  return group.low == group.high
      ? '${group.low}/10'
      : '${group.low}–${group.high}/10';
}

class MovieFriendRatings extends StatelessWidget {
  const MovieFriendRatings(
      {super.key,
      required this.groups,
      required this.title,
      required this.onScore,
      required this.onAll});
  final MovieFriendGroups groups;
  final String? title;
  final ValueChanged<FriendScoreGroup> onScore;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final count = groups.rated.length;
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
              [
                if (title?.isNotEmpty == true) title!,
                count == 1 ? '1 rating' : '$count ratings'
              ].join(' · '),
              style: TextStyle(color: context.colors.light, fontSize: 13)),
          const SizedBox(height: 10),
          OpinionGroup(framed: false, children: [
            for (final group in groups.breakdown)
              _FriendGroupRow(
                  label: scoreLabel(group),
                  icon: group.low == null ? null : Icons.star_rounded,
                  color: group.low == null
                      ? context.colors.light
                      : context.colors.warning,
                  friends: group.friends,
                  score: true,
                  onTap: () => onScore(group))
          ]),
          const SizedBox(height: 10),
          FilledButton.tonal(
              style: FilledButton.styleFrom(
                  backgroundColor:
                      context.colors.primary.withValues(alpha: .14),
                  foregroundColor: context.colors.primaryText),
              onPressed: onAll,
              child: Text('View all ${groups.friends.length} friends'))
        ]));
  }
}

class _FriendGroupRow extends StatelessWidget {
  const _FriendGroupRow(
      {required this.label,
      required this.friends,
      required this.onTap,
      required this.icon,
      required this.color,
      this.score = false});
  final String label;
  final IconData? icon;
  final Color color;
  final bool score;
  final List<MovieFriendActivity> friends;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = friends.length;
    final size = score ? 38.0 : 32.0;
    final c = context.colors;
    final count = n == 1 ? '1 friend' : '$n friends';
    return Semantics(
        button: true,
        label: score ? '$label, $count' : label,
        child: Material(
            color: Colors.transparent,
            child: InkWell(
                onTap: onTap,
                child: ExcludeSemantics(
                    child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: score ? 0 : 12, vertical: 10),
                        constraints: const BoxConstraints(minHeight: 64),
                        child: LayoutBuilder(builder: (context, box) {
                          final scale =
                              MediaQuery.textScalerOf(context).scale(14) / 14;
                          final space =
                              box.maxWidth - (score ? 198 : 184) * scale;
                          final available =
                              (space / (size + 4)).floor().clamp(0, 4);
                          final more =
                              !score && n > available && available >= 2;
                          final limit =
                              more ? available - 1 : available.clamp(0, 3);
                          final leading = Text(label,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: score ? 16 : 14,
                                  color: score ? color : c.white));
                          return Row(children: [
                            if (icon != null) ...[
                              Icon(icon, size: 20, color: color),
                              SizedBox(width: score ? 3 : 8)
                            ],
                            if (score && available > 0)
                              SizedBox(
                                  width: icon == null ? 88 : 65, child: leading)
                            else
                              Expanded(child: leading),
                            for (final friend in friends.take(limit))
                              Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: ProfileAvatarView(
                                      size: size,
                                      avatar: friend.avatar,
                                      profileBadges: friend.profileBadges,
                                      fallbackText: friend.username.isEmpty
                                          ? '?'
                                          : friend.username.characters.first,
                                      fallbackColor: FlixieColors.primary)),
                            if (more)
                              Container(
                                  margin: const EdgeInsets.only(left: 4),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 5),
                                  constraints: BoxConstraints(
                                      minWidth: size, minHeight: size),
                                  decoration: BoxDecoration(
                                      color: c.surfaceElevated,
                                      borderRadius: BorderRadius.circular(24)),
                                  child: Center(
                                      child: Text('+${n - limit}',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: c.primaryText)))),
                            if (score) ...[
                              Expanded(
                                  child: Text(count,
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                          color: c.light,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)))
                            ],
                            const SizedBox(width: 6),
                            Icon(Icons.chevron_right_rounded,
                                size: 18, color: c.primaryText),
                          ]);
                        }))))));
  }
}
