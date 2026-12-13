import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/core/utils/watch_plan_schedule.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import '../../models/watch_plan_preview.dart';
import '../controllers/watch_plan_preview_controller.dart';

class SocialWatchPlansEntry extends StatelessWidget {
  const SocialWatchPlansEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final viewer = context.select<AuthProvider, String?>((a) => a.dbUser?.id);
    final revision =
        context.select<AuthProvider, int>((a) => a.activityVersion);
    final cache = context.watch<WatchRequestCache?>();
    if (viewer == null) return const SizedBox.shrink();
    if (cache == null) return _PlanEntry(onAll: () => context.push('/plans'));
    return _CachedPlans(
        key: ValueKey((viewer, cache)),
        viewer: viewer,
        cache: cache,
        revision: revision);
  }
}

class _CachedPlans extends StatefulWidget {
  const _CachedPlans(
      {super.key,
      required this.viewer,
      required this.cache,
      required this.revision});
  final String viewer;
  final WatchRequestCache cache;
  final int revision;
  @override
  State<_CachedPlans> createState() => _CachedPlansState();
}

class _CachedPlansState extends State<_CachedPlans>
    with WidgetsBindingObserver {
  late final _data = WatchPlanPreviewController(widget.cache, widget.viewer);
  bool _active = false, _queued = false, _dirty = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TabRefreshController.watchPlans.addListener(_refresh);
    TabRefreshController.social.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_active) _queue();
    _active = active;
  }

  void _queue() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted || !_active) return;
      final force = _dirty;
      _dirty = false;
      unawaited(_data.load(force: force));
    });
  }

  void _refresh() {
    _dirty = true;
    if (_active) _queue();
  }

  @override
  void didUpdateWidget(covariant _CachedPlans oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _active) _queue();
  }

  Future<void> _open(String route) async {
    await context.push(route);
    if (mounted && _active) await _data.load(force: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TabRefreshController.watchPlans.removeListener(_refresh);
    TabRefreshController.social.removeListener(_refresh);
    _data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _data,
        builder: (_, __) => _PlanEntry(
          data: _data,
          onAll: () => _open('/plans'),
          onPlan: (plan) => _open(plan.route),
          onRetry: () => _data.load(force: true),
        ),
      );
}

class _PlanEntry extends StatelessWidget {
  const _PlanEntry({required this.onAll, this.data, this.onPlan, this.onRetry});
  final WatchPlanPreviewController? data;
  final VoidCallback onAll;
  final ValueChanged<WatchPlanPreview>? onPlan;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final plans = data?.plans ?? const <WatchPlanPreview>[];
    final next = plans.firstOrNull;
    final replies = plans.where((p) => p.needsReply).length;
    final time = data?.now() ?? DateTime.now();
    final upcoming = plans.where((p) => p.upcoming(time)).length;
    final complete = data?.complete ?? false;
    final failed = data?.failed ?? false;
    final actual = next?.actualWatch;
    final date = actual?.watchedAt ?? next?.scheduledFor;
    final calendarDate = date == null
        ? null
        : actual != null
            ? DateTime(
                date.toLocal().year, date.toLocal().month, date.toLocal().day)
            : watchPlanCalendarDate(date, dateOnly: next!.dateOnly);
    final today = DateTime(time.year, time.month, time.day);
    final localizations = MaterialLocalizations.of(context);
    final dateLabel = calendarDate == null
        ? null
        : calendarDate == today
            ? 'Today'
            : localizations.formatMediumDate(calendarDate);
    final schedule = dateLabel == null
        ? null
        : next!.dateOnly
            ? dateLabel
            : '$dateLabel · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date!.toLocal()), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
    final summary = next != null
        ? actual != null
            ? (dateLabel == null
                ? 'Watched · date unsure'
                : 'Watched on $dateLabel')
            : schedule ??
                (next.needsReply ? 'Needs your reply' : 'Details to decide')
        : failed
            ? 'Couldn’t load your plans preview'
            : data != null && !complete
                ? 'Loading your plans…'
                : 'Plan a film with your people';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Material(
        key: const ValueKey('social-watch-plans'),
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: (MediaQuery.sizeOf(context).height * .27)
                  .clamp(100.0, 260.0)),
          child: SingleChildScrollView(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 6, 0),
                child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.end,
                    children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.calendar_month_outlined,
                            size: 20, color: context.colors.primaryText),
                        const SizedBox(width: 8),
                        const Flexible(
                            child: Text('Watch plans',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700))),
                      ]),
                      TextButton(
                          onPressed: onAll, child: const Text('See all')),
                    ]),
              ),
              InkWell(
                key: const ValueKey('social-watch-plans-preview'),
                onTap: next == null ? onAll : () => onPlan?.call(next),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Row(children: [
                    Container(
                      width: 48,
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                          color: context.colors.surfaceElevated,
                          borderRadius: BorderRadius.circular(10)),
                      child: calendarDate == null
                          ? Icon(Icons.event_outlined,
                              color: context.colors.primaryText)
                          : Column(children: [
                              Text(
                                  DateFormat.MMM()
                                      .format(calendarDate)
                                      .toUpperCase(),
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: context.colors.light)),
                              Text('${calendarDate.day}',
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                            ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          if (next != null)
                            Text('${next.title} with ${next.company}',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(summary,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: context.colors.light)),
                        ])),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right,
                        size: 20, color: context.colors.primaryText),
                  ]),
                ),
              ),
              if (replies > 0) ...[
                Divider(height: 1, color: context.colors.tabBarBorder),
                TextButton.icon(
                  onPressed: onAll,
                  style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      foregroundColor: context.colors.tertiary),
                  icon: const Icon(Icons.pending_outlined, size: 18),
                  label: Text(
                      '${complete ? '' : 'At least '}$replies ${replies == 1 ? 'plan needs' : 'plans need'} your reply'),
                ),
              ] else if (complete && plans.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Text(
                        upcoming > 0
                            ? '$upcoming upcoming'
                            : '${plans.length} ${plans.length == 1 ? 'plan' : 'plans'} in progress',
                        style: TextStyle(
                            fontSize: 12, color: context.colors.light))),
              if (failed && onRetry != null)
                TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry plans preview')),
            ],
          )),
        ),
      ),
    );
  }
}
