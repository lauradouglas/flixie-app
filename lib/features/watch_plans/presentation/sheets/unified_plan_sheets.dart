import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/utils/watch_plan_schedule.dart';
import 'package:flixie_app/features/social/presentation/widgets/social_account_sheet.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../models/unified_watch_plan.dart';
import '../widgets/shared/plan_summary_rows.dart';

Future<T?> showPlanSheet<T>(
        BuildContext context, String viewer, Widget child) =>
    showModalBottomSheet<T>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        clipBehavior: Clip.antiAlias,
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .92, maxWidth: 640),
        builder: (_) => SocialAccountSheet(viewer: viewer, child: child));

class PlanSheetFrame extends StatelessWidget {
  const PlanSheetFrame(
      {super.key,
      required this.title,
      required this.child,
      this.action,
      this.actionDescription});
  final String title;
  final Widget child;
  final Widget? action;
  final String? actionDescription;

  Widget _header(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
      child: Row(children: [
        Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close)),
      ]));

  @override
  Widget build(BuildContext context) => Material(
      color: context.colors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SafeArea(
              top: false,
              child: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .88),
                  child: LayoutBuilder(builder: (context, box) {
                    final scrollHeader = box.maxHeight < 320;
                    final scrollAction = box.maxHeight < 240 ||
                        MediaQuery.textScalerOf(context).scale(14) > 23;
                    return Column(mainAxisSize: MainAxisSize.min, children: [
                      Offstage(offstage: scrollHeader, child: _header(context)),
                      Flexible(
                          child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                            // Keep the form in the same element slot as the keyboard
                            // opens, so its focus, draft and scroll state survive.
                            Offstage(
                                offstage: !scrollHeader,
                                child: _header(context)),
                            Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 20),
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      child,
                                      if (scrollAction && action != null)
                                        action!,
                                      if (actionDescription != null) ...[
                                        const SizedBox(height: 16),
                                        Text(actionDescription!,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                    color:
                                                        context.colors.light)),
                                      ],
                                    ])),
                          ]))),
                      if (action != null && !scrollAction)
                        Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                            child: SizedBox(
                                width: double.infinity, child: action)),
                    ]);
                  })))));
}

class PlanAudienceSelection {
  const PlanAudienceSelection(this.kind, this.friendIds, this.groupId);
  final String kind;
  final Set<String> friendIds;
  final String? groupId;
}

class PlanPeopleSheet extends StatefulWidget {
  const PlanPeopleSheet(
      {super.key,
      required this.friends,
      required this.groups,
      this.onSelected,
      this.header,
      this.friendsOnly = false,
      this.allowLink = true,
      this.limit = 20,
      required this.initial});
  final ValueChanged<PlanAudienceSelection>? onSelected;
  final Widget? header;
  final bool friendsOnly, allowLink;
  final int limit;
  final List<WatchRequestUser> friends;
  final List<Group> groups;
  final PlanAudienceSelection initial;
  @override
  State<PlanPeopleSheet> createState() => _PlanPeopleSheetState();
}

class _PlanPeopleSheetState extends State<PlanPeopleSheet> {
  late String kind = widget.initial.kind;
  late Set<String> ids = Set.of(widget.initial.friendIds);
  late String? groupId = widget.initial.groupId;
  String query = '';
  void _continue() {
    final result = PlanAudienceSelection(kind,
        kind == 'friends' ? Set.of(ids) : {}, kind == 'group' ? groupId : null);
    if (widget.onSelected != null) {
      widget.onSelected!(result);
    } else {
      Navigator.pop(context, result);
    }
  }

  String get _label {
    if (widget.friendsOnly) return 'Review invitations';
    if (widget.onSelected == null) return 'Done';
    if (kind == 'friends' && ids.length == 1) {
      final friend =
          widget.friends.where((p) => ids.contains(p.id)).firstOrNull;
      if (friend != null) return 'Continue with ${friend.displayName}';
    }
    return kind == 'friends' && ids.isNotEmpty
        ? 'Continue with ${ids.length} friends'
        : 'Continue';
  }

