import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';

Future<T?> pairSheet<T>(BuildContext context, String owner, Widget child) =>
    showFlixiePromptSheet<T>(
        context: context,
        maxWidth: 550,
        maxHeightFraction: .88,
        builder: (_) => AccountPromptGuard(owner: owner, child: child));

Future<bool?> confirmWatchlistMatching(
        BuildContext context, String owner, String name, bool enabled) =>
    pairSheet<bool>(context, owner, Builder(builder: (sheet) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PairHeading('Matching Watchlists'),
        Text(
            'When matching is on for you and $name, you’ll see titles you both saved and when one of you has watched something on the other’s list.'),
        const SizedBox(height: 12),
        const Text(
            'Your other titles, ratings and diary notes stay private. Turning this off keeps your agreed titles and shared history.'),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => Navigator.pop(sheet, true),
            child: Text(enabled ? 'Stop sharing matches' : 'Share matches')),
        TextButton(
            onPressed: () => Navigator.pop(sheet), child: const Text('Cancel'))
      ]);
    }));

void pairNotice(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: error ? FlixieToastType.error : FlixieToastType.info,
      content: Text(message)));
}

class PairHeading extends StatelessWidget {
  const PairHeading(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child:
                Text(title, style: Theme.of(context).textTheme.headlineSmall)),
        IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            tooltip: 'Close')
      ]);
}

class PairAvatars extends StatelessWidget {
  const PairAvatars(this.friend, {super.key, this.size = 42});
  final FriendshipUser friend;
  final double size;
  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthProvider>().dbUser!;
    return SizedBox(
        width: size * 1.78,
        height: size,
        child: Stack(children: [
          FriendAvatar(
              FriendshipUser(
                  id: me.id,
                  username: me.username,
                  firstName: me.firstName,
                  avatar: me.avatar,
                  profileBadges: me.profileBadges),
              size: size),
          Positioned(right: 0, child: FriendAvatar(friend, size: size))
        ]));
  }
}

class PairPoster extends StatelessWidget {
  const PairPoster(this.media,
      {super.key, this.width = 68, this.fadeIn = true});
  final MovieShort media;
  final double width;
  final bool fadeIn;
  static String imageUrl(String path) =>
      path.startsWith('http') ? path : 'https://image.tmdb.org/t/p/w342$path';
  @override
  Widget build(BuildContext context) {
    final path = media.poster;
    final fallback = ColoredBox(
        color: context.colors.surfaceElevated,
        child: Center(
            child: Icon(media.isShow ? Icons.tv : Icons.movie_outlined)));
    return ClipRRect(
        borderRadius: BorderRadius.circular(width < 60 ? 5 : 9),
        child: SizedBox(
            width: width,
            height: width * 1.5,
            child: path == null || path.isEmpty
                ? fallback
                : CachedNetworkImage(
                    imageUrl: imageUrl(path),
                    fadeInDuration: fadeIn
                        ? const Duration(milliseconds: 500)
                        : Duration.zero,
                    fadeOutDuration: fadeIn
                        ? const Duration(milliseconds: 1000)
                        : Duration.zero,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => fallback)));
  }
}

class PairMediaRow extends StatelessWidget {
  const PairMediaRow(this.media,
      {super.key, this.subtitle, this.onTap, this.width = 64});
  final MovieShort media;
  final String? subtitle;
  final VoidCallback? onTap;
  final double width;
  @override
  Widget build(BuildContext context) {
    final year = DateTime.tryParse(media.releaseDate ?? '')?.year;
    final line = Row(children: [
      PairPoster(media, width: width),
      const SizedBox(width: 14),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(media.name, style: Theme.of(context).textTheme.titleMedium),
        Text(
            [media.isShow ? 'TV show' : 'Film', if (year != null) '$year']
                .join(' · '),
            style: TextStyle(fontSize: 13, color: context.colors.light)),
        if (subtitle != null)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(subtitle!,
                  style: TextStyle(
                      color: context.colors.primaryText,
                      fontWeight: FontWeight.w700)))
      ])),
      if (onTap != null) const Icon(Icons.chevron_right)
    ]);
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10), child: line));
  }
}
