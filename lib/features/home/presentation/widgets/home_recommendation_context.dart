import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/features/recommendations/presentation/friend_endorsement_row.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/movie_short.dart';

List<FriendEndorsement> _visibleEvidence(
    BuildContext context, MovieShort movie) {
  final hideRatings = hideMovieRatings(context, movie.id, isShow: movie.isShow);
  final unique = <String, FriendEndorsement>{};
  for (final evidence in movie.friendEndorsements) {
    if (evidence.text.isEmpty || (hideRatings && evidence.action == 'rating')) {
      continue;
    }
    unique['${evidence.userId}:${evidence.action}:${evidence.rating}'] =
        evidence;
  }
  return unique.values.toList(growable: false);
}

Future<void> showHomeRecommendationContext(BuildContext context,
    {required MovieShort movie, required List<String> reasons}) {
  final owner = context.read<AuthProvider?>()?.dbUser?.id;
  final privacy = context.read<MovieRatingPrivacy?>();
  return showFlixiePromptSheet<void>(
      context: context,
      builder: (_) {
        final content = _RecommendationContext(
            movie: movie, reasons: reasons, owner: owner);
        return privacy == null
            ? content
            : ChangeNotifierProvider<MovieRatingPrivacy>.value(
                value: privacy, child: content);
      });
}

/// Account-scoped friend context for split and poster shelf layouts.
class HomeRecommendationFriends extends StatelessWidget {
  const HomeRecommendationFriends(
      {super.key,
      required this.movie,
      required this.reasons,
      this.inline = false,
      this.measuring = false});
  final bool inline, measuring;
  final MovieShort movie;
  final List<String> reasons;

  @override
  Widget build(BuildContext context) {
    final evidence = _visibleEvidence(context, movie);
    if (evidence.isEmpty) return const SizedBox.shrink();
    final people = <String, FriendEndorsement>{
      for (final item in evidence) item.userId: item
    }.values.toList(growable: false);
    final sameAction = evidence.every((e) => e.action == evidence.first.action);
    final count =
        '${people.length} ${people.length == 1 ? 'friend' : 'friends'}';
    final summary = sameAction
        ? switch (evidence.first.action) {
            'recommendation' =>
              '$count ${people.length == 1 ? 'recommends' : 'recommend'}',
            'favourite' => '$count favourited',
            'rating' => '$count rated',
            _ => 'From $count',
          }
        : 'From $count';
    final visible = people.take(3).toList(growable: false);
    final avatars = measuring
        ? SizedBox(width: 36 + (visible.length - 1) * 28.0, height: 36)
        : SizedBox(
            width: 36 + (visible.length - 1) * 28.0,
            height: 36,
            child: Stack(children: [
              for (var i = 0; i < visible.length; i++)
                PositionedDirectional(
                    start: i * 28.0,
                    top: 0,
                    child: SizedBox.square(
                        key: ValueKey(
                            'home-pick-friend-${movie.homeKey}-${visible[i].userId}'),
                        dimension: 36,
                        child: Center(
                            child: ProfileAvatarView(
                                avatar: visible[i].avatar,
                                fallbackText: visible[i]
                                        .username
                                        .trim()
                                        .characters
                                        .firstOrNull ??
                                    '?',
                                fallbackColor: FlixieColors.primary,
                                size: 32,
                                contentSize: 26,
                                profileBadges: visible[i].profileBadges)))),
            ]));
    final label = Text(summary,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: context.colors.light));
    return Semantics(
        button: true,
        label: '$summary. View recommendation details',
        excludeSemantics: true,
        child: InkWell(
            key: ValueKey('home-pick-friends-${movie.homeKey}'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => showHomeRecommendationContext(context,
                movie: movie, reasons: reasons),
            child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: inline
                        ? Row(children: [
                            avatars,
                            const SizedBox(width: 8),
                            Expanded(child: label),
                            const Icon(Icons.chevron_right, size: 18)
                          ])
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                avatars,
                                const SizedBox(height: 4),
                                label
                              ])))));
  }
}

class _RecommendationContext extends StatelessWidget {
  const _RecommendationContext(
      {required this.movie, required this.reasons, required this.owner});
  final MovieShort movie;
  final List<String> reasons;
  final String? owner;

  @override
  Widget build(BuildContext context) {
    if (context.watch<AuthProvider?>()?.dbUser?.id != owner) {
      return Text('This recommendation is no longer available. Return to Home.',
          style: Theme.of(context).textTheme.bodyMedium);
    }
    final evidence = _visibleEvidence(context, movie);
    final text = Theme.of(context).textTheme;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Why this pick', style: text.titleLarge),
          const SizedBox(height: 8),
          Text(movie.name, style: text.titleMedium),
          for (var i = 0; i < reasons.length; i++) ...[
            const SizedBox(height: 12),
            Text(reasons[i],
                style: text.bodyMedium?.copyWith(
                    color: i == 0
                        ? context.colors.warningTint
                        : context.colors.textPrimary)),
          ],
          if (evidence.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('From your friends', style: text.titleMedium),
            const SizedBox(height: 4),
            for (final item in evidence)
              FriendEndorsementRow(
                  evidence: item, movieId: movie.id, isShow: movie.isShow),
          ],
        ]);
  }
}

/// Only use evidence supplied for this viewer and permitted by their settings.
class HomePickReason extends StatelessWidget {
  const HomePickReason(
      {super.key,
      required this.movie,
      required this.measuring,
      required this.watched});
  final MovieShort movie;
  final bool measuring, watched;

  @override
  Widget build(BuildContext context) {
    final reasons = <String>{
      if (watched) 'One you might enjoy watching again',
      for (final reason in movie.recommendationReasons)
        if (reason.trim().isNotEmpty) reason.trim()
    }.toList();
    final evidence = _visibleEvidence(context, movie);
    final friend = evidence
        .where((e) => e.action == 'rating' && e.rating != null)
        .firstOrNull;
    if (reasons.isEmpty && evidence.isEmpty) return const SizedBox.shrink();
    return Semantics(
        button: true,
        label: 'Why this pick',
        child: InkWell(
            key: measuring ? null : ValueKey('home-pick-why-${movie.homeKey}'),
            onTap: () => showHomeRecommendationContext(context,
                movie: movie, reasons: reasons),
            child: Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (reasons.isNotEmpty)
                        Text(reasons.first,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(height: 1.4)),
                      if (friend != null) ...[
                        const SizedBox(height: 7),
                        Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox.square(
                                  dimension: 34,
                                  child: measuring
                                      ? null
                                      : Center(
                                          child: ProfileAvatarView(
                                              avatar: friend.avatar,
                                              fallbackText: friend.username
                                                      .characters.firstOrNull ??
                                                  '?',
                                              fallbackColor:
                                                  FlixieColors.primary,
                                              size: 30,
                                              contentSize: 24,
                                              profileBadges:
                                                  friend.profileBadges))),
                              Text(friend.username,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                              Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.star_rounded,
                                    size: 16, color: context.colors.warning),
                                Flexible(
                                    child: Text('${friend.rating}/10',
                                        style: TextStyle(
                                            color: context.colors.warning,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800))),
                              ]),
                            ]),
                      ] else if (evidence.isNotEmpty)
                        HomeRecommendationFriends(
                            movie: movie,
                            reasons: reasons,
                            inline: true,
                            measuring: measuring),
                    ]))));
  }
}
