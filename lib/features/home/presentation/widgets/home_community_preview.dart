import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import '../models/home_activity_presentation.dart';

/// Person-first stories. Full posts own their existing access and spoiler rules.
class HomeCommunityPreview extends StatelessWidget {
  const HomeCommunityPreview(
      {super.key,
      required this.item,
      required this.onOpen,
      required this.onProfile,
      this.onComments,
      this.compact = false,
      this.reactionControls,
      this.commentCount,
      this.bottomSpacing = 14});
  final bool compact;
  final Widget? reactionControls;
  final int? commentCount;
  final ActivityListItem item;
  final VoidCallback onOpen, onProfile;
  final VoidCallback? onComments;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    if (item.removed) return const SizedBox.shrink();
    final content = HomeActivityPresentation(item);
    final hidden = hideMovieRatings(context, item.movieId,
        isShow: content.isShow, ownerId: item.userId);
    final name = item.username.trim().isNotEmpty
        ? item.username.trim()
        : item.firstName.trim().isNotEmpty
            ? item.firstName.trim()
            : 'Flixie member';
    final theme = Theme.of(context).textTheme;
    final posted = content.postedAgo(DateTime.now());
    final comments = commentCount ?? content.commentCount;
    final commentAction = comments != null && comments > 0 && onComments != null
        ? _CommentsButton(
            count: comments, onPressed: onComments!, compact: compact)
        : null;
    final openAction = _OpenButton(label: content.openLabel, onPressed: onOpen);
    final actor = Semantics(
        button: true,
        label: 'View $name’s profile',
        child: InkWell(
            onTap: onProfile,
            borderRadius: BorderRadius.circular(8),
            child: Row(children: [
              SizedBox(
                  width: 56,
                  height: 56,
                  child: Center(
                      child: ProfileAvatarView(
                          avatar: item.avatar,
                          profileBadges: item.profileBadges,
                          contentSize: 40,
                          fallbackText: name.characters.first,
                          fallbackColor: FlixieColors.primary))),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(name,
                        style: theme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Wrap(spacing: 6, children: [
                      Text(content.label,
                          style: theme.bodySmall?.copyWith(
                              fontSize: 12,
                              height: 1.5,
                              color: context.colors.light)),
                      if (posted != null)
                        Text('· $posted',
                            style: theme.bodySmall?.copyWith(
                                fontSize: 12,
                                height: 1.5,
                                color: context.colors.light)),
                    ]),
                  ])),
            ])));
    final titleAndScore = [
      Text(content.title,
          style: theme.titleMedium?.copyWith(
              fontSize: 16, height: 1.35, fontWeight: FontWeight.w700)),
      if (content.rating case final value?)
        if (hidden)
          Text('Rate to see score',
              style: theme.bodySmall?.copyWith(color: context.colors.light))
        else
          _StoryScore(value: value, compact: compact),
    ];
    final summary =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (compact)
        Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: titleAndScore)
      else
        Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: titleAndScore),
      if (content.kind == HomeActivityKind.watch || item.watchLogged) ...[
        const SizedBox(height: 6),
        _StateLine(
            icon: item.isRewatch ? Icons.repeat : Icons.check,
            text: _watchDetail()),
      ],
      if (content.kind == HomeActivityKind.favourite) ...[
        const SizedBox(height: 6),
        _StateLine(
            icon: Icons.favorite_border,
            text: content.isPerson
                ? 'A favourite person'
                : content.isShow
                    ? 'A favourite show'
                    : 'A favourite film'),
      ],
    ]);
    return Padding(
        padding: EdgeInsets.only(bottom: bottomSpacing),
        child: Material(
            color: Colors.transparent,
            child: InkWell(
                onTap: onOpen,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (content.kind == HomeActivityKind.list) ...[
                                actor,
                                const SizedBox(height: 8),
                                Text(content.title,
                                    style: theme.titleMedium?.copyWith(
                                        fontSize: 18,
                                        height: 1.35,
                                        fontWeight: FontWeight.w700)),
                                if (content.listDescription
                                    case final description?) ...[
                                  const SizedBox(height: 6),
                                  Text(description,
                                      style: theme.bodyMedium?.copyWith(
                                          color: context.colors.light)),
                                ],
                                if (content.listPosters.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (var i = 0;
                                            i < content.listPosters.length;
                                            i++) ...[
                                          if (i > 0) const SizedBox(width: 6),
                                          Expanded(
                                              child: AspectRatio(
                                                  aspectRatio: 2 / 3,
                                                  child: _Artwork(
                                                      path: content
                                                          .listPosters[i]))),
                                        ],
                                      ]),
                                ],
                              ] else
                                LayoutBuilder(builder: (context, box) {
                                  final updateWithoutArt = content.kind ==
                                          HomeActivityKind.update &&
                                      item.mediaPosterPath?.trim().isNotEmpty !=
                                          true;
                                  final width = updateWithoutArt ? 40.0 : 72.0;
                                  final art = SizedBox(
                                      key:
                                          ValueKey('home-story-art-${item.id}'),
                                      width: width,
                                      height: updateWithoutArt
                                          ? width
                                          : width * 1.5,
                                      child: _Artwork(
                                          path: item.mediaPosterPath,
                                          fallback: content.isPerson
                                              ? Icons.person_outline
                                              : content.kind ==
                                                      HomeActivityKind.update
                                                  ? Icons.notifications_none
                                                  : content.isShow
                                                      ? Icons.tv_outlined
                                                      : Icons
                                                          .local_movies_outlined));
                                  final stack = box.maxWidth /
                                          MediaQuery.textScalerOf(context)
                                              .scale(1) <
                                      300;
                                  return stack
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                              actor,
                                              const SizedBox(height: 8),
                                              Row(
                                                  key: ValueKey(
                                                      'home-story-media-${item.id}'),
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(child: summary),
                                                    const SizedBox(width: 12),
                                                    art,
                                                  ]),
                                            ])
                                      : Row(
                                          key: ValueKey(
                                              'home-story-media-${item.id}'),
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                              Expanded(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .stretch,
                                                      children: [
                                                    actor,
                                                    const SizedBox(height: 6),
                                                    summary,
                                                  ])),
                                              const SizedBox(width: 12),
                                              art,
                                            ]);
                                }),
                              if (content.kind == HomeActivityKind.review) ...[
                                SizedBox(height: compact ? 4 : 16),
                                Column(
                                    key: ValueKey(
                                        'home-story-review-${item.id}'),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (content.hasSpoilers)
                                        Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                  Icons.visibility_off_outlined,
                                                  size: 18,
                                                  color: context.colors.light),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                  child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                    Text('Contains spoilers',
                                                        style: theme.bodyMedium
                                                            ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700)),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                        'Open the review when you’re ready.',
                                                        style: theme.bodySmall
                                                            ?.copyWith(
                                                                color: context
                                                                    .colors
                                                                    .light)),
                                                  ])),
                                            ])
                                      else ...[
                                        if (content.reviewTitle
                                            case final title?
                                            when !compact ||
                                                title != 'Untitled review')
                                          Text(title,
                                              style: theme.bodyMedium?.copyWith(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800)),
                                        if (content.reviewExcerpt
                                            case final excerpt?) ...[
                                          const SizedBox(height: 5),
                                          Text(excerpt,
                                              key: ValueKey(
                                                  'home-story-review-body-${item.id}'),
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.bodyMedium),
                                        ],
                                      ],
                                    ]),
                              ],
                            ],
                          ),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            const SizedBox(height: 8),
                            _StoryActions(
                                key: ValueKey('home-story-actions-${item.id}'),
                                reactions: reactionControls,
                                comments: commentAction,
                                open: openAction),
                          ]),
                        ])))));
  }

  String _watchDetail() {
    final date = DateTime.tryParse(item.watchedAt ?? '');
    return [
      date == null
          ? 'Watch date not recorded'
          : DateFormat('d MMM y').format(date.toLocal()),
      if (item.watchCount != null && item.watchCount! > 1)
        'Watch ${item.watchCount}'
    ].join(' · ');
  }
}

