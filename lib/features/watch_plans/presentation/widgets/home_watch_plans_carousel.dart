import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import '../utils/watch_plan_formatters.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import '../../models/watch_plan_preview.dart';
import '../controllers/watch_plan_preview_controller.dart';
import 'shared/plan_summary_rows.dart';
import 'shared/watch_plan_components.dart';

/// One account-bound Home preview for current and historical plan types.
class HomeWatchPlansCarousel extends StatelessWidget {
  const HomeWatchPlansCarousel(
      {super.key, this.onCreate, this.horizontalPadding = 16});
  final VoidCallback? onCreate;
  final double horizontalPadding;
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cache = context.watch<WatchRequestCache?>();
    final viewer = auth.dbUser?.id;
    if (viewer == null || cache == null || cache.userId != viewer) {
      return const SizedBox.shrink();
    }
    return _HomePlans(
        key: ValueKey((viewer, cache)),
        viewer: viewer,
        cache: cache,
        revision: auth.revisionFor(ActivityArea.plans),
        onCreate: onCreate,
        horizontalPadding: horizontalPadding);
  }
}

class _HomePlans extends StatefulWidget {
  const _HomePlans(
      {super.key,
      required this.viewer,
      required this.cache,
      required this.revision,
      required this.onCreate,
      required this.horizontalPadding});
  final String viewer;
  final WatchRequestCache cache;
  final int revision;
  final VoidCallback? onCreate;
  final double horizontalPadding;
  @override
  State<_HomePlans> createState() => _HomePlansState();
}

class _HomePlansState extends State<_HomePlans> with WidgetsBindingObserver {
  late final data = WatchPlanPreviewController(widget.cache, widget.viewer);
  bool active = false, queued = false, dirty = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    TabRefreshController.watchPlans.addListener(refresh);
    TabRefreshController.social.addListener(refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !active) queue();
    active = visible;
  }

  @override
  void didUpdateWidget(covariant _HomePlans old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  void refresh() {
    dirty = true;
    if (active) queue();
  }

  void queue() {
    if (queued) return;
    queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      queued = false;
      if (!mounted || !active) return;
      final force = dirty;
      dirty = false;
      unawaited(data.load(force: force));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TabRefreshController.watchPlans.removeListener(refresh);
    TabRefreshController.social.removeListener(refresh);
    data.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: data,
      builder: (context, _) {
        if (!data.owns) return const SizedBox.shrink();
        final sorted = data.plans;
        // Preserve nearest-upcoming ordering within each attention group.
        final all = [
          ...sorted.where((p) => p.needsReply),
          ...sorted.where((p) => !p.needsReply)
        ];
        final shown = all.take(3).toList();
        if (shown.isEmpty && !data.failed && widget.onCreate == null) {
          return const SizedBox.shrink();
        }
        final allLabel = data.complete ? 'See all (${all.length})' : 'See all';
        return Padding(
            padding: EdgeInsets.fromLTRB(
                widget.horizontalPadding, 12, widget.horizontalPadding, 20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(
                      height: 32,
                      thickness: .5,
                      color:
                          context.colors.tabBarBorder.withValues(alpha: .55)),
                  if (widget.onCreate case final create?)
                    HomeWatchPlansHeading(onCreate: create)
                  else
                    OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.end,
                        children: [
                          Text('Watch plans',
                              style: Theme.of(context).textTheme.titleLarge),
                          TextButton(
                              onPressed: () => context.push('/plans'),
                              child: Text(allLabel))
                        ]),
                  if (shown.isEmpty && !data.failed && widget.onCreate != null)
                    Text('Choose a film to watch with friends.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light)),
                  if (data.failed)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text('Couldn’t refresh all plans.'),
                              TextButton(
                                  onPressed: refresh,
                                  child: const Text('Retry'))
                            ])),
                  if (shown.isNotEmpty)
                    Semantics(
                        label:
                            'Showing ${shown.length} of ${data.complete ? all.length : 'your saved'} watch plans.',
                        child: Column(
                            key: const ValueKey('home-watch-plans-carousel'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < shown.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                      height: 24,
                                      thickness: .5,
                                      color: context.colors.tabBarBorder
                                          .withValues(alpha: .55)),
                                _HomePlanCard(plan: shown[i]),
                              ],
                            ])),
                  if ((shown.isNotEmpty || data.failed) &&
                      widget.onCreate != null)
                    Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                            onPressed: () => context.push('/plans'),
                            child: Text(allLabel))),
                ]));
      });
}

/// Creation belongs to its plan section, beside the section title.
class HomeWatchPlansHeading extends StatelessWidget {
  const HomeWatchPlansHeading({super.key, required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Semantics(
                header: true,
                child: Text('Watch plans',
                    style: Theme.of(context).textTheme.titleLarge)),
            TextButton.icon(
                onPressed: onCreate,
                style: TextButton.styleFrom(
                    foregroundColor: context.colors.primaryText,
                    minimumSize: const Size(44, 44),
                    textStyle: Theme.of(context).textTheme.bodyMedium),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New plan')),
          ]);
}

class _HomePlanCard extends StatelessWidget {
  const _HomePlanCard({required this.plan});
  final WatchPlanPreview plan;
  @override
  Widget build(BuildContext context) {
    final actual = plan.actualWatch;
    final when = actual != null
        ? planActualWatchLabel(context, actual)
        : plan.scheduledFor == null
            ? 'Date to decide'
            : formatWatchPlanDateTime(plan.scheduledFor!,
                dateOnly: plan.dateOnly);
    final people = Wrap(spacing: 6, runSpacing: 6, children: [
      for (final person in plan.people.take(4))
        PlanAvatar(user: person, size: 28),
      if (plan.people.length > 4) Text('+${plan.people.length - 4}'),
    ]);
    return Material(
        key: ValueKey('home-watch-plan-${plan.id}'),
        color: Colors.transparent,
        child: InkWell(
            onTap: () => context.push(plan.route),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: LayoutBuilder(builder: (context, box) {
                  final stack =
                      box.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                          340;
                  return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WatchPlanPoster(
                            path: plan.posterPath,
                            title: plan.title,
                            width: 44,
                            fit: BoxFit.contain),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(plan.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(plan.company,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: context.colors.light)),
                              const SizedBox(height: 6),
                              Text(
                                  plan.needsReply
                                      ? 'Needs your reply · $when'
                                      : when,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                          color: plan.needsReply
                                              ? context.colors.secondary
                                              : context.colors.light)),
                              if (stack && plan.people.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                people
                              ],
                            ])),
                        if (!stack && plan.people.isNotEmpty) ...[
                          const SizedBox(width: 16),
                          ConstrainedBox(
                              constraints:
                                  BoxConstraints(maxWidth: box.maxWidth * .30),
                              child: people),
                        ],
                      ]);
                }))));
  }
}