  @override
  Widget build(BuildContext context) => PlanSheetFrame(
      title: 'Who’s watching?',
      action: FilledButton(
          onPressed: kind == 'friends' && ids.isEmpty ||
                  kind == 'group' && groupId == null
              ? null
              : _continue,
          child: Text(_label, textAlign: TextAlign.center)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.header != null) widget.header!,
        if (!widget.friendsOnly)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final pair in [
              ('solo', 'Just me'),
              ('friends', 'Friends'),
              ('group', 'A group')
            ])
              FlixiePill.choice(
                  label: Text(pair.$2),
                  selected: kind == pair.$1,
                  onSelected: (_) => setState(() => kind = pair.$1))
          ]),
        const SizedBox(height: 16),
        if (kind == 'solo')
          const Text(
              'A private plan for you. Add a date when you know it, or leave it flexible.'),
        if (kind == 'friends') ...[
          if (ids.isNotEmpty) ...[
            Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${ids.length} selected',
                      style: TextStyle(
                          color: context.colors.primaryText,
                          fontWeight: FontWeight.w700)),
                  for (final friend
                      in widget.friends.where((f) => ids.contains(f.id)))
                    PlanAvatar(user: friend, size: 30)
                ]),
            const SizedBox(height: 12),
          ],
          TextField(
              decoration: const InputDecoration(
                  hintText: 'Find a friend', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => query = v.toLowerCase())),
          const SizedBox(height: 12),
          if (widget.friends.isEmpty)
            const Text('Your friends will appear here.'),
          if (query.isNotEmpty &&
              !widget.friends
                  .any((p) => p.displayName.toLowerCase().contains(query)))
            const Text('No matching friends. Try another name.'),
          PlanSummaryRows(children: [
            for (final user in widget.friends
                .where((p) => p.displayName.toLowerCase().contains(query)))
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: PlanAvatar(user: user),
                  title: Text(user.displayName),
                  selected: ids.contains(user.id),
                  value: ids.contains(user.id),
                  onChanged: !ids.contains(user.id) &&
                          ids.length >= widget.limit
                      ? null
                      : (on) => setState(() {
                            if (on == true) {
                              if (ids.length < widget.limit) ids.add(user.id);
                            } else {
                              ids.remove(user.id);
                            }
                          }))
          ]),
        ],
        if (!widget.friendsOnly && widget.allowLink)
          TextButton.icon(
              onPressed: () {
                setState(() => kind = 'link');
                _continue();
              },
              icon: const Icon(Icons.link),
              label: const Text('Invite someone outside Flixie')),
        if (kind == 'group') ...[
          const Text(
              'Invite the current members. Each person can join or decline.'),
          const SizedBox(height: 12),
          if (widget.groups.isEmpty)
            const Text(
                'No groups available. Choose friends, or create a group in Social.'),
          PlanSummaryRows(children: [
            for (final group in widget.groups)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(group.name),
                  subtitle: Text('${group.memberCount ?? 'Current'} members'),
                  trailing: Icon(groupId == group.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off),
                  onTap: () => setState(() => groupId = group.id))
          ]),
        ],
      ]));
}

class PlanWhereSheet extends StatefulWidget {
  const PlanWhereSheet(
      {super.key,
      required this.initial,
      required this.people,
      required this.viewer,
      this.actionLabel = 'Done',
      this.actionDescription});
  final PlanPlace initial;
  final List<WatchRequestUser> people;
  final String viewer;
  final String actionLabel;
  final String? actionDescription;
  @override
  State<PlanWhereSheet> createState() => _PlanWhereSheetState();
}

