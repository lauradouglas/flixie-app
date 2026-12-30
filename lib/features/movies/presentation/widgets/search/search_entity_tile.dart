import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/search_result.dart';
import 'search_artwork.dart';

class SearchEntityTile extends StatelessWidget {
  const SearchEntityTile({super.key, required this.result, this.onTap});
  final SearchEntityResult result;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final studio = result.type == SearchEntityType.company;
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              SearchArtwork(
                  path: result.posterPath ?? result.logoPath,
                  kind: result.type.name,
                  width: 58),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(result.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(
                        [
                          studio ? 'Studio' : 'Collection',
                          if (studio &&
                              result.originCountry?.isNotEmpty == true)
                            result.originCountry!
                        ].join(' · '),
                        style: TextStyle(
                            color: context.colors.light, fontSize: 13)),
                    if (result.overview?.isNotEmpty == true) ...[
                      const SizedBox(height: 6),
                      Text(result.overview!,
                          style: TextStyle(
                              color: context.colors.light,
                              fontSize: 12,
                              height: 1.5),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ])),
              Icon(studio ? Icons.search : Icons.chevron_right_rounded,
                  color: context.colors.primaryText),
            ])));
  }
}
