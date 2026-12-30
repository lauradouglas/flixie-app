import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class SearchArtwork extends StatelessWidget {
  const SearchArtwork(
      {super.key, required this.path, required this.width, required this.kind});
  final String? path;
  final double width;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final photo = kind == 'person';
    final icon = switch (kind) {
      'person' => Icons.person_outline,
      'tv' => Icons.live_tv_rounded,
      'company' => Icons.business_outlined,
      'collection' => Icons.collections_bookmark_outlined,
      _ => Icons.movie_outlined,
    };
    final placeholder = ColoredBox(
        color: context.colors.surfaceElevated,
        child: Center(
            child:
                Icon(icon, color: context.colors.medium, size: width * .46)));
    final source = path?.trim() ?? '';
    return ClipRRect(
        borderRadius: BorderRadius.circular(photo
            ? width
            : width < 60
                ? 6
                : 9),
        child: SizedBox(
            width: width,
            height: photo || kind == 'company' ? width : width * 1.5,
            child: source.isEmpty
                ? placeholder
                : CachedNetworkImage(
                    imageUrl: source.startsWith('https://') ||
                            source.startsWith('http://')
                        ? source
                        : 'https://image.tmdb.org/t/p/w185$source',
                    fit: photo ? BoxFit.cover : BoxFit.contain,
                    alignment:
                        photo ? const Alignment(0, -.38) : Alignment.center,
                    memCacheWidth: 185,
                    placeholder: (_, __) => placeholder,
                    errorWidget: (_, __, ___) => placeholder,
                  )));
  }
}
