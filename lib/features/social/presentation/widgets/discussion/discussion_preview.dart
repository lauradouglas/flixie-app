import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flutter/material.dart';

import 'community_poll_preview.dart';
import 'discussion_labels.dart';

/// Opening the preview never grants permission to reveal a spoiler or cast a vote.
class DiscussionPreview extends StatelessWidget {
  const DiscussionPreview(
      {super.key,
      required this.row,
      required this.joined,
      required this.onOpen,
      required this.divider});
  final Map<String, dynamic> row;
  final bool joined;
  final VoidCallback onOpen;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final poll = row['spoiler'] == 'none' ? row['poll'] as Map? : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (poll != null)
        CommunityPollPreview(
            poll: Map<String, dynamic>.from(poll),
            joined: joined,
            question: row['title'],
            onOpen: onOpen)
      else
        InkWell(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(10),
            child: _post(context)),
      const SizedBox(height: 6),
      _footer(context),
      if (divider)
        Divider(thickness: .5, height: 24, color: context.colors.tabBarBorder)
      else
        const SizedBox(height: 12),
    ]);
  }

  Widget _post(BuildContext context) {
    final media = row['movie'] ?? row['show'];
    final path = media?['posterPath'] as String?;
    final safe = row['spoiler'] == 'none';
    final ink =
        safe ? context.colors.secondaryTint : context.colors.tertiaryTint;
    final copy =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (media != null)
              Text(media['title'],
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.colors.light)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                  safe
                      ? Icons.verified_user_outlined
                      : Icons.visibility_off_outlined,
                  size: 15,
                  color: ink),
              const SizedBox(width: 5),
              Flexible(
                  child: Text(discussionBoundary(row),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ink))),
            ]),
          ]),
      const SizedBox(height: 6),
      Text(safe ? row['title'] : 'Spoiler discussion',
          style: TextStyle(
              fontSize: 18,
              height: 1.3,
              fontWeight: FontWeight.w800,
              color: context.colors.white)),
      if (safe && row['body'] != null) ...[
        const SizedBox(height: 6),
        _excerpt(context, row['body']),
      ],
    ]);
    if (path == null || path.isEmpty) return copy;
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 20) {
        return copy;
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ExcludeSemantics(
            child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: CachedNetworkImage(
                    width: 78,
                    height: 117,
                    fit: BoxFit.contain,
                    imageUrl: path.startsWith('http')
                        ? path
                        : 'https://image.tmdb.org/t/p/w185$path',
                    errorWidget: (_, __, ___) => ColoredBox(
                        color: context.colors.surface,
                        child: const Icon(Icons.movie_outlined))))),
        const SizedBox(width: 14),
        Expanded(child: copy),
      ]);
    });
  }

  Widget _excerpt(BuildContext context, String body) {
    final text = body.trim().replaceAll(RegExp(r'\s+'), ' ');
    final style =
        TextStyle(fontSize: 14, height: 1.5, color: context.colors.light);
    final start = text.characters.take(160).toString();
    if (start == text) return Text(text, style: style);
    final boundary = start.lastIndexOf(' ');
    return Text.rich(TextSpan(style: style, children: [
      TextSpan(text: boundary > 100 ? start.substring(0, boundary) : start),
      TextSpan(
          text: '  Read more',
          style: TextStyle(
              fontWeight: FontWeight.w700, color: context.colors.primaryText))
    ]));
  }

  Widget _footer(BuildContext context) {
    final user =
        FriendshipUser.fromJson(Map<String, dynamic>.from(row['user']));
    final created = DateTime.tryParse(row['createdAt']?.toString() ?? '');
    final display = user.firstName?.trim();
    final name = display == null || display.isEmpty ? user.username : display;
    final count = row['replyCount'] ?? 0;
    final unread = (row['unreadReplyCount'] as num?) ?? 0;
    final author = Row(mainAxisSize: MainAxisSize.min, children: [
      Padding(
          padding: const EdgeInsets.all(3),
          child: ProfileAvatarView(
              avatar: user.avatar,
              profileBadges: user.profileBadges,
              contentSize: 26,
              fallbackColor: context.colors.primary,
              fallbackText: user.username.isEmpty ? '?' : user.username[0])),
      const SizedBox(width: 6),
      Flexible(
          child: Text(
              created == null
                  ? name
                  : '$name · ${communityRelativeTime(created)}',
              style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: context.colors.light,
                  fontWeight: FontWeight.w600))),
    ]);
    final replies = TextButton.icon(
        onPressed: onOpen,
        style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            foregroundColor: context.colors.primaryText),
        icon: const Icon(Icons.chat_bubble_outline, size: 17),
        label: Text(
            '$count ${count == 1 ? 'reply' : 'replies'}${unread > 0 ? ' · $unread new' : ''}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)));
    return Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [author, replies]);
  }
}
