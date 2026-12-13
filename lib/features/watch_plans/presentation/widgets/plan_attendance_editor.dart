import 'package:flutter/material.dart';
import '../../models/unified_watch_plan.dart';
import '../sheets/unified_plan_sheets.dart';
import 'shared/plan_summary_rows.dart';

/// One person's report of this viewing. It never changes another person's RSVP,
/// missed response or diary. They can still log their own entry independently.
class PlanAttendanceEditor extends StatefulWidget {
  const PlanAttendanceEditor(
      {super.key,
      required this.plan,
      required this.viewer,
      required this.onChanged});
  final UnifiedWatchPlan plan;
  final String viewer;
  final ValueChanged<Map<String, String>> onChanged;
  @override
  State<PlanAttendanceEditor> createState() => _PlanAttendanceEditorState();
}

class _PlanAttendanceEditorState extends State<PlanAttendanceEditor> {
  late final attendance = <String, String>{
    for (final p in widget.plan.going)
      p.id: widget.plan.attendance[widget.viewer]?[p.id] ?? 'attended'
  };
  Future<void> _edit(PlanPerson person) async {
    final selected = await showPlanSheet<String>(
        context,
        widget.viewer,
        PlanSheetFrame(
            title: '${person.user.displayName}’s attendance',
            child: PlanSummaryRows(children: [
              ListTile(
                  leading: const Icon(Icons.check_circle_outline),
                  title: const Text('Watched this time'),
                  onTap: () => Navigator.pop(context, 'attended')),
              ListTile(
                  leading: const Icon(Icons.event_busy_outlined),
                  title: const Text('Couldn’t make it'),
                  subtitle: const Text('No prompt to log this viewing'),
                  onTap: () => Navigator.pop(context, 'missed')),
            ])));
    if (!mounted || selected == null) return;
    setState(() => attendance[person.id] = selected);
    widget.onChanged(Map.unmodifiable(attendance));
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 16),
        Text('Who watched this time?',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const Text(
            'Say if someone couldn’t make it. When you add a rating, the others who attended are prompted to log their own watch.'),
        PlanSummaryRows(children: [
          for (final p in widget.plan.going.where((p) => p.id != widget.viewer))
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PlanAvatar(user: p.user),
                title: Text(p.user.displayName),
                subtitle: Text(p.logged
                    ? 'Already logged · no prompt needed'
                    : p.missed
                        ? 'Said they couldn’t make it · no prompt'
                        : attendance[p.id] == 'missed'
                            ? 'Couldn’t make it · no log prompt'
                            : 'Watched this time'),
                trailing:
                    p.logged || p.missed ? null : const Icon(Icons.expand_more),
                onTap: p.logged || p.missed ? null : () => _edit(p))
        ]),
      ]);
}
