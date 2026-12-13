import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class ExternalLinksSection extends StatelessWidget {
  const ExternalLinksSection({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final hasImdb = movie.imdbId != null && movie.imdbId!.isNotEmpty;
    final hasHomepage = movie.homepage != null && movie.homepage!.isNotEmpty;
    final hasInstagram =
        movie.instagramId != null && movie.instagramId!.isNotEmpty;
    final hasTwitter = movie.twitterId != null && movie.twitterId!.isNotEmpty;

    if (!hasImdb && !hasHomepage && !hasInstagram && !hasTwitter) {
      return const SizedBox.shrink();
    }

    Future<void> launch(String url) async {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }

    Widget link(Widget icon, String label, String url) => InkWell(
        onTap: () => launch(url),
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              SizedBox(width: 32, height: 28, child: Center(child: icon)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: context.colors.white))),
              const SizedBox(width: 12),
              Icon(Icons.open_in_new_rounded,
                  size: 18, color: context.colors.primaryText),
            ])));
    final links = <Widget>[
      if (hasImdb)
        link(
            Container(
                width: 32,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFFF5C518),
                    borderRadius: BorderRadius.circular(4)),
                child: const Text('IMDb',
                    style: TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.w900))),
            'View on IMDb',
            'https://www.imdb.com/title/${movie.imdbId}'),
      if (hasHomepage)
        link(Icon(Icons.language, color: context.colors.primaryText, size: 22),
            'Official website', movie.homepage!),
      if (hasInstagram)
        link(
            Icon(Icons.camera_alt_outlined,
                color: context.colors.primaryText, size: 22),
            'Instagram',
            'https://www.instagram.com/${movie.instagramId}'),
      if (hasTwitter)
        link(
            Icon(Icons.alternate_email,
                color: context.colors.primaryText, size: 22),
            'Twitter',
            'https://twitter.com/${movie.twitterId}'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('External Links',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: context.colors.white)),
      const SizedBox(height: 12),
      Material(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < links.length; i++) ...[
              if (i > 0)
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child:
                        Divider(height: 1, color: context.colors.tabBarBorder)),
              links[i],
            ],
          ])),
    ]);
  }
}
