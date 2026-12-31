import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../../models/chat_share_media.dart';

class ShareDestinationPicker extends StatelessWidget {
  const ShareDestinationPicker({super.key, required this.media});
  final ChatShareMedia media;

  @override
  Widget build(BuildContext context) {
    final blue = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF5599FF)
        : const Color(0xFF16658C);
    Widget row(String destination, IconData icon, String title, String subtitle,
            Color color) =>
        InkWell(
          onTap: () => Navigator.pop(context, destination),
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: color, size: 24)),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: context.colors.white)),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              color: context.colors.light)),
                    ])),
                const SizedBox(width: 8),
                Icon(
                    destination == 'external'
                        ? Icons.open_in_new_rounded
                        : Icons.chevron_right_rounded,
                    color: color,
                    size: 22),
              ])),
        );
    return Padding(
        padding: EdgeInsets.fromLTRB(
            16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: context.colors.medium,
                    borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 8),
            Row(children: [
              const SizedBox(width: 48),
              Expanded(
                  child: Text(
                      media.isShow ? 'Share this show' : 'Share this film',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700))),
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                      width: 64,
                      height: 96,
                      child: media.posterPath?.isNotEmpty == true
                          ? CachedNetworkImage(
                              imageUrl:
                                  'https://image.tmdb.org/t/p/w342${media.posterPath}',
                              fit: BoxFit.contain,
                              errorWidget: (_, __, ___) =>
                                  const Icon(Icons.image_outlined))
                          : const Icon(Icons.image_outlined))),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(media.title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(media.isShow ? 'TV show' : 'Film',
                        style: TextStyle(
                            fontSize: 12, color: context.colors.light)),
                  ])),
            ]),
            const SizedBox(height: 16),
            Divider(height: 1, color: context.colors.tabBarBorder),
            const SizedBox(height: 12),
            Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                    color: context.colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  row(
                      'recommend',
                      Icons.send_outlined,
                      'Recommend to a Close Friend',
                      'Choose a Close Friend or invite someone',
                      context.colors.primaryText),
                  Divider(
                      height: 1,
                      indent: 14,
                      endIndent: 14,
                      color: context.colors.tabBarBorder),
                  row(
                      'friend',
                      Icons.person_outline_rounded,
                      'Send to a friend',
                      'Share directly on Flixie',
                      context.colors.primaryText),
                  Divider(
                      height: 1,
                      indent: 14,
                      endIndent: 14,
                      color: context.colors.tabBarBorder),
                  row(
                      'group',
                      Icons.groups_2_outlined,
                      'Send to a group',
                      'Start a conversation in your group',
                      context.colors.primaryText),
                  Divider(
                      height: 1,
                      indent: 14,
                      endIndent: 14,
                      color: context.colors.tabBarBorder),
                  row('external', Icons.ios_share_rounded, 'Share a link',
                      'Messages, WhatsApp and other apps', blue),
                ])),
          ],
        ));
  }
}