class _PlanWhereSheetState extends State<PlanWhereSheet> {
  bool get solo => widget.people.length <= 1;
  late String kind = solo && widget.initial.kind == 'separately'
      ? 'undecided'
      : widget.initial.kind;
  late String? host = widget.initial.hostId ?? widget.viewer;
  late final venue = TextEditingController(text: widget.initial.venue);
  @override
  void dispose() {
    venue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PlanSheetFrame(
      title: 'Where are you watching?',
      actionDescription: widget.actionDescription,
      action: FilledButton(
          onPressed: () => Navigator.pop(
              context,
              PlanPlace(
                  kind: kind,
                  hostId: kind == 'home'
                      ? solo
                          ? widget.viewer
                          : host
                      : null,
                  venue: kind == 'cinema' ? venue.text.trim() : '')),
          child: Text(widget.actionLabel)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PlanSummaryRows(children: [
          for (final option in [
            ('cinema', 'At the cinema', Icons.theaters_outlined),
            (
              'home',
              solo ? 'At home' : 'Together at home',
              Icons.home_outlined
            ),
            if (!solo)
              ('separately', 'Watching separately', Icons.devices_outlined),
            ('undecided', 'Decide later', Icons.more_horiz)
          ])
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(option.$3),
                title: Text(option.$2),
                trailing: Icon(kind == option.$1
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                onTap: () => setState(() => kind = option.$1))
        ]),
        if (kind == 'cinema') ...[
          const SizedBox(height: 16),
          TextField(
              controller: venue,
              maxLength: 150,
              decoration: const InputDecoration(
                  labelText: 'Cinema (optional)',
                  hintText: 'Cinema name or location')),
          const Text(
              'Add your cinema here. Ticket bookings are arranged separately.')
        ],
        if (kind == 'home' && !solo) ...[
          const SizedBox(height: 16),
          Text('Who’s hosting?',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          PlanSummaryRows(children: [
            for (final p in widget.people)
              ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: PlanAvatar(user: p),
                  title: Text(p.id == widget.viewer ? 'You' : p.displayName),
                  trailing: Icon(host == p.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off),
                  onTap: () => setState(() => host = p.id))
          ]),
          const SizedBox(height: 12),
          const Text(
              'The host’s access matters. Guests don’t all need the same subscription.')
        ],
        if (kind == 'separately') ...[
          const SizedBox(height: 16),
          const Text(
              'Each person uses their own watch options. Different providers can work.')
        ],
      ]));
}

class PlanWhenSelection {
  const PlanWhenSelection(this.schedule);
  final PlanSchedule? schedule;
}

class PlanWhenSheet extends StatefulWidget {
  const PlanWhenSheet(
      {super.key,
      this.initial,
      this.actionLabel = 'Done',
      this.actionDescription});
  final PlanSchedule? initial;
  final String actionLabel;
  final String? actionDescription;
  @override
  State<PlanWhenSheet> createState() => _PlanWhenSheetState();
}

