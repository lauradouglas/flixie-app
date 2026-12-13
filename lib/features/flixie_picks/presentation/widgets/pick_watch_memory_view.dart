import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/color_utils.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../models/pick_reader_details.dart';

class PickWatchMemoryView extends StatelessWidget {
  const PickWatchMemoryView({super.key, required this.watch});
  final PickWatchMemory watch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme, colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: 14, bottom: 4),
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
          border: BorderDirectional(
              start: BorderSide(
                  width: 2, color: colors.primaryText.withValues(alpha: .55)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Your latest diary entry', style: theme.labelLarge),
              Text(
                  watch.date == null
                      ? 'No date'
                      : MaterialLocalizations.of(context)
                          .formatShortDate(watch.date!),
                  style: theme.labelMedium),
              if (watch.cinema) Text('At the cinema', style: theme.labelMedium),
            ]),
        if (watch.companions.isNotEmpty || watch.externalName.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                  spacing: 9,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Watched with', style: theme.labelMedium),
                    for (final friend in watch.companions)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        ProfileAvatarView(
                            avatar: friend.avatar,
                            profileBadges: friend.profileBadges,
                            fallbackText: friend.initials?.isNotEmpty == true
                                ? friend.initials!
                                : friend.username.characters.take(1).toString(),
                            fallbackColor:
                                avatarColorFromIconColor(friend.iconColor),
                            contentSize: 22),
                        const SizedBox(width: 5),
                        Flexible(
                            child:
                                Text(friend.username, style: theme.labelLarge)),
                      ]),
                    if (watch.externalName.isNotEmpty)
                      Text(watch.externalName, style: theme.labelLarge),
                  ])),
        if (watch.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 7),
          Text.rich(
              TextSpan(children: [
                WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(Icons.lock_outline,
                        size: 14, color: colors.light)),
                const TextSpan(text: ' Private note'),
              ]),
              style: theme.labelMedium),
          Text(watch.notes,
              style: theme.bodyMedium
                  ?.copyWith(color: colors.light, fontSize: 13)),
        ],
      ]),
    );
  }
}
