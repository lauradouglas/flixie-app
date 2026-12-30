import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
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
      this.initialMovie,
      this.initialFriendId,
      this.initialGroupId,
      this.initialCinema = false,
      this.guided = false,
      this.initialGroupMode = false});
  final WatchRequestUser viewer;
  final ValueChanged<UnifiedWatchPlan> onSaved;
  final UnifiedWatchPlanService service;
  final MovieShort? initialMovie;
  final String? initialFriendId, initialGroupId;
  final bool initialCinema, initialGroupMode, guided;
  @override
  State<UnifiedPlanComposer> createState() => _UnifiedPlanComposerState();
}

class _UnifiedPlanComposerState extends State<UnifiedPlanComposer> {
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
  bool get _show => _films.length == 1 && _films.single.isShow;
  bool get _solo => _audience.kind == 'solo';
  bool get _validAudience =>
      _solo ||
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
              firstName: widget.guided ? u.firstName : null,
              username: u.username,
              avatar: u.avatar,
              profileBadges: u.profileBadges))
          .toList();
      _groups = result[1] as List<Group>;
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
      _busy = false;
      if (chosen.kind == 'group' || chosen.kind == 'solo') _arranged = false;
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
    if (_busy || _films.isEmpty || !_validAudience || !_ownsAccount) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await widget.service.create({
        'id': _draftId,
        'friendIds': _audience.kind == 'friends'
            ? _audience.friendIds.toList()
            : <String>[],
        'groupId': _audience.groupId,
        if (_show) 'version': 2,
        if (_show) 'showId': _films.single.id,
        'movies': _show ? <int>[] : _films.map((m) => m.id).toList(),
        'where': _where.toJson(),
        'schedule': _when?.toJson(),
        'arranged': _arranged
      });
      if (!mounted || !_ownsAccount) return;
      context.read<WatchRequestCache?>()?.rememberUnified(saved);
      try {
        await context.read<AnalyticsController?>()?.watchPlanCreated(
            watchPlanId: saved.id,
            contentId:
                saved.show?.id ?? saved.selectedMovieId ?? _films.first.id,
            contentType: _show ? 'show' : 'movie',
            planType: saved.solo
                ? 'solo'
                : saved.groupId != null
                    ? 'group'
                    : 'friend',
            participantCount: saved.people.length,
            source: 'watch_plan');
      } catch (_) {
        /* A saved plan must never become a retryable analytics failure. */
      }
      if (!mounted || !_ownsAccount) return;
      TabRefreshController.watchPlans.value++;
      TabRefreshController.requestSocialRefresh();
      TabRefreshController.requestHomeRefresh();
      widget.onSaved(saved);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _ownsAccount {
    final auth = context.read<AuthProvider?>();
    return auth == null || auth.dbUser?.id == widget.viewer.id;
  }

  @override
  Widget build(BuildContext context) {
    final names = _solo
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
                onPressed:
                    _busy || _films.isEmpty || !_validAudience ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(!_validAudience
                        ? 'Choose who’s watching'
                        : _solo
                            ? 'Save my plan'
                            : _arranged
                                ? 'Save arranged plan'
                                : widget.guided &&
                                        _audience.kind == 'friends' &&
                                        _people.length == 2
                                    ? 'Invite $names'
                                    : 'Send ${_people.length - 1} ${_people.length == 2 ? 'invitation' : 'invitations'}')),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  _show
                      ? 'A show, your people, a plan.'
                      : 'A film, your people, a plan.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.colors.light)),
              const SizedBox(height: 16),
              PlanSummaryRows(children: [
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
                    subtitle: _show ? 'Show' : 'Film',
                    onTap: _show || _films.length >= 5 ? null : _film),
                PlanSummaryRow(
                    icon: Icons.people_outline,
                    title: names.isEmpty ? 'Choose friends' : names,
                    subtitle: _solo
                        ? 'Private · only you'
                        : _audience.kind == 'group'
                            ? 'Each member replies individually'
                            : 'One shared plan',
                    leading: _people.isEmpty
                        ? null
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            for (final user in _people.take(2))
                              Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: PlanAvatar(user: user, size: 32))
                          ]),
                    onTap: _loading || _show ? null : _who),
                PlanSummaryRow(
                    icon: Icons.place_outlined,
                    title: planPlaceLabel(_where, _people, widget.viewer.id),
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
              if (_films.isNotEmpty && !_show) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final film in _films)
                    FlixiePill.input(
                        label: Text(film.name),
                        onDeleted: () => setState(() => _films.remove(film))),
                  if (_films.length < 5)
                    FlixiePill.action(
                        label: const Text('Add film option'),
                        avatar: const Icon(Icons.add, size: 18),
                        onPressed: _film)
                ])
              ],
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
                        style: TextStyle(color: context.colors.danger))),
                if (!_busy && _friends.isEmpty)
                  TextButton(
                      onPressed: _load, child: const Text('Retry people'))
              ],
            ])));
  }
}