/// Keep reactions and the content action in one row at every text size.
/// A long reaction/comment strip scrolls without displacing the trailing link.
class _StoryActions extends StatelessWidget {
  const _StoryActions(
      {super.key, this.reactions, this.comments, required this.open});
  final Widget? reactions, comments;
  final Widget open;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final left = <Widget>[
          if (reactions != null) reactions!,
          if (comments != null) comments!,
        ];
        if (left.isEmpty) {
          return Align(alignment: AlignmentDirectional.centerEnd, child: open);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
              child: SingleChildScrollView(
                  key: const ValueKey('home-story-reaction-strip'),
                  scrollDirection: Axis.horizontal,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < left.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      left[i],
                    ]
                  ]))),
          const SizedBox(width: 12),
          // Preserve a complete 44px picker and the gap, even when the content
          // action wraps at larger text sizes. It stays on the same row.
          ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth - 56),
              child: open),
        ]);
      });
}

class _StoryScore extends StatelessWidget {
  const _StoryScore({required this.value, this.compact = false});
  final bool compact;
  final double value;
  @override
  Widget build(BuildContext context) {
    final label = value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
    return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.star_rounded, size: 18, color: context.colors.warning),
          const SizedBox(width: 5),
          Flexible(
              child: Text.rich(
                  TextSpan(
                      text: label,
                      style: TextStyle(
                          fontSize: compact ? 16 : 22,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: context.colors.warning),
                      children: [
                        TextSpan(
                            text: '/10',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                color: context.colors.light)),
                      ]),
                  semanticsLabel: '$label out of 10')),
        ]);
  }
}

class _StateLine extends StatelessWidget {
  const _StateLine({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 16, color: context.colors.primaryText),
        const SizedBox(width: 7),
        Expanded(
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.colors.light))),
      ]);
}

class _OpenButton extends StatelessWidget {
  const _OpenButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 44),
          foregroundColor: context.colors.primaryText),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.arrow_forward, size: 17),
      label: Text(label));
}

class _CommentsButton extends StatelessWidget {
  const _CommentsButton(
      {required this.count, required this.onPressed, required this.compact});
  final bool compact;
  final int count;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final label = '$count ${count == 1 ? 'comment' : 'comments'}';
    final button = TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
            foregroundColor: context.colors.light),
        icon: const Icon(Icons.mode_comment_outlined, size: 17),
        label: Text(compact ? '$count' : label, semanticsLabel: label));
    return compact
        ? Tooltip(message: label, excludeFromSemantics: true, child: button)
        : button;
  }
}

class _Artwork extends StatelessWidget {
  const _Artwork({this.path, this.fallback = Icons.local_movies_outlined});
  final String? path;
  final IconData fallback;
  @override
  Widget build(BuildContext context) {
    final source = path?.trim();
    final empty = ColoredBox(
        color: context.colors.surface,
        child: Center(child: Icon(fallback, color: context.colors.medium)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: source == null || source.isEmpty
            ? empty
            : CachedNetworkImage(
                imageUrl: source.startsWith('http')
                    ? source
                    : 'https://image.tmdb.org/t/p/w185$source',
                fit: BoxFit.contain,
                placeholder: (_, __) => empty,
                errorWidget: (_, __, ___) => empty));
  }
}
