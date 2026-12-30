import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/favorite_movie.dart';

/// Never turn a portrait poster into a header, or read a hidden favourite.
String? profileCover(List<FavoriteMovie>? films,
    {String? creator, bool visible = true}) {
  if (!visible) return null;
  if (creator != null && creator.trim().isNotEmpty) return creator;
  final active = (films ?? const <FavoriteMovie>[])
      .where((f) => f.removed != true)
      .toList()
    ..sort((a, b) {
      final order = (a.rank ?? 999).compareTo(b.rank ?? 999);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
  final film = active.firstOrNull?.movie;
  final path = film?['backdropUrl'] ?? film?['backdropPath'];
  if (path is! String || path.trim().isEmpty || path == film?['posterPath']) {
    return null;
  }
  if (path.startsWith('https://')) return path;
  return path.startsWith('/') ? 'https://image.tmdb.org/t/p/w780$path' : null;
}

class ProfileCover extends StatelessWidget {
  const ProfileCover(
      {super.key,
      required this.image,
      required this.top,
      required this.child,
      required this.inset});
  final String? image;
  final Widget top, child;
  final double inset;
  @override
  Widget build(BuildContext context) {
    final ground = context.colors.background;
    return LayoutBuilder(builder: (context, box) {
      final gap =
          image == null ? 10.0 : (box.maxWidth * .165).clamp(52.0, 132.0);
      return Stack(children: [
        if (image != null)
          Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: inset + 56 + gap + 90,
              child: Stack(fit: StackFit.expand, children: [
                CachedNetworkImage(
                    key: ValueKey(image),
                    imageUrl: image!,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.26),
                    errorWidget: (_, __, ___) => const SizedBox.shrink()),
                DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [
                      0,
                      .38,
                      .6,
                      .87,
                      1
                    ],
                            colors: [
                      Colors.black54,
                      Colors.transparent,
                      ground.withValues(alpha: .4),
                      ground.withValues(alpha: .96),
                      ground
                    ])))
              ])),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: inset + 56, child: top),
          SizedBox(height: gap),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18), child: child)
        ])
      ]);
    });
  }
}
