import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import '../../data/genre_community_service.dart';
import 'community_media.dart';
import 'community_watchlist_button.dart';
import 'discussion/discussion_labels.dart';

class GenreReviewCard extends StatefulWidget {
  const GenreReviewCard(
      {super.key,
      required this.item,
      required this.genreName,
      this.rating,
      this.onReturn,
      this.divider = false});
  final ActivityListItem item;
  final String genreName;
  final GenreMemberRating? rating;
  final Future<void> Function()? onReturn;
  final bool divider;

  @override
  State<GenreReviewCard> createState() => _GenreReviewCardState();
}

class _GenreReviewCardState extends State<GenreReviewCard> {
  bool _revealed = false;

  @override
  void didUpdateWidget(GenreReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) _revealed = false;
  }

  Future<void> _openReview() async {
    final item = widget.item;
    await context
        .push(communityReviewPath(item.userId, item.type.value, item.id));
    if (mounted) await widget.onReturn?.call();
  }

  Widget _byline(BuildContext context, bool hidden) {
    final item = widget.item;
    final name = item.firstName.trim().isEmpty ? item.username : item.firstName;
    final date = DateTime.tryParse(item.createdAt);
    final score = item.reviewData?.rating ?? item.mediaRating?.toInt();
    final profile = InkWell(
        onTap: () => context
            .push('/community/profiles/${Uri.encodeComponent(item.userId)}'),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                  padding: const EdgeInsets.all(4),
                  child: ProfileAvatarView(
                      avatar: item.avatar,
                      profileBadges: item.profileBadges,
                      contentSize: 28,
                      fallbackText:
                          item.username.isEmpty ? '?' : item.username[0],
                      fallbackColor: context.colors.primary)),
              const SizedBox(width: 8),
              Flexible(
                  child: Wrap(
                      spacing: 8,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                    if (date != null)
                      Text(communityRelativeTime(date),
                          style: TextStyle(
                              fontSize: 13, color: context.colors.light))
                  ]))
            ])));
    return Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          profile,
          if (score != null && score > 0)
            Text(hidden ? 'Rated' : '$score/10',
                semanticsLabel:
                    hidden ? 'Rated' : '$name rated this $score out of 10',
                style: TextStyle(
                    color: context.colors.warning,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final review = item.reviewData;
    final concealed = review?.containsSpoilers == true && !_revealed;
    final show = item.showId != null;
    final mediaId = item.showId ?? item.movieId;
    final hidden =
        hideMovieRatings(context, mediaId, ownerId: item.userId, isShow: show);
    final hideAverage = hideMovieRatings(context, mediaId, isShow: show);
    final average = widget.rating;
    final mediaStyle = TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: context.colors.light);
    final copy =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 4, children: [
        Text(item.mediaTitle ?? 'Review', style: mediaStyle),
        Text(show ? '· Show' : '· Film', style: mediaStyle)
      ]),
      const SizedBox(height: 6),
      if (concealed)
        Row(children: [
          Icon(Icons.visibility_off_outlined,
              size: 16, color: context.colors.tertiaryTint),
          const SizedBox(width: 6),
          Flexible(
              child: Text('Review contains spoilers',
                  style: TextStyle(
                      color: context.colors.tertiaryTint,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      height: 1.5))),
        ])
      else ...[
        if (review?.title.trim().isNotEmpty == true)
          Text(review!.title,
              style: const TextStyle(
                  fontSize: 18, height: 1.3, fontWeight: FontWeight.w800)),
        if (review?.body.trim().isNotEmpty == true) ...[
          const SizedBox(height: 5),
          Text(review!.body,
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: context.colors.light)),
        ],
      ],
      if (average != null && !hideAverage && average.count > 0) ...[
        const SizedBox(height: 10),
        Text(
            '${widget.genreName} · ${average.average.toStringAsFixed(1)}/10 · ${average.count} ${average.count == 1 ? 'member' : 'members'}',
            semanticsLabel:
                '${widget.genreName} average ${average.average.toStringAsFixed(1)} out of 10 from ${average.count} ${average.count == 1 ? 'member' : 'members'}',
            style: TextStyle(
                color: context.colors.secondaryTint,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w700)),
      ],
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 6),
      _byline(context, hidden),
      const SizedBox(height: 6),
      InkWell(
          onTap: _openReview,
          borderRadius: BorderRadius.circular(9),
          child: LayoutBuilder(builder: (context, box) {
            if (item.mediaPosterPath?.isNotEmpty != true) return copy;
            final poster = CommunityPoster(
                path: item.mediaPosterPath,
                width: box.maxWidth < 320 ? 68 : 80);
            if (box.maxWidth < 265 ||
                MediaQuery.textScalerOf(context).scale(14) > 20) {
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [poster, const SizedBox(height: 8), copy]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              poster,
              const SizedBox(width: 14),
              Expanded(child: copy)
            ]);
          })),
      const SizedBox(height: 6),
      Wrap(
          spacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: context.colors.primaryText),
                onPressed: concealed
                    ? () => setState(() => _revealed = true)
                    : _openReview,
                icon: Icon(
                    concealed
                        ? Icons.visibility_off_outlined
                        : Icons.chat_bubble_outline,
                    size: 17),
                label: Text(concealed ? 'Reveal review' : 'Read & discuss',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700))),
            if (mediaId != null)
              CommunityWatchlistButton(
                  item: item, compact: true, key: ValueKey((show, mediaId))),
          ]),
      const SizedBox(height: 5),
      if (widget.divider)
        Divider(height: 1, thickness: .5, color: context.colors.tabBarBorder),
    ]);
  }
}
