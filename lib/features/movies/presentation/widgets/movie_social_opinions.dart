import 'package:flixie_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_friend_activity.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/social/data/community_service.dart';

class MovieFriendsRatingSummary extends StatelessWidget {
  const MovieFriendsRatingSummary(
      {super.key,
      required this.activities,
      required this.movieId,
      this.isShow = false});
  final List<MovieFriendActivity> activities;
  final bool isShow;
  final int movieId;
  @override
  Widget build(BuildContext context) {
    final ratings = activities
        .where((a) => a.rating != null && a.rating! >= 1 && a.rating! <= 10)
        .toList();
    final hidden = hideMovieRatings(context, movieId, isShow: isShow);
    return Text(
        ratings.isEmpty
            ? '${activities.length} ${activities.length == 1 ? 'friend' : 'friends'} interacted'
            : '${ratings.length} ${ratings.length == 1 ? 'friend' : 'friends'} rated this${hidden ? '' : ' · ${(ratings.fold<int>(0, (sum, a) => sum + a.rating!) / ratings.length).toStringAsFixed(1)}/10 average'}',
        style: TextStyle(color: context.colors.medium, fontSize: 13));
  }
}

class MovieFriendOpinionRow extends StatelessWidget {
  const MovieFriendOpinionRow(
      {super.key,
      required this.activity,
      required this.movieId,
      this.isShow = false,
      required this.onTap});
  final MovieFriendActivity activity;
  final bool isShow;
  final int movieId;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final count = (activity.watchCount ?? 0) > 0
        ? activity.watchCount!
        : activity.isRewatch
            ? 2
            : 1;
    return OpinionPanel(
        compact: true,
        onTap: onTap,
        child: OpinionContent(
          avatar: ProfileAvatarView(
            fallbackColor: FlixieColors.primary,
            avatar: activity.avatar,
            profileBadges: activity.profileBadges,
            size: 42,
            fallbackText:
                activity.username.isEmpty ? '?' : activity.username[0],
          ),
          name: activity.username,
          score: OpinionRating(
              movieId: movieId,
              userId: activity.userId,
              rating: activity.rating,
              isShow: isShow),
          recommended: activity.recommended,
          details: Wrap(spacing: 12, runSpacing: 6, children: [
            if (isShow && activity.episodeProgress != null && !activity.watched)
              Text(activity.episodeProgress!.label,
                  style: TextStyle(
                      fontSize: 13, color: context.colors.primaryText)),
            if (activity.watched)
              Text(count == 1 ? 'Watched once' : 'Watched $count times',
                  style: TextStyle(fontSize: 13, color: context.colors.light)),
            if (activity.reviewed)
              _opinionStatus(context, Icons.rate_review_outlined, 'Review',
                  context.colors.primaryText,
                  visibleLabel: true),
            if (activity.favorited)
              _opinionStatus(context, Icons.favorite_rounded,
                  context.l10n.favourite, context.colors.danger),
            if (activity.onWatchlist)
              _opinionStatus(context, Icons.bookmark_rounded, 'In watchlist',
                  context.colors.warning),
          ]),
        ));
  }
}

Widget _opinionStatus(
        BuildContext context, IconData icon, String label, Color color,
        {bool visibleLabel = false}) =>
    Tooltip(
      message: label,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: color, size: 17, semanticLabel: label),
        if (visibleLabel) ...[
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ],
      ]),
    );

/// One shared surface, with consistent inset separators between opinions.
class OpinionGroup extends StatelessWidget {
  const OpinionGroup({super.key, required this.children, this.framed = true});
  final bool framed;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => children.isEmpty
      ? const SizedBox.shrink()
      : Container(
          decoration: framed
              ? BoxDecoration(
                  color: context.colors.surface.withValues(alpha: .58),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.colors.tabBarBorder),
                )
              : null,
          clipBehavior: framed ? Clip.antiAlias : Clip.none,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child:
                        Divider(height: 1, color: context.colors.tabBarBorder)),
              children[i],
            ],
          ]));
}

class OpinionContent extends StatelessWidget {
  const OpinionContent(
      {super.key,
      required this.avatar,
      required this.name,
      required this.score,
      required this.details,
      this.recommended});
  final Widget avatar, score, details;
  final String name;
  final bool? recommended;
  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Padding(padding: const EdgeInsets.all(4), child: avatar),
        const SizedBox(width: 12),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          final title = Text(name,
              style: TextStyle(
                  color: context.colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700));
          final rating = Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                score,
                if (recommended != null)
                  _opinionStatus(
                      context,
                      recommended!
                          ? Icons.thumb_up_rounded
                          : Icons.thumb_down_rounded,
                      recommended! ? 'Recommended' : 'Not recommended',
                      recommended!
                          ? context.colors.success
                          : context.colors.danger)
              ]);
          final stacked = constraints.maxWidth < 180 ||
              MediaQuery.textScalerOf(context).scale(15) > 20;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (stacked) ...[title, const SizedBox(height: 4), rating] else
                  Row(children: [
                    Expanded(child: title),
                    const SizedBox(width: 8),
                    rating
                  ]),
                const SizedBox(height: 4),
                details,
              ]);
        })),
        const SizedBox(width: 8),
        Icon(Icons.chevron_right_rounded,
            color: context.colors.primaryText, size: 20),
      ]);
}

