import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import '../utils/plan_analytics.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../data/unified_watch_plan_service.dart';
import '../../models/unified_watch_plan.dart';
import '../sheets/unified_plan_sheets.dart';
import 'shared/plan_summary_rows.dart';
import 'shared/watch_plan_components.dart';

class UnifiedPlanComposer extends StatefulWidget {
  const UnifiedPlanComposer(
      {super.key,
      required this.viewer,
      required this.onSaved,
      this.service = const UnifiedWatchPlanService(),
      this.guided = false,
      this.repeatIds = const {},
      this.initialMovie,
      this.initialFriendId,
      this.initialGroupId,
      this.initialCinema = false,
      this.initialGroupMode = false});
  final WatchRequestUser viewer;
  final ValueChanged<UnifiedWatchPlan> onSaved;
  final UnifiedWatchPlanService service;
  final MovieShort? initialMovie;
  final bool guided;
  final Set<String> repeatIds;
  final String? initialFriendId, initialGroupId;
  final bool initialCinema, initialGroupMode;
  @override
  State<UnifiedPlanComposer> createState() => _UnifiedPlanComposerState();
}

class _UnifiedPlanComposerState extends State<UnifiedPlanComposer> {
  late bool _start = widget.guided &&
      widget.initialMovie == null &&
      widget.initialGroupId == null &&
      widget.initialFriendId == null &&
      !widget.initialGroupMode;
  late bool _choosing = widget.guided &&
      widget.initialMovie != null &&
      widget.initialFriendId == null &&
      widget.initialGroupId == null &&
      !widget.initialGroupMode;
  bool _later = false;
  final _note = TextEditingController();
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _link => _audience.kind == 'link';
  bool get _show => _films.length == 1 && _films.single.isShow;
  bool get _ready => _films.isNotEmpty || _later;
  Map<String, dynamic>? _retry;
  final _draftId = const Uuid().v4();
  late final List<MovieShort> _films = [
    if (widget.initialMovie != null) widget.initialMovie!
  ];
  late PlanAudienceSelection _audience = PlanAudienceSelection(
      widget.initialGroupId != null || widget.initialGroupMode
          ? 'group'
          : widget.initialFriendId != null
              ? 'friends'
              : 'solo',
      {if (widget.initialFriendId != null) widget.initialFriendId!},
      widget.initialGroupId);
  late PlanPlace _where =
      PlanPlace(kind: widget.initialCinema ? 'cinema' : 'undecided');
  PlanSchedule? _when;
  List<WatchRequestUser> _friends = [], _members = [];
  List<Group> _groups = [];
  bool _busy = false, _loading = true, _arranged = false;
  String? _error;
  List<WatchRequestUser> get _people => [
        widget.viewer,
        ...(_audience.kind == 'group'
                ? _members
                : _friends.where((p) => _audience.friendIds.contains(p.id)))
            .where((p) => p.id != widget.viewer.id)
      ];
  bool get _solo => _audience.kind == 'solo';
  bool get _validAudience =>
      _solo ||
      _link ||
      (!_loading &&
          (_audience.kind == 'group'
              ? _audience.groupId != null && _members.isNotEmpty
              : _audience.friendIds.isNotEmpty &&
                  _audience.friendIds
                      .every((id) => _friends.any((p) => p.id == id))));
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait<Object>([
        widget.service.friends(widget.viewer.id),
        widget.service.groups(widget.viewer.id)
      ]);
      if (!mounted) return;
      final friends = result[0] as List<Friendship>;
      _friends = friends
          .map((f) => f.friendUser)
          .whereType<FriendshipUser>()
          .map((u) => WatchRequestUser(
              id: u.id,
              username: u.username,
              firstName: u.firstName,
              avatar: u.avatar,
              profileBadges: u.profileBadges))
          .toList();
      _groups = result[1] as List<Group>;
      if (widget.repeatIds.isNotEmpty) {
        final eligible =
            _friends.map((p) => p.id).where(widget.repeatIds.contains).toSet();
        _audience = PlanAudienceSelection('friends', eligible, null);
      }
      if (_audience.groupId != null) await _groupMembers(_audience.groupId!);
    } catch (_) {
      if (mounted) {
        _error =
            'Couldn’t load people. Retry to invite friends or a group. You can still save a solo plan.';
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _groupMembers(String id) async {
    final members = await widget.service.members(id);
    if (!mounted) return;
    _members = members
        .where((m) => m.isOwner || m.isAccepted)
        .map((m) => WatchRequestUser(
            id: m.memberId,
            username: m.username ?? m.memberId,
            avatar: m.avatar,
            profileBadges: m.profileBadges))
        .toList();
  }

  Future<void> _who() async {
    final chosen = await showPlanSheet<PlanAudienceSelection>(
        context,
        widget.viewer.id,
        PlanPeopleSheet(
            friends: _friends, groups: _groups, initial: _audience));
    if (!mounted || chosen == null) return;
    await _select(chosen);
  }

  Future<void> _select(PlanAudienceSelection chosen) async {
    if (!mounted || _busy || !_ownsAccount) return;
    if (chosen.groupId != null) {
      setState(() => _busy = true);
      try {
        await _groupMembers(chosen.groupId!);
      } catch (_) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error = 'Couldn’t load that group. Please try again.';
          });
        }
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _audience = chosen;
      _choosing = false;
      _busy = false;
      if (chosen.kind != 'friends') _arranged = false;
      if (_where.kind == 'home' && !_people.any((p) => p.id == _where.hostId)) {
        _where = PlanPlace(kind: 'home', hostId: widget.viewer.id);
      }
    });
  }

  Future<void> _film() async {
    final chosen = await showPlanSheet<MovieShort>(
        context,
        widget.viewer.id,
        MovieSearchSheet(
            title: 'Choose a film', searchMovies: widget.service.searchMovies));
    if (mounted &&
        chosen != null &&
        !_films.any((m) => m.id == chosen.id) &&
        _films.length < 5) {
      setState(() => _films.add(chosen));
    }
  }

  Future<void> _place() async {
    final chosen = await showPlanSheet<PlanPlace>(
        context,
        widget.viewer.id,
        PlanWhereSheet(
            initial: _where, people: _people, viewer: widget.viewer.id));
    if (mounted && chosen != null) setState(() => _where = chosen);
  }

  Future<void> _date() async {
    final chosen = await showPlanSheet<PlanWhenSelection>(
        context, widget.viewer.id, PlanWhenSheet(initial: _when));
    if (mounted && chosen != null) setState(() => _when = chosen.schedule);
  }

  Future<void> _save() async {
    if (_busy || !_ready || !_validAudience || !_ownsAccount) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = _retry ??
        <String, dynamic>{
          'id': _draftId,
          if (_films.isEmpty || _show) 'version': 2,
          if (_show) 'showId': _films.single.id,
          if (_link) 'openInvite': true,
          if (!_solo && _note.text.trim().isNotEmpty) 'note': _note.text.trim(),
          'friendIds': _audience.kind == 'friends'
              ? _audience.friendIds.toList()
              : <String>[],
          'groupId': _audience.groupId,
          'movies': _show ? <int>[] : _films.map((m) => m.id).toList(),
          'where': _where.toJson(),
          'schedule': _when?.toJson(),
          'arranged': _arranged
        };
    try {
      final saved = await widget.service.create(draft);
      if (!mounted || !_ownsAccount) return;
      context.read<WatchRequestCache?>()?.rememberUnified(saved);
      await planEvent(context, saved, 'created');
      if (mounted && _ownsAccount && widget.repeatIds.isNotEmpty) {
        await planEvent(context, saved, 'repeated');
      }
      if (!mounted || !_ownsAccount) return;
      TabRefreshController.watchPlans.value++;
      TabRefreshController.requestSocialRefresh();
      TabRefreshController.requestHomeRefresh();
      widget.onSaved(saved);
    } catch (e) {
      if (mounted) {
        setState(() {
          // A lost response could follow a committed invitation. Never change the recipients on retry.
          if (e is ApiException && (e.statusCode == 0 || e.statusCode >= 500) ||
              e is FormatException) {
            _retry = draft;
          }
          _error = _retry != null
              ? 'We couldn’t confirm the save. Retry this same plan to avoid sending another invitation.'
              : e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _ownsAccount {
    final auth = context.read<AuthProvider?>();
    return auth == null || auth.dbUser?.id == widget.viewer.id;
  }

  Widget _hero(BuildContext context) {
    final film = _films.first;
    return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(children: [
          WatchPlanPoster(
              path: film.poster,
              title: film.name,
              width: 72,
              fit: BoxFit.contain),
          const SizedBox(width: 16),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(film.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                    _show
                        ? 'Show selected · no vote needed'
                        : 'Film selected · no vote needed',
                    style: TextStyle(color: context.colors.primaryText))
              ]))
        ]));
  }

  @override
  Widget build(BuildContext context) {
    if (_start) {
      return PlanSheetFrame(
          title: 'Make a watch plan',
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Start with what you know.',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            PlanSummaryRows(children: [
              PlanSummaryRow(
                  icon: Icons.movie_outlined,
                  title: 'I’ve picked a film',
                  subtitle: 'Choose it, then invite your people.',
                  onTap: () async {
                    await _film();
                    if (mounted && _films.isNotEmpty) {
                      setState(() {
                        _start = false;
                        _choosing = true;
                      });
                    }
                  }),
              PlanSummaryRow(
                  icon: Icons.how_to_vote_outlined,
                  title: 'Help us decide',
                  subtitle: 'Shortlist up to five films and vote together.',
                  onTap: () async {
                    setState(() => _start = false);
                    await _film();
                  }),
              PlanSummaryRow(
                  icon: Icons.calendar_month,
                  title: 'Let’s plan a night',
                  subtitle: 'Choose people or a date. Add a film later.',
                  onTap: () => setState(() {
                        _start = false;
                        _later = true;
                      })),
              PlanSummaryRow(
                  icon: Icons.person_outline,
                  title: 'Just me',
                  subtitle: 'Keep it private.',
                  onTap: () => setState(() {
                        _start = false;
                        _audience =
                            const PlanAudienceSelection('solo', {}, null);
                        if (_where.kind == 'home') {
                          _where =
                              PlanPlace(kind: 'home', hostId: widget.viewer.id);
                        }
                      })),
              PlanSummaryRow(
                  icon: Icons.check_circle_outline,
                  title: 'Already arranged',
                  subtitle: 'Record plans you made together.',
                  onTap: () => setState(() {
                        _start = false;
                        _arranged = true;
                        _choosing = true;
                      })),
            ])
          ]));
    }
    if (_choosing) {
      return AbsorbPointer(
          absorbing: _busy,
          child: PlanPeopleSheet(
              friends: _friends,
              groups: _groups,
              initial:
                  PlanAudienceSelection('friends', _audience.friendIds, null),
              onSelected: _select,
              header: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_films.isNotEmpty) _hero(context),
                    if (_loading || _busy) const LinearProgressIndicator(),
                    if (_error != null) ...[
                      Text(_error!),
                      TextButton(
                          onPressed: _load, child: const Text('Retry people'))
                    ],
                  ])));
    }
    final names = _link
        ? 'Private invitation link'
        : _solo
            ? 'Just me'
            : _audience.kind == 'group'
                ? _groups
                        .where((g) => g.id == _audience.groupId)
                        .firstOrNull
                        ?.name ??
                    'Your group'
                : _people
                    .where((p) => p.id != widget.viewer.id)
                    .map((p) => p.displayName)
                    .join(', ');
    return AbsorbPointer(
        absorbing: _busy,
        child: PlanSheetFrame(
            title: 'Make a watch plan',
            action: FilledButton(
                onPressed: _busy || !_ready || !_validAudience ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_retry != null
                        ? 'Retry same plan'
                        : !_validAudience
                            ? 'Choose who’s watching'
                            : _link
                                ? 'Create plan & preview link'
                                : _solo
                                    ? 'Save my plan'
                                    : _arranged
                                        ? 'Save arranged plan'
                                        : widget.guided && _people.length == 2
                                            ? 'Invite ${_people.last.displayName}'
                                            : 'Send ${_people.length - 1} ${_people.length == 2 ? 'invitation' : 'invitations'}')),
            child: _retry != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        if (_films.length == 1)
                          _hero(context)
                        else
                          Text(_films.map((m) => m.name).join(', ')),
                        Text(names),
                        Text(planScheduleLabel(_when)),
                        if (_error != null)
                          Semantics(liveRegion: true, child: Text(_error!))
                      ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        if (widget.guided && _films.length == 1) _hero(context),
                        if (widget.repeatIds.isNotEmpty)
                          const Text(
                              'Only current friends are preselected. Review the guest list before inviting anyone.'),
                        if (_link)
                          const Text(
                              'You’ll see a preview before sharing. One person can join with each link.'),
                        if (_later && _films.isEmpty)
                          const Text(
                              'You can add film suggestions after you save the plan.'),
                        if (widget.guided && _films.length > 1)
                          Wrap(spacing: 10, runSpacing: 10, children: [
                            for (final film in _films)
                              SizedBox(
                                  width: 86,
                                  child: Column(children: [
                                    WatchPlanPoster(
                                        width: 86,
                                        path: film.poster,
                                        title: film.name,
                                        fit: BoxFit.contain),
                                    Text(film.name),
                                    if (film.runtime != null)
                                      Text('${film.runtime} min')
                                  ]))
                          ]),
                        PlanSummaryRows(children: [
                          if (!widget.guided || _films.length != 1)
                            PlanSummaryRow(
                                icon: Icons.movie_outlined,
                                leading: _films.isEmpty
                                    ? null
                                    : WatchPlanPosterStack(posters: [
                                        for (final film in _films)
                                          WatchPlanPoster(
                                              path: film.poster,
                                              title: film.name,
                                              width: 32,
                                              fit: BoxFit.contain),
                                      ]),
                                title: _films.isEmpty
                                    ? 'Choose a film'
                                    : _films.length == 1
                                        ? _films.single.name
                                        : '${_films.length} film options',
                                subtitle: 'Film',
                                onTap: _films.length >= 5 ? null : _film),
                          PlanSummaryRow(
                              icon: Icons.people_outline,
                              title: names.isEmpty ? 'Choose friends' : names,
                              subtitle: _link
                                  ? 'Preview before sharing'
                                  : _solo
                                      ? 'Private · only you'
                                      : _audience.kind == 'group'
                                          ? 'Each member replies individually'
                                          : 'One shared plan',
                              leading: _people.isEmpty
                                  ? null
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                          for (final user in _people.take(2))
                                            Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 4),
                                                child: PlanAvatar(
                                                    user: user, size: 32))
                                        ]),
                              onTap: _loading || _show ? null : _who),
                          PlanSummaryRow(
                              icon: Icons.place_outlined,
                              title: planPlaceLabel(
                                  _where, _people, widget.viewer.id),
                              subtitle: 'Where',
                              onTap: _place),
                          PlanSummaryRow(
                              icon: Icons.calendar_today_outlined,
                              title: planScheduleLabel(_when),
                              subtitle: _when == null
                                  ? 'Flexible · no date needed'
                                  : _when!.dateOnly
                                      ? 'A date · time to decide'
                                      : 'Date & time · your local time',
                              onTap: _date),
                        ]),
                        if (!_solo) ...[
                          TextField(
                              controller: _note,
                              maxLength: 300,
                              maxLines: 3,
                              minLines: 2,
                              decoration: const InputDecoration(
                                  labelText: 'Message (optional)',
                                  hintText: 'Fancy watching this together?')),
                        ],
                        if (_films.isNotEmpty && !_show) ...[
                          const SizedBox(height: 12),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            if (!widget.guided ||
                                _films.length > 1 ||
                                widget.initialMovie == null)
                              for (final film in _films)
                                FlixiePill.input(
                                    label: Text(film.name),
                                    onDeleted: () =>
                                        setState(() => _films.remove(film))),
                            if (_films.length < 5)
                              FlixiePill.action(
                                  label: const Text('Add film option'),
                                  avatar: const Icon(Icons.add, size: 18),
                                  onPressed: _film)
                          ])
                        ],
                        if (widget.guided &&
                            widget.initialMovie == null &&
                            widget.initialFriendId == null &&
                            widget.initialGroupId == null)
                          TextButton(
                              onPressed: () => setState(() {
                                    _start = true;
                                    _later = false;
                                    _arranged = false;
                                  }),
                              child:
                                  const Text('Choose another starting point')),
                        if (_loading)
                          const Padding(
                              padding: EdgeInsets.only(top: 16),
                              child: LinearProgressIndicator()),
                        if (_audience.kind == 'friends') ...[
                          const SizedBox(height: 16),
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Already arranged'),
                              subtitle: const Text(
                                  'Record a plan you made outside Flixie. No accept or decline needed.'),
                              value: _arranged,
                              onChanged: (v) => setState(() => _arranged = v))
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Semantics(
                              liveRegion: true,
                              child: Text(_error!,
                                  style:
                                      TextStyle(color: context.colors.danger))),
                          if (!_busy && _friends.isEmpty)
                            TextButton(
                                onPressed: _load,
                                child: const Text('Retry people'))
                        ],
                      ])));
  }
}
