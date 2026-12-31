import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../../data/genre_community_service.dart';
import 'community_identity.dart';
import 'community_pip.dart';

/// Quick access to the joined catalogue. The Joined filter always shows all of it.
class CommunityShortcuts extends StatelessWidget {
  const CommunityShortcuts(
      {super.key, required this.joined, required this.onOpen});
  final List<GenreCommunity> joined;
  final ValueChanged<GenreCommunity> onOpen;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    return LayoutBuilder(builder: (context, constraints) {
      final capacity =
          (constraints.maxWidth / (72 * scale)).floor().clamp(1, 4);
      final columns = capacity == 3 && joined.length >= 4 ? 2 : capacity;
      final width = (constraints.maxWidth / columns).clamp(0.0, 120.0 * scale);
      final size = width.clamp(48.0, 76.0);
      // Reserve space for two lines so joining the first community doesn't
      // move the directory or its Undo action away from the user.
      final rowHeight = size + 6 + 36 * scale;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(joined.isEmpty ? 'Find your film people.' : 'Your communities',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: rowHeight),
          child: joined.isEmpty
              ? Row(children: [
                  CommunityPip(id: 10751, size: size),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(
                          'Join a community below to keep it here and take part in discussions.',
                          style: TextStyle(color: context.colors.light))),
                ])
              : Wrap(runSpacing: 12, children: [
                  for (final community in joined.take(4))
                    SizedBox(
                        width: width,
                        child: InkWell(
                          key: ValueKey('community-shortcut:${community.id}'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onOpen(community),
                          child: Column(children: [
                            if (CommunityPip.assetFor(community.id) != null)
                              CommunityPip(id: community.id, size: size)
                            else
                              SizedBox.square(
                                  dimension: size,
                                  child: Center(
                                      child: CommunityIcon(
                                          id: community.id, size: 32))),
                            const SizedBox(height: 6),
                            Text(community.name,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700)),
                          ]),
                        ))
                ]),
        ),
      ]);
    });
  }
}