class OpinionRating extends StatelessWidget {
  const OpinionRating(
      {super.key,
      required this.movieId,
      required this.userId,
      required this.rating,
      this.isShow = false});
  final int movieId;
  final String userId;
  final int? rating;
  final bool isShow;
  @override
  Widget build(BuildContext context) {
    if (rating == null) return const SizedBox.shrink();
    final hidden =
        hideMovieRatings(context, movieId, ownerId: userId, isShow: isShow);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (!hidden) ...[
        Icon(Icons.star_rounded, size: 20, color: context.colors.warning),
        const SizedBox(width: 4)
      ],
      Text(hidden ? 'Rated' : '$rating/10',
          style: TextStyle(
              color: context.colors.warning,
              fontSize: 17,
              fontWeight: FontWeight.w700))
    ]);
  }
}

class OpinionPanel extends StatelessWidget {
  const OpinionPanel(
      {super.key,
      required this.child,
      required this.onTap,
      this.compact = false});
  final bool compact;
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
            onTap: onTap,
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: child)),
      );
}

class MovieFollowingOpinions extends StatefulWidget {
  const MovieFollowingOpinions(
      {super.key, required this.movieId, required this.viewerId, this.load});
  final int movieId;
  final String viewerId;
  final Future<CommunityPage> Function(String? cursor)? load;
  @override
  State<MovieFollowingOpinions> createState() => _MovieFollowingOpinionsState();
}

class _MovieFollowingOpinionsState extends State<MovieFollowingOpinions> {
  final _items = <ActivityListItem>[];
  String? _cursor;
  bool _loading = false, _failed = false, _expanded = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await (widget.load?.call(_cursor) ??
          const CommunityService()
              .followedMovieReviews(widget.movieId, cursor: _cursor));
      if (!mounted) return;
      setState(() {
        // Defensive title check also avoids unrelated content against an older API.
        final ids = _items.map((i) => i.id).toSet();
        _items.addAll(page.items.where((i) =>
            i.movieId == widget.movieId &&
            i.type == ActivityListType.movieReview &&
            ids.add(i.id)));
        _cursor = page.nextCursor;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('People you follow',
                  style: TextStyle(
                      color: context.colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700))),
          if (!_expanded && (_items.length > 3 || _cursor != null))
            TextButton(
                onPressed: () => setState(() => _expanded = true),
                child: const Text('View all'))
        ]),
        Text('Public ratings & reviews',
            style: TextStyle(color: context.colors.medium, fontSize: 13)),
        const SizedBox(height: 12),
        OpinionGroup(children: [
          for (final item in _items.take(_expanded ? _items.length : 3))
            OpinionPanel(
                onTap: () => context.push(
                    '/community/posts/${Uri.encodeComponent(item.userId)}/${item.type.value}/${Uri.encodeComponent(item.id)}'),
                child: OpinionContent(
                  avatar: ProfileAvatarView(
                      fallbackColor: FlixieColors.primary,
                      avatar: item.avatar,
                      profileBadges: item.profileBadges,
                      size: 42,
                      fallbackText:
                          item.username.isEmpty ? '?' : item.username[0]),
                  name: item.username,
                  score: OpinionRating(
                      movieId: widget.movieId,
                      userId: item.userId,
                      rating: item.reviewData?.rating),
                  recommended: item.recommended,
                  details: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            item.reviewData?.containsSpoilers == true
                                ? 'Review contains spoilers'
                                : item.reviewData?.title ?? 'Shared a review',
                            style: TextStyle(
                                fontSize: 13, color: context.colors.light)),
                        if (item.favorited) ...[
                          const SizedBox(height: 4),
                          _opinionStatus(context, Icons.favorite_rounded,
                              context.l10n.favourite, context.colors.danger),
                        ],
                      ]),
                )),
        ]),
        if (_loading)
          const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator())),
        if (_failed)
          TextButton(
              onPressed: _load,
              child: const Text('Couldn’t load followed reviews · Retry')),
        if (!_loading && !_failed && _items.isEmpty)
          Text('No public reviews from people you follow yet.',
              style: TextStyle(color: context.colors.medium)),
        if (_expanded && _cursor != null && !_loading && !_failed)
          TextButton(onPressed: _load, child: const Text('Load more reviews')),
      ]);
}
