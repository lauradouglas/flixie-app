import 'package:flixie_app/app/router/flixie_tablet_navigation.dart'
    show flixieTabletNavigationBreakpoint;
import 'package:flixie_app/features/pip/presentation/widgets/pip_companion.dart';
import '../models/home_watch_plan_state.dart';
import 'home_tablet_layout.dart';
import 'package:flutter/material.dart';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/profile_avatar.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';

String greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 18) return 'Good afternoon';
  return 'Good evening';
}

class GreetingHeader extends StatelessWidget {
  const GreetingHeader({
    super.key,
    this.name,
    this.avatar,
    this.profileBadges = const [],
    this.requestCount = 0,
    required this.onSearch,
    required this.onWatchlist,
    required this.onInvite,
    required this.onRequests,
    this.featureCard,
    this.showShortcuts = true,
  });

  final String? name;
  final ProfileAvatar? avatar;
  final List<String> profileBadges;
  final int requestCount;
  final VoidCallback onSearch;
  final VoidCallback onWatchlist;
  final VoidCallback onInvite;
  final VoidCallback onRequests;
  final Widget? featureCard;
  final bool showShortcuts;

  @override
  Widget build(BuildContext context) {
    final compact = HomeTabletLayout.active(context);
    final label = name != null
        ? '${greeting()}, $name \u{1F44B}'
        : '${greeting()} \u{1F44B}';
    final initial = (name != null && name!.trim().isNotEmpty)
        ? name!.trim().substring(0, 1).toUpperCase()
        : 'F';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatarView(
                avatar: avatar,
                fallbackText: initial,
                fallbackColor: context.colors.surfaceElevated,
                size: compact ? 32 : 38,
                profileBadges: profileBadges,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: context.colors.white,
                    fontSize: compact ? 14 : 16,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ],
          ),
          if (featureCard != null) ...[
            const SizedBox(height: 12),
            featureCard!,
          ],
          if (showShortcuts) SizedBox(height: compact ? 4 : 10),
          if (showShortcuts)
            LayoutBuilder(builder: (context, constraints) {
              final largeText = MediaQuery.textScalerOf(context).scale(12) > 15;
              final columns = constraints.maxWidth < 360 || largeText ? 2 : 4;
              final width =
                  (constraints.maxWidth - 8 * (columns - 1)) / columns;
              final actions = [
                _ActionButton(
                    icon: Icons.search_rounded,
                    label: 'Search',
                    onTap: onSearch),
                _ActionButton(
                    icon: Icons.bookmark_rounded,
                    label: 'Watchlist',
                    onTap: onWatchlist),
                _ActionButton(
                    icon: Icons.group_add_rounded,
                    label: 'Invite friends',
                    onTap: onInvite),
                _ActionButton(
                    icon: Icons.local_activity_rounded,
                    label: 'Plans',
                    onTap: onRequests,
                    badgeCount: requestCount),
              ];
              // Reserve the tallest wrapped label for every shortcut.
              // Text scaling remains enabled; none of the labels are clipped.
              var height = 64.0;
              for (final action in actions) {
                final painter = TextPainter(
                  text: TextSpan(
                      text: action.label,
                      style: DefaultTextStyle.of(context).style.merge(
                          const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700))),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout(maxWidth: width - 12);
                final measured = 46 + painter.height;
                if (measured > height) height = measured;
                painter.dispose();
              }
              return Wrap(spacing: 8, runSpacing: 8, children: [
                for (final action in actions)
                  SizedBox(
                      width: width,
                      height: height.ceilToDouble(),
                      child: action)
              ]);
            }),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: badgeCount > 0
          ? '$label, $badgeCount plans need your attention'
          : label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Badge(
                  isLabelVisible: badgeCount > 0,
                  label: Text(badgeCount > 99 ? '99+' : '$badgeCount'),
                  backgroundColor: FlixieColors.notificationBadge,
                  textColor: FlixieColors.onNotificationBadge,
                  child: Icon(icon, color: FlixieColors.primary, size: 20),
                ),
                const SizedBox(height: 6),
                Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: context.colors.light,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A plan is only announced as today's outing after scheduling is complete.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting(
      {super.key,
      this.name,
      required this.viewerId,
      required this.today,
      required this.attention,
      required this.onPlans,
      required this.newViewer});
  final String? name;
  final String viewerId;
  final HomeWatchPlanState? today;
  final int attention;
  final VoidCallback onPlans;
  final bool newViewer;

  String _planLabel(BuildContext context, HomeWatchPlanState state) {
    final plan = state.plan;
    final time = plan.scheduledFor!.toLocal();
    final day =
        !plan.scheduledDateOnly && time.hour >= 18 ? 'Tonight' : 'Today';
    final at = plan.scheduledDateOnly
        ? ''
        : ', ${TimeOfDay.fromDateTime(time).format(context)}';
    final company =
        plan.groupName?.trim() ?? plan.otherUser(viewerId)?.username.trim();
    return '$day$at · ${state.title}${company == null || company.isEmpty ? '' : ' with $company'}';
  }

  @override
  Widget build(BuildContext context) {
    final link = today != null || attention > 0;
    final title = newViewer && !link ? 'Welcome' : greeting();
    final detail = today != null
        ? _planLabel(context, today!)
        : attention > 0
            ? '$attention ${attention == 1 ? 'plan needs' : 'plans need'} your attention'
            : newViewer
                ? 'What would you like to watch first?'
                : 'What are you in the mood for?';
    final subtitle = Text(detail,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            height: 1.4,
            color: context.colors.light,
            fontWeight: FontWeight.w600));
    final inset = HomeTabletLayout.active(context) ? 0.0 : 20.0;
    return Padding(
        padding: EdgeInsets.fromLTRB(inset, 10, inset, 16),
        child: Row(children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Semantics(
                    header: true,
                    child: Text(
                        name?.isNotEmpty == true ? '$title, $name' : title,
                        style: TextStyle(
                            color: context.colors.textPrimary,
                            fontSize: 25,
                            height: 1.18,
                            letterSpacing: -.75,
                            fontWeight: FontWeight.w800))),
                if (link)
                  Semantics(
                      button: true,
                      child: InkWell(
                          onTap: onPlans,
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.calendar_month_outlined,
                                        size: 16,
                                        color: context.colors.primaryText),
                                    const SizedBox(width: 6),
                                    Flexible(child: subtitle),
                                    Icon(Icons.chevron_right,
                                        size: 17,
                                        color: context.colors.primaryText)
                                  ]))))
                else ...[const SizedBox(height: 6), subtitle]
              ])),
          // Wide tablets already have an interactive Pip in the navigation rail.
          if (MediaQuery.sizeOf(context).width <
              flixieTabletNavigationBreakpoint) ...[
            const SizedBox(width: 8),
            PipHeaderCompanion(
                size: MediaQuery.sizeOf(context).width < 360 ? 48 : 62),
          ],
        ]));
  }
}
