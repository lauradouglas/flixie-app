import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../utils/watch_plan_formatters.dart';
import '../../../models/unified_watch_plan.dart';

/// Separators belong between rows. The last item never draws a trailing rule.
class PlanSummaryRows extends StatelessWidget {
  const PlanSummaryRows({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, color: context.colors.tabBarBorder),
          children[i],
        ]
      ]);
}

class PlanSummaryRow extends StatelessWidget {
  const PlanSummaryRow(
      {super.key,
      required this.icon,
      required this.title,
      this.subtitle,
      this.leading,
      this.compact = false,
      this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool compact;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap,
      child: Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 9 : 18),
          child: Row(children: [
            leading ?? Icon(icon, color: context.colors.primaryText, size: 24),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light))
                  ],
                ])),
            if (onTap != null) ...[
              const SizedBox(width: 10),
              Icon(Icons.chevron_right, color: context.colors.medium, size: 20)
            ],
          ])));
}

class PlanAvatar extends StatelessWidget {
  const PlanAvatar({super.key, required this.user, this.size = 40});
  final WatchRequestUser user;
  final double size;
  @override
  Widget build(BuildContext context) => ProfileAvatarView(
      avatar: user.avatar,
      profileBadges: user.profileBadges,
      fallbackText: user.displayName.isEmpty ? '?' : user.displayName[0],
      fallbackColor: FlixieColors.primary,
      size: size);
}

String planScheduleLabel(PlanSchedule? schedule) => schedule == null
    ? 'Date to decide'
    : formatWatchPlanDateTime(schedule.at, dateOnly: schedule.dateOnly);
String planActualWatchLabel(BuildContext context, PlanActualWatch actual) => actual
            .watchedAt ==
        null
    ? 'Watched · date unsure'
    : 'Watched on ${MaterialLocalizations.of(context).formatMediumDate(actual.watchedAt!.toLocal())}';
String planPlaceLabel(
        PlanPlace place, Iterable<WatchRequestUser> people, String viewer) =>
    switch (place.kind) {
      'cinema' => place.venue.isEmpty ? 'At the cinema' : place.venue,
      'home' => place.hostId == viewer
          ? 'At your home'
          : 'At ${people.where((p) => p.id == place.hostId).firstOrNull?.displayName ?? 'the host'}’s home',
      'separately' => 'Watching separately',
      _ => 'Place to decide',
    };
