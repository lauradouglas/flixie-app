import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/person.dart';
import '../../../models/search_history_entry.dart';
import 'search_artwork.dart';
import 'search_content.dart';

class SearchPersonTile extends StatelessWidget {
  const SearchPersonTile(
      {super.key,
      required this.person,
      required this.query,
      this.onTap,
      this.featured = false});
  final Person person;
  final String query;
  final VoidCallback? onTap;
  final bool featured;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(children: [
            SearchArtwork(
                path: person.profileImgUrl,
                width: featured ? 72 : 60,
                kind: 'person'),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  SearchHighlightedText(
                      text: person.name,
                      query: featured ? '' : query,
                      baseStyle: TextStyle(
                          color: context.colors.white,
                          fontSize: featured ? 19 : 17,
                          letterSpacing: -.4,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(searchPersonRole(person.department),
                      style: TextStyle(
                          color: context.colors.light, fontSize: 13.5)),
                  if (featured) ...[
                    const SizedBox(height: 6),
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('View profile',
                              style: TextStyle(
                                  color: context.colors.primaryText,
                                  fontWeight: FontWeight.w700)),
                          Icon(Icons.chevron_right_rounded,
                              color: context.colors.primaryText, size: 18),
                        ])
                  ],
                ])),
            if (!featured)
              Icon(Icons.chevron_right_rounded,
                  color: context.colors.primaryText),
          ])));
}
