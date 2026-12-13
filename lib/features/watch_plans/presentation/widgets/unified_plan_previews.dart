import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'shared/plan_summary_rows.dart';

/// Home and group pages use the same account-owned snapshot as Social.
class UnifiedPlanPreviews extends StatefulWidget {
  const UnifiedPlanPreviews({super.key, this.groupId});
  final String? groupId;
  @override
  State<UnifiedPlanPreviews> createState() => _UnifiedPlanPreviewsState();
}

class _UnifiedPlanPreviewsState extends State<UnifiedPlanPreviews> {
  WatchRequestCache? cache;
  String? viewer;
  @override
  void initState() {
    super.initState();
    TabRefreshController.watchPlans.addListener(_refresh);
    TabRefreshController.social.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.watch<WatchRequestCache?>();
    final user = context.watch<AuthProvider?>()?.dbUser?.id;
    if (cache != next || user != viewer) {
      cache = next;
      viewer = user;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refresh();
      });
    }
  }

  void _refresh() {
    if (viewer != null && cache?.userId == viewer) {
      unawaited(cache!
          .refreshUnified(force: false)
          .catchError((Object _) => cache!.unified));
    }
  }

  @override
  void dispose() {
    TabRefreshController.watchPlans.removeListener(_refresh);
    TabRefreshController.social.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (viewer == null || cache?.userId != viewer) {
      return const SizedBox.shrink();
    }
    final plans = cache!.unified
        .where((p) =>
            !p.closed &&
            !p.complete &&
            p.person(viewer!)?.response != 'declined' &&
            (widget.groupId == null || p.groupId == widget.groupId))
        .take(widget.groupId == null ? 1 : 5)
        .toList();
    if (plans.isEmpty) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.groupId == null)
            Row(children: [
              Expanded(
                  child: Text('Watch plans',
                      style: Theme.of(context).textTheme.titleLarge)),
              TextButton(
                  onPressed: () => context.push('/plans'),
                  child: const Text('See all'))
            ]),
          for (final p in plans)
            Material(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: PlanAvatar(user: p.people.first.user),
                    title: Text(p.title),
                    subtitle: Text(
                        '${p.company(viewer!)} · ${p.needsReply(viewer!) ? 'Needs your reply' : p.sharedWatch != null ? planActualWatchLabel(context, p.sharedWatch!) : planScheduleLabel(p.displaySchedule)}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/plans/${p.id}'))),
        ]));
  }
}