class _PlanWhenSheetState extends State<PlanWhenSheet> {
  bool get _apple =>
      Theme.of(context).platform == TargetPlatform.iOS ||
      Theme.of(context).platform == TargetPlatform.macOS;
  late String mode = widget.initial == null
      ? 'flexible'
      : widget.initial!.dateOnly
          ? 'date'
          : 'timed';
  late DateTime date = widget.initial == null
      ? DateTime.now().add(const Duration(days: 1))
      : watchPlanCalendarDate(widget.initial!.at,
          dateOnly: widget.initial!.dateOnly);
  late TimeOfDay? time = widget.initial == null || widget.initial!.dateOnly
      ? null
      : TimeOfDay.fromDateTime(widget.initial!.at.toLocal());
  String? error;
  Future<void> _time() async {
    if (!_apple) {
      final selected = await showModalBottomSheet<TimeOfDay>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .88),
          builder: (_) => _PlanMaterialTimeSheet(initial: time));
      if (mounted && selected != null) setState(() => time = selected);
      return;
    }
    var draft = time ?? const TimeOfDay(hour: 19, minute: 0);
    final selected = await showModalBottomSheet<TimeOfDay>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .8),
        builder: (_) => PlanSheetFrame(
            title: 'Choose a time',
            action: FilledButton(
                onPressed: () => Navigator.pop(context, draft),
                child: const Text('Use time')),
            child: SizedBox(
                height: 180,
                child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    initialDateTime:
                        DateTime(2026, 1, 1, draft.hour, draft.minute),
                    onDateTimeChanged: (d) =>
                        draft = TimeOfDay.fromDateTime(d)))));
    if (mounted && selected != null) setState(() => time = selected);
  }

  void _save() {
    if (mode == 'flexible') {
      Navigator.pop(context, const PlanWhenSelection(null));
      return;
    }
    if (mode == 'timed' && time == null) {
      setState(() => error = 'Choose a time, or use a date without a time.');
      return;
    }
    final value = mode == 'date'
        ? encodeWatchPlanDate(date)
        : DateTime(date.year, date.month, date.day, time!.hour, time!.minute);
    if (watchPlanScheduleHasPassed(value, dateOnly: mode == 'date')) {
      setState(() => error =
          'Choose today or a future date. Timed plans need a future start time.');
      return;
    }
    Navigator.pop(context,
        PlanWhenSelection(PlanSchedule(value, dateOnly: mode == 'date')));
  }

  @override
  Widget build(BuildContext context) => PlanSheetFrame(
      title: 'When?',
      actionDescription: widget.actionDescription,
      action: FilledButton(onPressed: _save, child: Text(widget.actionLabel)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final option in [
            ('flexible', 'Decide later'),
            ('date', 'A date'),
            ('timed', 'Date & time')
          ])
            FlixiePill.choice(
                label: Text(option.$2),
                selected: mode == option.$1,
                onSelected: (_) => setState(() {
                      mode = option.$1;
                      error = null;
                    }))
        ]),
        const SizedBox(height: 16),
        if (mode == 'flexible')
          const Text(
              'Join the plan now and arrange a date later. You can log your own watch whenever you see it.'),
        if (mode != 'flexible') ...[
          if (_apple)
            SizedBox(
                height: 200,
                child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: date,
                    minimumYear: date.year < DateTime.now().year
                        ? date.year
                        : DateTime.now().year,
                    maximumYear: date.year > DateTime.now().year + 5
                        ? date.year
                        : DateTime.now().year + 5,
                    onDateTimeChanged: (d) => date = d))
          else
            CalendarDatePicker(
                initialDate: date,
                firstDate: DateTime(date.year < DateTime.now().year
                    ? date.year
                    : DateTime.now().year),
                lastDate: DateTime(date.year > DateTime.now().year + 5
                    ? date.year + 1
                    : DateTime.now().year + 6),
                onDateChanged: (d) => date = d),
          if (mode == 'timed')
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(time?.format(context) ?? 'Choose a time'),
                subtitle: const Text('Shown in your local time'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _time),
          if (mode == 'date')
            const Text('A calendar date only. No start time is assumed.'),
        ],
        if (error != null)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child:
                  Text(error!, style: TextStyle(color: context.colors.danger))),
      ]));
}

class _PlanMaterialTimeSheet extends StatefulWidget {
  const _PlanMaterialTimeSheet({this.initial});
  final TimeOfDay? initial;
  @override
  State<_PlanMaterialTimeSheet> createState() => _PlanMaterialTimeSheetState();
}

class _PlanMaterialTimeSheetState extends State<_PlanMaterialTimeSheet> {
  late final hours = TextEditingController(
      text: widget.initial?.hour.toString().padLeft(2, '0') ?? '');
  late final minutes = TextEditingController(
      text: widget.initial?.minute.toString().padLeft(2, '0') ?? '');
  String? error;
  @override
  void dispose() {
    hours.dispose();
    minutes.dispose();
    super.dispose();
  }

  void _save() {
    final hour = int.tryParse(hours.text), minute = int.tryParse(minutes.text);
    if (hour == null ||
        hour < 0 ||
        hour > 23 ||
        minute == null ||
        minute < 0 ||
        minute > 59) {
      setState(() =>
          error = 'Enter an hour from 00 to 23 and minutes from 00 to 59.');
      return;
    }
    Navigator.pop(context, TimeOfDay(hour: hour, minute: minute));
  }

  @override
  Widget build(BuildContext context) => PlanSheetFrame(
      title: 'Choose a time',
      action: FilledButton(onPressed: _save, child: const Text('Use time')),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('24-hour time'),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: TextField(
                  controller: hours,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 2,
                  decoration: const InputDecoration(
                      labelText: 'Hour', hintText: '00–23'))),
          const SizedBox(width: 16),
          Expanded(
              child: TextField(
                  controller: minutes,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 2,
                  decoration: const InputDecoration(
                      labelText: 'Minute', hintText: '00–59')))
        ]),
        if (error != null) Semantics(liveRegion: true, child: Text(error!)),
      ]));
}
