import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/unified_watch_plan.dart';
import '../widgets/shared/plan_summary_rows.dart';
import '../widgets/shared/watch_plan_components.dart';
import 'unified_plan_sheets.dart';

class PlanLinkSheet extends StatefulWidget {
  const PlanLinkSheet({super.key, required this.plan, this.token});
  final UnifiedWatchPlan plan;
  final String? token;
  @override
  State<PlanLinkSheet> createState() => _PlanLinkSheetState();
}

class _PlanLinkSheetState extends State<PlanLinkSheet> {
  String? status;
  Future<void> _share(bool copy) async {
    const origin = kDebugMode && bool.fromEnvironment('LOCAL_PLAN_PREVIEW')
        ? 'http://127.0.0.1:4213'
        : 'https://www.flixie.co.uk';
    final url = '$origin/app/plans?invite=1#${widget.token}';
    try {
      if (copy) {
        await Clipboard.setData(ClipboardData(text: url));
      } else {
        final box = context.findRenderObject() as RenderBox?;
        await Share.share('Join my film night on Flixie\n$url',
            sharePositionOrigin:
                box == null ? null : box.localToGlobal(Offset.zero) & box.size);
      }
      if (mounted) {
        setState(() => status = copy
            ? 'Link copied'
            : 'Check your messages to see whether it was sent.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => status = 'Couldn’t share. Try copying the link.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    final place = p.proposal?.where ?? p.where;
    return PlanSheetFrame(
        title: 'Invitation preview',
        action: FilledButton.icon(
            icon: const Icon(Icons.link),
            onPressed: widget.token == null
                ? () => Navigator.pop(context, true)
                : () => _share(false),
            label: Text(widget.token != null
                ? 'Share private link'
                : p.linkActive
                    ? 'Replace existing link'
                    : 'Create private link')),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              '${p.person(p.ownerId)?.user.displayName} invited you to a film night',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final film in p.films)
              SizedBox(
                  width: 84,
                  child: Column(children: [
                    WatchPlanPoster(
                        width: 84,
                        path: film.poster,
                        title: film.name,
                        fit: BoxFit.contain),
                    Text(film.name)
                  ]))
          ]),
          if (p.films.isEmpty) const Text('Film to decide'),
          const SizedBox(height: 14),
          Text(planScheduleLabel(
              p.proposal != null ? p.proposal!.schedule : p.schedule)),
          Text({
                'home': 'At home',
                'cinema': 'Cinema',
                'separately': 'Watching separately'
              }[place.kind] ??
              'Place to decide'),
          const SizedBox(height: 16),
          const Text(
              'Anyone with this link can preview these details. One person can respond within seven days. Joining reveals the plan, including your message and guest list.'),
          if (p.linkActive && widget.token == null)
            const Text('Creating a new link stops the old one working.'),
          if (widget.token != null)
            TextButton(
                onPressed: () => _share(true), child: const Text('Copy link')),
          if (status != null) Semantics(liveRegion: true, child: Text(status!))
        ]));
  }
}
