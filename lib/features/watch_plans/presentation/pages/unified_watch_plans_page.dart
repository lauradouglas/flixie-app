import '../widgets/plan_ticket.dart';
import '../utils/plan_analytics.dart';
import '../sheets/plan_link_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/discovery/presentation/widgets/context_guide.dart';
import '../widgets/plan_attendance_editor.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flixie_app/features/social/presentation/widgets/social_account_sheet.dart';
import 'package:flixie_app/core/calendar/watch_calendar_service.dart';
import '../../data/unified_plan_reminders.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/navigation/tab_refresh_controller.dart';
import 'package:flixie_app/core/widgets/flixie_adaptive_content.dart';
import 'package:flixie_app/core/widgets/flixie_back_button.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/core/utils/watch_plan_schedule.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_entry_review_sheet.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../data/unified_watch_plan_service.dart';
import '../../models/unified_watch_plan.dart';
import '../../models/watch_plan_preview.dart';
import '../controllers/unified_watch_plan_controller.dart';
import '../controllers/watch_plan_preview_controller.dart';
import '../sheets/unified_plan_sheets.dart';
import '../widgets/shared/plan_summary_rows.dart';
import '../widgets/shared/plan_movie_actions.dart';
import '../../data/plan_movie_trailers.dart';
import '../widgets/unified_plan_composer.dart';
import '../widgets/unified_plan_providers.dart';
import '../widgets/watch_plan_list_card.dart';

class UnifiedWatchPlansPage extends StatelessWidget {
  const UnifiedWatchPlansPage(
      {super.key, this.id, this.service = const UnifiedWatchPlanService()});
  final String? id;
  final UnifiedWatchPlanService service;
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.dbUser;
    if (user == null) {
      return const Scaffold(
          body: Center(child: Text('Sign in to use Watch Plans.')));
    }
    return _PlansPage(
        key: ValueKey((user.id, id)),
        viewer: WatchRequestUser(
            id: user.id,
            username: user.username,
            avatar: user.avatar,
            profileBadges: user.profileBadges),
        id: id,
        service: service);
  }
}

class _PlansPage extends StatefulWidget {
  const _PlansPage(
      {super.key,
      required this.viewer,
      required this.id,
      required this.service});
  final WatchRequestUser viewer;
  final String? id;
  final UnifiedWatchPlanService service;
  @override
  State<_PlansPage> createState() => _PlansPageState();
}

class _PlansPageState extends State<_PlansPage> with WidgetsBindingObserver {
  late final UnifiedWatchPlanController data;
  final _trailers = PlanMovieTrailers();
  final _soloDraftId = const Uuid().v4();
  WatchPlanPreviewController? legacy;
  bool get past => data.past;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cache = context.read<WatchRequestCache?>();
    data = UnifiedWatchPlanController(
        viewer: widget.viewer.id,
        id: widget.id,
        service: widget.service,
        loadActive: cache != null &&
                cache.userId == widget.viewer.id &&
                cache.planService == widget.service
            ? cache.refreshUnified
            : null);
    data.addListener(_changed);
    unawaited(data.load(force: false));
    TabRefreshController.watchPlans.addListener(_refresh);
    TabRefreshController.social.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (legacy == null && widget.id == null) {
      final cache = context.read<WatchRequestCache?>();
      if (cache != null) {
        legacy = WatchPlanPreviewController(cache, widget.viewer.id,
            includeFinished: true, includeUnified: false)
          ..addListener(_changed);
        unawaited(legacy!.load());
      }
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _refresh() {
    if (mounted && !data.busy) {
      unawaited(data.load());
      unawaited(legacy?.load(force: true));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TabRefreshController.watchPlans.removeListener(_refresh);
    TabRefreshController.social.removeListener(_refresh);
    legacy?.removeListener(_changed);
    legacy?.dispose();
    data.removeListener(_changed);
    data.dispose();
    super.dispose();
  }

  bool get current =>
      mounted &&
      data.active &&
      context.read<AuthProvider>().dbUser?.id == widget.viewer.id;
  Future<void> _create([UnifiedWatchPlan? repeat]) async {
    await showPlanSheet<void>(
        context,
        widget.viewer.id,
        UnifiedPlanComposer(
            guided: true,
            repeatIds: {
              if (repeat != null)
                for (final person in repeat.going)
                  if (person.id != widget.viewer.id) person.id
            },
            viewer: widget.viewer,
            service: widget.service,
            onSaved: (saved) {
              Navigator.pop(context);
              if (mounted && current) {
                unawaited(data.load());
                context.push('/plans/${saved.id}');
              }
            }));
  }

  void _feedback(String message,
      {FlixieToastType type = FlixieToastType.success}) {
    if (!current) return;
    ScaffoldMessenger.of(context)
        .showFlixieToast(FlixieToast(type: type, content: Text(message)));
  }

  String _proposalDescription(UnifiedWatchPlan plan) => plan.people.any(
          (person) =>
              person.id != widget.viewer.id && person.response != 'declined')
      ? 'The others in this plan will be notified. The organiser still needs to confirm the change.'
      : 'Saves a suggestion for your plan. Confirm it when you’re ready to apply the change.';

  Future<UnifiedWatchPlan?> _change(Map<String, dynamic> change,
      {String? successMessage, UnifiedWatchPlan? expected}) async {
    final p = data.plan;
    if (p == null || !current || data.busy) return null;
    if (expected != null && expected.revision != p.revision) {
      _feedback('Plan changed. Review it before saving.',
          type: FlixieToastType.error);
      return null;
    }
    final saved = await data.run(() => widget.service.change(p, change));
    if (saved != null && mounted && current) {
      final event = switch (change['action']) {
        'join' when p.person(widget.viewer.id)?.going == false => 'accepted',
        'confirm' when !p.confirmed || p.proposal != null => 'scheduled',
        'vote' => 'voted',
        _ => null
      };
      if (event != null) unawaited(planEvent(context, saved, event));
      final message = successMessage ??
          switch (change['action']) {
            'propose' => 'Arrangement suggested.',
            'join' => 'You joined the plan.',
            'decline' => 'You’re not joining this plan.',
            'agree' => 'Change agreed.',
            'confirm' => p.confirmed ? 'Change confirmed.' : 'Plan confirmed.',
            'keepCurrent' => 'Current arrangement kept.',
            'vote' => 'Film picks saved.',
            'chooseMovie' => 'Film chosen.',
            'addMovie' => 'Film suggestion added.',
            'missed' => 'Marked as not watching.',
            'cancel' => 'Plan cancelled.',
            _ => null,
          };
      if (message != null) _feedback(message);
      context.read<WatchRequestCache?>()?.rememberUnified(saved);
      await syncUnifiedPlanReminders(saved, widget.viewer.id);
      if (!mounted || !current) return saved;
      TabRefreshController.requestHomeRefresh();
      TabRefreshController.requestSocialRefresh();
      context.read<AuthProvider>().markChanged(ActivityArea.plans);
    } else if (mounted && current && data.error != null) {
      _feedback('Change not saved.', type: FlixieToastType.error);
    }
    return saved;
  }

  Future<void> _invite(UnifiedWatchPlan p) async {
    try {
      final rows = await widget.service.friends(widget.viewer.id);
      if (!mounted || !current) return;
      final friends = [
        for (final f in rows)
          if (f.friendUser != null && p.person(f.friendUser!.id) == null)
            WatchRequestUser(
                id: f.friendUser!.id,
                username: f.friendUser!.username,
                avatar: f.friendUser!.avatar,
                profileBadges: f.friendUser!.profileBadges)
      ];
      final selected = await showPlanSheet<PlanAudienceSelection>(
          context,
          widget.viewer.id,
          PlanPeopleSheet(
              friends: friends,
              groups: const [],
              initial: const PlanAudienceSelection('friends', {}, null),
              friendsOnly: true,
              limit: 21 - p.people.length));
      if (selected == null || !mounted || !current) return;
      final names = friends
          .where((f) => selected.friendIds.contains(f.id))
          .map((f) => f.displayName)
          .join(', ');
      final send = await showFlixiePromptSheet<bool>(
          context: context,
          builder: (ctx) => FlixiePromptSheetContent(
                  title: Text('Invite $names?'),
                  content: const Text(
                      'They’ll see the film, people, message and arrangements. Everyone else’s reply stays the same.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Back')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Send invitations'))
                  ]));
      if (mounted && current && send == true) {
        await _change({
          'action': 'inviteFriends',
          'friendIds': selected.friendIds.toList()
        }, successMessage: 'Invitations sent.', expected: p);
      }
    } catch (_) {
      if (mounted && current) {
        _feedback('Couldn’t load friends. Try again.',
            type: FlixieToastType.error);
      }
    }
  }

  Future<void> _link(UnifiedWatchPlan p) async {
    unawaited(planEvent(context, p, 'invite_preview'));
    final create = await showPlanSheet<bool>(
        context, widget.viewer.id, PlanLinkSheet(plan: p));
    if (!mounted || !current || create != true) return;
    late String token;
    final saved = await data.run(() async {
      final result = await widget.service.inviteLink(p);
      token = result.token;
      return result.plan;
    });
    if (!mounted || !current || saved == null) return;
    context.read<WatchRequestCache?>()?.rememberUnified(saved);
    await showPlanSheet<void>(
        context, widget.viewer.id, PlanLinkSheet(plan: saved, token: token));
  }

  Future<void> _people(UnifiedWatchPlan p) async {
    await showPlanSheet<void>(
        context,
        widget.viewer.id,
        PlanSheetFrame(
            title: 'People & replies',
            child: PlanSummaryRows(children: [
              for (final person in p.people)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: PlanAvatar(user: person.user),
                    title: Text(person.id == widget.viewer.id
                        ? 'You'
                        : person.user.displayName),
                    subtitle: Text(person.logged
                        ? 'Watch logged'
                        : person.missed
                            ? 'Couldn’t make it · no watch added'
                            : p.missedReporter(person.id) != null
                                ? '${p.person(p.missedReporter(person.id)!)?.user.displayName ?? 'A participant'} said they couldn’t make it'
                                : person.response == 'declined'
                                    ? 'Not joining · updates off'
                                    : person.response == 'pending'
                                        ? 'Invitation pending'
                                        : person.response == 'included'
                                            ? 'Recorded in an arranged plan'
                                            : p.proposal?.approvals
                                                        .contains(person.id) ==
                                                    true
                                                ? p.proposal?.schedule == null
                                                    ? 'Joined · flexible date'
                                                    : 'Joined · date agreed'
                                                : 'Joined'),
                    trailing: Icon(
                        person.response == 'pending'
                            ? Icons.schedule
                            : person.response == 'declined'
                                ? Icons.close
                                : Icons.check_circle_outline,
                        color: person.response == 'pending'
                            ? context.colors.warning
                            : context.colors.light))
            ])));
  }

  Future<void> _when(UnifiedWatchPlan p) async {
    final initial = p.proposal != null ? p.proposal!.schedule : p.schedule;
    final result = await showPlanSheet<PlanWhenSelection>(
        context,
        widget.viewer.id,
        PlanWhenSheet(
            initial: initial,
            actionLabel: p.solo ? 'Save suggestion' : 'Send suggestion',
            actionDescription: _proposalDescription(p)));
    if (!mounted || !current || result == null) return;
    final selected = result.schedule;
    final unchanged = initial == null && selected == null ||
        initial != null &&
            selected != null &&
            initial.dateOnly == selected.dateOnly &&
            (initial.dateOnly
                ? watchPlanCalendarDate(initial.at, dateOnly: true) ==
                    watchPlanCalendarDate(selected.at, dateOnly: true)
                : initial.at.isAtSameMomentAs(selected.at));
    if (unchanged) {
      _feedback('No changes to save.', type: FlixieToastType.info);
      return;
    }
    await _change({
      'action': 'propose',
      'id': const Uuid().v4(),
      'where': (p.proposal?.where ?? p.where).toJson(),
      'schedule': selected?.toJson()
    }, expected: p, successMessage: 'Date suggested.');
  }

  Future<void> _where(UnifiedWatchPlan p) async {
    final result = await showPlanSheet<PlanPlace>(
        context,
        widget.viewer.id,
        PlanWhereSheet(
            actionLabel: p.solo ? 'Save suggestion' : 'Send suggestion',
            actionDescription: _proposalDescription(p),
            initial: p.proposal?.where ?? p.where,
            people: p.people
                .where((x) => x.response != 'declined')
                .map((x) => x.user)
                .toList(),
            viewer: widget.viewer.id));
    if (!mounted || !current || result == null) return;
    if (mapEquals((p.proposal?.where ?? p.where).toJson(), result.toJson())) {
      _feedback('No changes to save.', type: FlixieToastType.info);
      return;
    }
    await _change({
      'action': 'propose',
      'id': const Uuid().v4(),
      'where': result.toJson(),
      'schedule':
          ((p.proposal != null ? p.proposal!.schedule : p.schedule))?.toJson()
    }, expected: p, successMessage: 'Location suggested.');
  }

  Future<void> _films(UnifiedWatchPlan p) async {
    final mine = p.person(widget.viewer.id)!;
    var votes = Set<int>.from(p.votes[widget.viewer.id] ?? []);
    final result = await showPlanSheet<Map<String, dynamic>>(
        context,
        widget.viewer.id,
        StatefulBuilder(
            builder: (context, setLocal) => PlanSheetFrame(
                title: 'Film',
                action: !p.closed &&
                        mine.going &&
                        p.films.length > 1 &&
                        !p.people.any((p) => p.logged)
                    ? FilledButton(
                        onPressed: () => Navigator.pop(context,
                            {'action': 'vote', 'movieIds': votes.toList()}),
                        child: Text(votes.isEmpty
                            ? 'Abstain from this vote'
                            : 'Save my picks'))
                    : null,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (p.films.length > 1) ...[
                        Text('${p.voted} of ${p.going.length} voted'),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                            value:
                                p.going.isEmpty ? 0 : p.voted / p.going.length),
                        const SizedBox(height: 12),
                        const Text(
                            'Pick any films you’d watch. Clear your picks to abstain. The organiser chooses the film.'),
                      ],
                      if (p.films.isEmpty)
                        const Text('No film yet. Suggest the first one.'),
                      if (!mine.going)
                        const Text(
                            'Join the plan before voting or suggesting a film.'),
                      PlanSummaryRows(children: [
                        for (final film in p.films)
                          Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Column(children: [
                                Row(children: [
                                  Expanded(
                                      child: PlanMovieLink(
                                          movieId: film.id,
                                          title: film.name,
                                          child: Row(children: [
                                            PlanPoster(film: film, width: 44),
                                            const SizedBox(width: 12),
                                            Expanded(
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                  Text(film.name,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleMedium),
                                                  if (film.runtime != null)
                                                    Text('${film.runtime} min'),
                                                  if (p.films.length > 1)
                                                    Text(
                                                        p
                                                                .voters(film.id)
                                                                .isEmpty
                                                            ? 'No picks yet'
                                                            : p
                                                                .voters(film.id)
                                                                .map((p) => p
                                                                    .user
                                                                    .displayName)
                                                                .join(', '),
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .bodyMedium),
                                                ])),
                                            const Icon(
                                                Icons.chevron_right_rounded),
                                          ]))),
                                  if (!p.closed &&
                                      p.films.length > 1 &&
                                      !p.people.any((x) => x.logged))
                                    Checkbox(
                                        semanticLabel: 'Pick ${film.name}',
                                        value: votes.contains(film.id),
                                        onChanged: mine.going
                                            ? (on) => setLocal(() {
                                                  if (on == true) {
                                                    votes.add(film.id);
                                                  } else {
                                                    votes.remove(film.id);
                                                  }
                                                })
                                            : null),
                                ]),
                                Align(
                                    alignment: Alignment.centerLeft,
                                    child: PlanTrailerButton(
                                        movieId: film.id,
                                        title: film.name,
                                        trailers: _trailers)),
                                if (!p.closed &&
                                    p.ownerId == widget.viewer.id &&
                                    p.selectedMovieId != film.id &&
                                    !p.people.any((x) => x.logged))
                                  Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                          onPressed: () => Navigator.pop(
                                                  context, {
                                                'action': 'chooseMovie',
                                                'movieId': film.id
                                              }),
                                          child:
                                              const Text('Choose final film'))),
                              ]))
                      ]),
                      if (mine.going &&
                          !p.closed &&
                          p.films.length < 5 &&
                          !p.people.any((x) => x.logged))
                        TextButton.icon(
                            onPressed: () =>
                                Navigator.pop(context, {'action': 'search'}),
                            icon: const Icon(Icons.add),
                            label: const Text('Suggest another film')),
                    ]))));
    if (!mounted || !current || result == null) return;
    if (result['action'] == 'search') {
      final movie = await showPlanSheet<MovieShort>(
          context,
          widget.viewer.id,
          MovieSearchSheet(
              title: 'Suggest a film',
              searchMovies: widget.service.searchMovies));
      if (mounted && current && movie != null) {
        await _change({'action': 'addMovie', 'movieId': movie.id}, expected: p);
      }
    } else {
      await _change(result, expected: p);
    }
  }

  Future<void> _log(UnifiedWatchPlan p, {bool alreadySeen = false}) async {
    var cinema = p.where.kind == 'cinema';
    var attendance = alreadySeen
        ? <String, String>{}
        : <String, String>{
            for (final person in p.going)
              person.id:
                  p.attendance[widget.viewer.id]?[person.id] ?? 'attended'
          };
    var saved = false;
    var writeReview = false;
    String? savedEntryId, savedWatchedAt;
    double? savedRating;
    bool? savedRecommended;
    MovieWatchEntry? savedWatch;
    await showMovieWatchLogSheet<void>(
        context: context,
        movieId: p.selectedMovieId,
        movieTitle: p.title,
        builder: (_) => SocialAccountSheet(
            viewer: widget.viewer.id,
            child: RewatchLogSheet(
                quickPlanWatch: alreadySeen,
                initialWatchedAt: alreadySeen
                    ? null
                    : p.sharedWatch?.watchedAt?.toIso8601String(),
                initialDateUnknown: !alreadySeen &&
                    p.sharedWatch != null &&
                    p.sharedWatch!.watchedAt == null,
                initialWatchedAtCinema: p.where.kind == 'cinema',
                planAttendance: alreadySeen || p.solo
                    ? null
                    : PlanAttendanceEditor(
                        plan: p,
                        viewer: widget.viewer.id,
                        onChanged: (v) => attendance = v),
                isPlanReview: true,
                movieTitle: p.title,
                showReviewOption: true,
                onReviewSelected: (value) => writeReview = value,
                onDetailsChanged: (d) => cinema = d.watchedAtCinema,
                onSubmit: (
                    {required watchedAt,
                    required rating,
                    required recommended,
                    required notes}) async {
                  if (!mounted || !current) {
                    throw StateError('Your account changed.');
                  }
                  final result = await data.run(
                      () => widget.service.log(p, {
                            'watchedAt': watchedAt,
                            'rating': rating?.round(),
                            'recommended': recommended,
                            'notes': notes,
                            'watchedAtCinema': cinema,
                            'attendance': attendance
                          }),
                      rethrowErrors: true);
                  if (result == null) {
                    throw StateError(data.error ?? 'Couldn’t save your watch.');
                  }
                  if (mounted &&
                      current &&
                      !p.person(widget.viewer.id)!.logged) {
                    unawaited(planEvent(context, result, 'logged'));
                    if (!p.complete && result.complete) {
                      unawaited(planEvent(context, result, 'completed'));
                    }
                  }
                  saved = true;
                  savedEntryId = result.person(widget.viewer.id)?.watchEntryId;
                  savedWatchedAt = watchedAt;
                  savedRating = rating;
                  savedRecommended = recommended;
                  if (savedEntryId != null) {
                    savedWatch = MovieWatchEntry(
                        id: savedEntryId!,
                        userId: widget.viewer.id,
                        movieId: p.selectedMovieId!,
                        removed: false,
                        watchedAt: watchedAt,
                        rating: rating,
                        recommended: recommended,
                        notes: notes,
                        watchedAtCinema: cinema);
                  }
                  if (mounted && current) {
                    context
                        .read<WatchSoonController?>()
                        ?.watchLogged(p.selectedMovieId!);
                    try {
                      MovieRatingPrivacy.instance.ratingSaved(widget.viewer.id,
                          p.selectedMovieId!, rating?.round());
                      context
                          .read<WatchRequestCache?>()
                          ?.rememberUnified(result);
                      await syncUnifiedPlanReminders(result, widget.viewer.id);
                      if (!mounted || !current) return;
                      context
                          .read<AuthProvider>()
                          .markWatchLogged(libraryUpdated: false, plans: true);
                      TabRefreshController.requestHomeRefresh();
                      TabRefreshController.requestSocialRefresh();
                    } catch (error, stackTrace) {
                      logger.w(
                          'Watch saved; plan follow-up refresh unavailable.',
                          error: error,
                          stackTrace: stackTrace);
                    }
                  }
                })));
    if (saved && writeReview && mounted && current && savedEntryId != null) {
      await showWatchEntryReviewSheet(context,
          userId: widget.viewer.id,
          movieId: p.selectedMovieId!,
          mediaTitle: p.title,
          mediaPoster: p.film?.poster,
          watchedAt: savedWatchedAt,
          watchEntryId: savedEntryId,
          rating: savedRating,
          recommended: savedRecommended);
    }
    if (saved && savedWatch != null && mounted && current) {
      await showWatchLogFeedback(context,
          entry: savedWatch!,
          title: p.title,
          posterPath: p.film?.poster,
          isCurrent: () => mounted && current,
          allowGuidance: !writeReview);
    }
  }

  Future<void> _review(UnifiedWatchPlan p) async {
    try {
      final watch = await widget.service.ownWatch(p, widget.viewer.id);
      if (!mounted || !current) return;
      if (watch == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Couldn’t load your watch. Refresh the plan and try again.')));
        return;
      }
      await showWatchEntryReviewSheet(context,
          userId: widget.viewer.id,
          movieId: watch.movieId,
          mediaTitle: p.title,
          mediaPoster: p.film?.poster,
          watchedAt: watch.watchedAt,
          watchEntryId: watch.id,
          rating: watch.rating,
          recommended: watch.recommended,
          initialTitle: watch.reviewTitle,
          initialBody: watch.reviewBody,
          initialContainsSpoilers: watch.reviewContainsSpoilers);
    } catch (error, stackTrace) {
      logger.w('Unable to open saved Watch Plan review.',
          error: error, stackTrace: stackTrace);
      if (mounted && current) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Couldn’t load your review. Your watch is saved. Try again.')));
      }
    }
  }

  Future<void> _options(UnifiedWatchPlan p, [String? direct]) async {
    final chosen = direct ??
        await showPlanSheet<String>(
            context,
            widget.viewer.id,
            PlanSheetFrame(
                title: 'Plan options',
                child: PlanSummaryRows(children: [
                  if (p.originalId != null)
                    ListTile(
                        title: const Text('Original invitation history'),
                        leading: const Icon(Icons.history),
                        onTap: () => Navigator.pop(context, 'original')),
                  if (!p.closed && p.ownerId == widget.viewer.id)
                    ListTile(
                        title: const Text('Cancel plan'),
                        leading: const Icon(Icons.event_busy),
                        onTap: () => Navigator.pop(context, 'cancel')),
                  if (!p.closed &&
                      p.ownerId != widget.viewer.id &&
                      p.person(widget.viewer.id)?.response != 'declined' &&
                      !p.arranged)
                    ListTile(
                        title: const Text('Leave plan'),
                        subtitle: const Text('Turn off further updates'),
                        leading: const Icon(Icons.person_remove_outlined),
                        onTap: () => Navigator.pop(context, 'leave')),
                ])));
    if (!mounted || !current) return;
    if (chosen == 'original') {
      context.push('/plans/${p.originalId}');
      return;
    }
    if (chosen == null) return;
    final confirm = await showFlixiePromptSheet<bool>(
        context: context,
        builder: (ctx) => FlixiePromptSheetContent(
                title: Text(chosen == 'cancel'
                    ? 'Cancel this plan?'
                    : 'Leave this plan?'),
                content: Text(chosen == 'cancel'
                    ? 'The plan closes for everyone. Existing diary entries stay saved.'
                    : 'You won’t receive further updates. Other people can keep their plan.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Keep plan')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(
                          chosen == 'cancel' ? 'Cancel plan' : 'Leave plan'))
                ]));
    if (mounted && current && confirm == true) {
      await _change({'action': chosen == 'cancel' ? 'cancel' : 'decline'},
          expected: p);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        appBar: AppBar(
            leading: const FlixieBackButton(),
            title: Text(widget.id == null ? 'Watch plans' : 'Watch plan'),
            actions: [
              if (widget.id == null)
                ContextGuideButton(guide: ContextGuide.plans, onStart: _create),
              if (data.plan != null)
                IconButton(
                    tooltip: 'Plan options',
                    onPressed: data.busy ? null : () => _options(data.plan!),
                    icon: const Icon(Icons.more_horiz))
            ]),
        body: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: FlixieAdaptiveContent(
                    child: RefreshIndicator(
                        onRefresh: data.load,
                        child: data.loading &&
                                data.plan == null &&
                                data.plans.isEmpty &&
                                widget.id != null
                            ? const Center(child: CircularProgressIndicator())
                            : widget.id == null
                                ? _hub()
                                : data.plan == null
                                    ? _error()
                                    : _detail(data.plan!))))),
      );
  Widget _error() => ListView(padding: const EdgeInsets.all(24), children: [
        Text(data.error ?? 'This plan is unavailable.'),
        TextButton(onPressed: data.load, child: const Text('Try again'))
      ]);
  Widget _hub() {
    final plans =
        data.plans.where((p) => p.isPastFor(widget.viewer.id) == past).toList();
    final earlier = legacy?.plans
            .where((p) =>
                !p.id.startsWith('unified:') && p.finishedForViewer == past)
            .toList() ??
        const [];
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          Text('A film with your people. Or just you.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.colors.light)),
          const SizedBox(height: 20),
          FilledButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Make a watch plan')),
          const SizedBox(height: 20),
          Wrap(spacing: 8, children: [
            FlixiePill.choice(
                label: const Text('Active'),
                selected: !past,
                onSelected: (_) => data.showPast(false)),
            FlixiePill.choice(
                label: const Text('Past'),
                selected: past,
                onSelected: (_) => data.showPast(true))
          ]),
          const SizedBox(height: 16),
          if (data.error != null) ...[
            Text(data.error!, style: TextStyle(color: context.colors.danger)),
            TextButton(
                onPressed: data.canLoadMore ? data.loadMore : data.load,
                child: const Text('Retry plans'))
          ],
          if (plans.isEmpty &&
              earlier.isEmpty &&
              data.error == null &&
              !data.loading &&
              !data.canLoadMore)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Text(past
                    ? 'Your finished plans will be here.'
                    : 'No plans yet. Choose a film and leave the rest flexible.')),
          for (final p in plans)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _planCard(p)),
          if (data.loading)
            const Center(child: CircularProgressIndicator())
          else if (data.canLoadMore && data.error == null)
            TextButton(
                onPressed: data.loadMore, child: const Text('Load more plans')),
          for (final p in earlier)
            Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _earlierPlanCard(p)),
          TextButton(
              onPressed: () => context.push('/watch-requests'),
              child: const Text('Earlier plan history')),
        ]);
  }

  Widget _planCard(UnifiedWatchPlan p) => WatchPlanListCard(
      key: ValueKey('watch-plan-${p.id}'),
      title: p.title,
      film: p.show ?? p.film ?? p.films.firstOrNull,
      company: p.company(widget.viewer.id),
      people: p.people
          .where((person) => person.response != 'declined')
          .map((person) => person.user)
          .toList(),
      status: p.sharedWatch != null
          ? planActualWatchLabel(context, p.sharedWatch!)
          : p.needsReply(widget.viewer.id)
              ? 'Needs your reply'
              : planScheduleLabel(p.displaySchedule),
      needsReply: p.needsReply(widget.viewer.id),
      onTap: () async {
        await context.push('/plans/${p.id}');
        if (mounted && current) await data.load();
      });

  Widget _earlierPlanCard(WatchPlanPreview p) => WatchPlanListCard(
      key: ValueKey('watch-plan-${p.id}'),
      title: p.title,
      film: MovieShort(id: 0, name: p.title, poster: p.posterPath),
      company: p.company,
      people: p.people,
      status: p.actualWatch != null
          ? planActualWatchLabel(context, p.actualWatch!)
          : p.needsReply
              ? 'Needs your reply'
              : planScheduleLabel(p.scheduledFor == null
                  ? null
                  : PlanSchedule(p.scheduledFor!, dateOnly: p.dateOnly)),
      needsReply: p.needsReply,
      onTap: () async {
        await context.push(p.route);
        if (mounted && current) await legacy?.load(force: true);
      });

  Widget _movieHeader(UnifiedWatchPlan p) {
    final film = p.film;
    final company = p.company(widget.viewer.id);
    final title = Text(p.title,
        style: Theme.of(context)
            .textTheme
            .headlineSmall
            ?.copyWith(fontWeight: FontWeight.w700));
    final heading = film == null
        ? title
        : PlanMovieLink(
            movieId: film.id,
            title: film.name,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(child: title),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  color: context.colors.primaryText),
            ]));
    final trailer = film == null
        ? const SizedBox.shrink()
        : PlanTrailerButton(
            movieId: film.id, title: film.name, trailers: _trailers);
    return LayoutBuilder(builder: (context, box) {
      // Give long titles the full row at large text sizes.
      final stacked =
          box.maxWidth - 106 < MediaQuery.textScalerOf(context).scale(155);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (stacked) ...[heading, const SizedBox(height: 12)],
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (p.show case final show?) ...[
            InkWell(
                onTap: () => context.push('/shows/${show.id}'),
                child: PlanPoster(film: show, width: 88)),
            const SizedBox(width: 18),
          ] else if (p.films.isNotEmpty) ...[
            if (film == null)
              InkWell(
                  onTap: data.busy ? null : () => _films(p),
                  child: PlanPoster(film: p.films.first, width: 88))
            else
              PlanMovieLink(
                  movieId: film.id,
                  title: film.name,
                  child: PlanPoster(film: film, width: 88)),
            const SizedBox(width: 18),
          ],
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                if (!stacked) heading else trailer,
                const SizedBox(height: 8),
                Text(company.isEmpty ? 'Your invitations' : company),
                const SizedBox(height: 12),
                Text(
                    p.arranged
                        ? 'Already arranged · recorded by ${p.person(p.ownerId)?.user.displayName ?? 'the organiser'}'
                        : p.solo
                            ? 'Your private plan'
                            : p.closed
                                ? 'Plan cancelled'
                                : p.person(widget.viewer.id)?.response ==
                                        'pending'
                                    ? 'You’re invited'
                                    : p.person(widget.viewer.id)?.response ==
                                                'declined' ||
                                            p.allDeclined
                                        ? 'Invitation declined'
                                        : p.confirmed &&
                                                p.confirmedFor.contains(
                                                    widget.viewer.id) &&
                                                p.hasTitle &&
                                                (p.going.length > 1 || p.solo)
                                            ? 'Plan confirmed'
                                            : p.pending > 0
                                                ? 'Awaiting replies'
                                                : p.films.isEmpty &&
                                                        p.show == null
                                                    ? 'Add a film later'
                                                    : 'Planning together',
                    style: TextStyle(color: context.colors.light)),
                if (!stacked) trailer,
              ])),
        ]),
      ]);
    });
  }

  Widget _detail(UnifiedWatchPlan p) {
    final me = p.person(widget.viewer.id)!,
        owner = p.ownerId == widget.viewer.id;
    final active = !p.closed && me.going;
    final watchedTogether = p.sharedWatch != null;
    final proposal = watchedTogether ? null : p.proposal;
    final canLog = active &&
        !me.logged &&
        !p.allDeclined &&
        (p.solo || p.going.length > 1 || p.arranged) &&
        p.selectedMovieId != null;
    final where = p.confirmed ? p.where : proposal?.where ?? p.where;
    final schedule = p.displaySchedule;
    final canInvite = owner &&
        active &&
        !p.arranged &&
        p.groupId == null &&
        p.people.length < 21 &&
        !p.people.any((x) => x.logged || x.missed);
    final calendar = p.confirmed &&
        p.confirmedFor.contains(me.id) &&
        p.schedule != null &&
        active &&
        !p.allDeclined &&
        !me.logged &&
        p.sharedWatch == null &&
        p.hasTitle &&
        !me.missed;
    final actual = p.sharedWatch;
    final actualName = actual == null
        ? null
        : p.person(actual.userId)?.user.displayName ?? 'Someone in your plan';
    return Column(children: [
      Expanded(
          child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
            if (!p.closed && !me.logged && !p.solo)
              Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                      me.response == 'pending'
                          ? '${p.person(p.ownerId)?.user.displayName ?? 'Your organiser'} invited you'
                          : me.response == 'declined'
                              ? 'Not this time.'
                              : p.allDeclined
                                  ? (p.people.length == 2
                                      ? '${p.people.last.user.displayName} can’t make it.'
                                      : 'Your guests can’t make it.')
                                  : p.show != null
                                      ? p.confirmed
                                          ? 'Plan confirmed'
                                          : 'Plan your night'
                                      : p.films.isEmpty
                                          ? 'Plan your night'
                                          : p.film == null
                                              ? 'What are we watching?'
                                              : p.confirmed &&
                                                      p.confirmedFor
                                                          .contains(me.id)
                                                  ? 'It’s a movie night!'
                                                  : owner &&
                                                          p.going.length == 1 &&
                                                          p.pending == 1
                                                      ? 'Over to ${p.people.firstWhere((p) => p.response == 'pending').user.displayName}.'
                                                      : p.declined > 0
                                                          ? 'Your night is still on.'
                                                          : 'Your movie night',
                      style: Theme.of(context).textTheme.headlineSmall)),
            PlanTicket(
                header: _movieHeader(p),
                details: PlanSummaryRows(children: [
                  PlanSummaryRow(
                      compact: true,
                      icon: Icons.calendar_today_outlined,
                      title: actual != null
                          ? planActualWatchLabel(context, actual)
                          : planScheduleLabel(schedule),
                      subtitle: actual != null
                          ? 'Logged by $actualName${me.logged ? '' : ' · suggested for your watch'}'
                          : schedule == null
                              ? 'Flexible · no start time'
                              : schedule.dateOnly
                                  ? 'Date only · no start time'
                                  : 'Your local time',
                      onTap:
                          actual == null && active && !data.busy && !me.logged
                              ? () => _when(p)
                              : null),
                  PlanSummaryRow(
                      compact: true,
                      icon: where.kind == 'cinema'
                          ? Icons.theaters_outlined
                          : Icons.home_outlined,
                      title: planPlaceLabel(
                          where, p.people.map((x) => x.user), widget.viewer.id),
                      subtitle: 'Where',
                      onTap:
                          !watchedTogether && active && !data.busy && !me.logged
                              ? () => _where(p)
                              : null)
                ])),
            if (proposal != null && p.confirmed) ...[
              const SizedBox(height: 20),
              Text('Proposed change',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(planScheduleLabel(proposal.schedule)),
              Text(planPlaceLabel(proposal.where, p.people.map((x) => x.user),
                  widget.viewer.id)),
              const SizedBox(height: 8),
              Text(
                  '${p.going.where((x) => proposal.approvals.contains(x.id)).length} of ${p.going.length} people joining agreed'),
              if (active)
                TextButton(
                    onPressed: data.busy
                        ? null
                        : () => _change({
                              'action': 'keepCurrent',
                              'proposalId': proposal.id
                            }),
                    child: const Text('Keep current arrangement'))
            ],
            if (p.note?.isNotEmpty == true)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(p.note!)),
            if (me.logged)
              Text('Your watch is logged',
                  style: Theme.of(context).textTheme.titleMedium),
            if (me.logged)
              PlanRecap(
                  plan: p,
                  me: me,
                  onShare: data.busy
                      ? null
                      : (enabled) => _change(
                          {'action': 'shareRating', 'enabled': enabled})),
            if (me.logged)
              FilledButton.icon(
                  onPressed: () => _create(p),
                  icon: const Icon(Icons.add),
                  label: const Text('Plan another night')),
            if (me.logged)
              TextButton(
                  onPressed: () async {
                    await context.push('/profile/diary');
                    if (mounted && current) await data.load();
                  },
                  child: const Text('View or rate my diary entry')),
            if (me.logged)
              TextButton(
                  onPressed: data.busy ? null : () => _review(p),
                  child: const Text('Write or edit review')),
            const SizedBox(height: 12),
            PlanSummaryRows(children: [
              PlanSummaryRow(
                  compact: true,
                  icon: Icons.people_outline,
                  title: p.solo
                      ? 'Just you'
                      : '${p.going.length} ${p.arranged ? 'included' : 'going'}${p.pending > 0 ? ' · ${p.pending} pending' : ''}${p.declined > 0 ? ' · ${p.declined} not joining' : ''}',
                  leading: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final person in p.people.take(2))
                      Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: PlanAvatar(user: person.user, size: 32))
                  ]),
                  subtitle: 'People & replies',
                  onTap: () => _people(p)),
              if (p.show case final show?)
                PlanSummaryRow(
                    compact: true,
                    icon: Icons.tv,
                    title: 'Show',
                    subtitle: show.name,
                    onTap: () => context.push('/shows/${show.id}'))
              else
                PlanSummaryRow(
                    compact: true,
                    icon: Icons.movie_outlined,
                    title: 'Film',
                    subtitle: p.selectedMovieId == null
                        ? p.films.isEmpty
                            ? 'Suggest a film'
                            : '${p.films.length} options · pick together'
                        : p.title,
                    onTap: data.busy ? null : () => _films(p)),
            ]),
            if (p.closed ||
                me.response == 'declined' ||
                p.allDeclined ||
                p.promptedBy.containsKey(me.id) ||
                p.arranged ||
                proposal != null && p.confirmed)
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(14)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            p.closed
                                ? 'Plan cancelled'
                                : me.response == 'declined'
                                    ? 'You’re not joining'
                                    : me.logged
                                        ? 'Diary entry saved'
                                        : p.promptedBy.containsKey(
                                                    widget.viewer.id) &&
                                                !me.missed
                                            ? 'Ready to log your watch?'
                                            : p.allDeclined
                                                ? 'Everyone else declined'
                                                : !p.hasTitle
                                                    ? 'Choose your film'
                                                    : p.confirmed
                                                        ? schedule == null
                                                            ? 'Joined · date to decide'
                                                            : 'Plan confirmed'
                                                        : me.response ==
                                                                'pending'
                                                            ? 'You’re invited'
                                                            : schedule == null
                                                                ? 'A date can wait'
                                                                : 'Agree the arrangement',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(p.closed
                            ? 'Your diary entries stay saved.'
                            : p.promptedBy.containsKey(widget.viewer.id) &&
                                    !me.logged &&
                                    !me.missed
                                ? '${p.person(p.promptedBy[widget.viewer.id]!)?.user.displayName ?? 'Someone in your plan'} added a rating. Log your own watch, or say you couldn’t make it.'
                                : me.response == 'declined'
                                    ? 'Updates are off. Rejoin explicitly if you change your mind.'
                                    : p.allDeclined
                                        ? 'Keep the invitation history. Save a separate solo copy if you still want to go.'
                                        : me.logged
                                            ? me.rated
                                                ? 'Others who attended are prompted to log. Their entries and ratings stay their own.'
                                                : 'Add your rating later to prompt the others who attended. Their diary entries stay their own.'
                                            : schedule == null
                                                ? 'You can choose a date later, or log your watch after you see the film.'
                                                : proposal != null &&
                                                        p.confirmed
                                                    ? 'The current arrangement stays in place while you review the proposed change.'
                                                    : p.arranged
                                                        ? 'This records a plan made outside Flixie. It doesn’t claim anyone accepted an invitation.'
                                                        : 'Everyone replies for themselves. The organiser confirms the final arrangement.'),
                      ])),
            if (canInvite) ...[
              if (!p.allDeclined)
                TextButton.icon(
                    onPressed: data.busy ? null : () => _invite(p),
                    icon: const Icon(Icons.person_add_alt),
                    label: Text(p.allDeclined
                        ? 'Invite someone else'
                        : 'Invite more friends')),
              if (!p.openInvite || p.people.length > 1 || p.linkActive)
                TextButton.icon(
                    onPressed: data.busy ? null : () => _link(p),
                    icon: const Icon(Icons.link),
                    label: Text(p.linkActive
                        ? 'Replace invitation link'
                        : 'Preview & share link')),
            ],
            if (owner && p.linkActive && !p.closed)
              TextButton(
                  onPressed: data.busy
                      ? null
                      : () => _change({'action': 'revokeInvite'},
                          successMessage: 'Link revoked.'),
                  child: const Text('Revoke invitation link')),
            if (active && p.groupId != null)
              TextButton(
                  onPressed: () =>
                      context.push('/groups/${p.groupId}?tab=chat'),
                  child: const Text('Group chat')),
            if (active &&
                !p.openInvite &&
                p.groupId == null &&
                p.going.length == 2 &&
                p.people.length == 2)
              TextButton(
                  onPressed: () => context.push(
                      '/chat/${p.going.firstWhere((x) => x.id != me.id).id}'),
                  child: const Text('Open chat')),
            if (actual != null && p.schedule != null)
              Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                      'Originally planned: ${planScheduleLabel(p.schedule)}',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.colors.light))),
            if (!me.previewOnly &&
                where.kind != 'cinema' &&
                where.kind != 'undecided' &&
                p.selectedMovieId != null)
              UnifiedPlanProviders(
                  key: ValueKey((p.selectedMovieId, where.kind, where.hostId)),
                  place: where,
                  movieId: p.selectedMovieId!,
                  viewer: widget.viewer.id,
                  service: widget.service,
                  people: p.people.map((x) => x.user).toList()),
            if (!me.previewOnly && !p.hostValid(proposal?.where ?? where))
              Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                      'The host hasn’t joined or has left. Choose someone joining before confirming.',
                      style: TextStyle(color: context.colors.warning))),
            if (active &&
                !me.logged &&
                !me.missed &&
                !p.allDeclined &&
                p.film != null &&
                (p.solo || p.going.length > 1))
              TextButton(
                  onPressed:
                      data.busy ? null : () => _change({'action': 'missed'}),
                  child: Text(p.schedule == null
                      ? 'I’m not watching this time'
                      : 'I didn’t make it')),
            if (p.originalId != null)
              TextButton.icon(
                  onPressed: () => context.push('/plans/${p.originalId}'),
                  icon: const Icon(Icons.history),
                  label: const Text('Original invitation history')),
            if (data.error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                  liveRegion: true,
                  child: Text(data.error!,
                      style: TextStyle(color: context.colors.danger))),
              TextButton(
                  onPressed: data.load,
                  child: const Text('Refresh current plan'))
            ],
          ])),
      if (!p.closed && !me.logged)
        SafeArea(
            top: false,
            child: Container(
                width: double.infinity,
                color: context.colors.background,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .36),
                    child: SingleChildScrollView(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          if (data.busy)
                            const LinearProgressIndicator(
                                semanticsLabel: 'Saving plan update'),
                          if (me.response == 'pending' ||
                              me.response == 'declined') ...[
                            FilledButton(
                                onPressed: data.busy
                                    ? null
                                    : () => _change({
                                          'action': 'join',
                                          if (p.confirmed && proposal == null)
                                            'agreeCurrent': true,
                                          'agreeProposalId': proposal?.id
                                        }),
                                child: Text(me.response == 'declined'
                                    ? me.previewOnly
                                        ? 'Rejoin to review details'
                                        : 'Rejoin & agree details'
                                    : (proposal == null
                                                ? schedule
                                                : proposal.schedule) ==
                                            null
                                        ? 'Join plan'
                                        : 'Join & agree date')),
                            if (me.response == 'pending' &&
                                (proposal == null
                                        ? schedule
                                        : proposal.schedule) !=
                                    null)
                              OutlinedButton(
                                  onPressed: data.busy
                                      ? null
                                      : () async {
                                          final joined = await _change({
                                            'action': 'join',
                                            'agreeProposalId': null
                                          });
                                          if (mounted &&
                                              current &&
                                              joined != null) {
                                            await _when(joined);
                                          }
                                        },
                                  child: const Text(
                                      'Join & suggest another date')),
                            if (me.response == 'pending')
                              TextButton(
                                  onPressed: data.busy
                                      ? null
                                      : () => _change({'action': 'decline'}),
                                  child: const Text('Not this time')),
                          ] else ...[
                            if (me.logged || watchedTogether)
                              const SizedBox.shrink()
                            else if (!p.hasTitle)
                              FilledButton(
                                  onPressed: data.busy ? null : () => _films(p),
                                  child: Text(p.films.isEmpty
                                      ? 'Add a film'
                                      : p.films.length == 1
                                          ? 'Choose final film'
                                          : 'Vote on films'))
                            else if (proposal != null &&
                                !proposal.approvals.contains(widget.viewer.id))
                              FilledButton(
                                  onPressed: data.busy
                                      ? null
                                      : () => _change({
                                            'action': 'agree',
                                            'proposalId': proposal.id
                                          }),
                                  child: Text(proposal.schedule == null
                                      ? 'Agree arrangement'
                                      : 'Agree this date'))
                            else if (p.confirmed &&
                                proposal == null &&
                                !p.arranged &&
                                !p.confirmedFor.contains(me.id))
                              FilledButton(
                                  onPressed: data.busy
                                      ? null
                                      : () => _change({
                                            'action': 'join',
                                            'agreeCurrent': true
                                          },
                                              expected: p,
                                              successMessage:
                                                  'Arrangement agreed.'),
                                  child: const Text(
                                      'Agree to current arrangement'))
                            else if (owner &&
                                !p.allDeclined &&
                                p.canConfirm &&
                                (!p.confirmed || proposal != null))
                              FilledButton(
                                  onPressed: !data.busy && p.canConfirm
                                      ? () => _change({
                                            'action': 'confirm',
                                            'proposalId': proposal?.id
                                          })
                                      : null,
                                  child: Text(proposal != null && p.confirmed
                                      ? 'Confirm change'
                                      : 'Confirm plan')),
                            if (calendar && proposal == null)
                              FilledButton.icon(
                                  icon: const Icon(Icons.calendar_month),
                                  label: const Text('Add to calendar'),
                                  onPressed: () async {
                                    await WatchCalendarService
                                        .addScheduledWatch(
                                            title: p.title,
                                            scheduledFor: p.schedule!.at,
                                            dateOnly: p.schedule!.dateOnly,
                                            location: planPlaceLabel(
                                                p.where,
                                                p.people.map((x) => x.user),
                                                widget.viewer.id));
                                  }),
                            if (owner && p.allDeclined && canInvite)
                              FilledButton(
                                  onPressed:
                                      data.busy ? null : () => _invite(p),
                                  child: const Text('Invite someone else')),
                            if (owner && p.allDeclined)
                              OutlinedButton(
                                  onPressed: data.busy
                                      ? null
                                      : () async {
                                          final copy = await data.run(() =>
                                              widget.service
                                                  .soloCopy(p, _soloDraftId));
                                          if (copy != null &&
                                              mounted &&
                                              current) {
                                            context.pushReplacement(
                                                '/plans/${copy.id}');
                                          }
                                        },
                                  child: const Text('Save a solo copy')),
                            if (owner && p.allDeclined)
                              TextButton(
                                  onPressed: data.busy
                                      ? null
                                      : () => _options(p, 'cancel'),
                                  child: const Text('Cancel this plan')),
                            if (owner &&
                                canInvite &&
                                p.openInvite &&
                                !p.linkActive &&
                                p.people.length == 1)
                              FilledButton(
                                  onPressed: data.busy ? null : () => _link(p),
                                  child: const Text('Preview invitation')),
                            if (canLog) ...[
                              const SizedBox(height: 8),
                              LayoutBuilder(builder: (context, box) {
                                final stacked = box.maxWidth <
                                    MediaQuery.textScalerOf(context).scale(310);
                                final width = stacked
                                    ? box.maxWidth
                                    : (box.maxWidth - 10) / 2;
                                return Wrap(
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      SizedBox(
                                          width: width,
                                          child: FilledButton(
                                              style: FilledButton.styleFrom(
                                                  minimumSize:
                                                      const Size(48, 48),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      vertical: 12,
                                                      horizontal: 8)),
                                              onPressed: data.busy
                                                  ? null
                                                  : () => _log(p,
                                                      alreadySeen: true),
                                              child: const Text('Already seen',
                                                  textAlign:
                                                      TextAlign.center))),
                                      SizedBox(
                                          width: width,
                                          child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(48, 48),
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      vertical: 12,
                                                      horizontal: 8)),
                                              onPressed: data.busy
                                                  ? null
                                                  : () => _log(p),
                                              child: const Text('Log my watch',
                                                  textAlign:
                                                      TextAlign.center))),
                                    ]);
                              })
                            ],
                            if (!owner &&
                                proposal != null &&
                                proposal.approvals.contains(widget.viewer.id))
                              const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                      'Waiting for the organiser to confirm',
                                      textAlign: TextAlign.center)),
                          ],
                        ]))))),
    ]);
  }
}

class PlanPoster extends StatelessWidget {
  const PlanPoster({super.key, required this.film, required this.width});
  final MovieShort film;
  final double width;
  @override
  Widget build(BuildContext context) {
    final path = film.poster;
    return SizedBox(
        width: width,
        height: width * 1.5,
        child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: path == null
                ? ColoredBox(
                    color: context.colors.surfaceElevated,
                    child: const Icon(Icons.movie_outlined))
                : CachedNetworkImage(
                    imageUrl: path.startsWith('http')
                        ? path
                        : 'https://image.tmdb.org/t/p/w342$path',
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => ColoredBox(
                        color: context.colors.surfaceElevated,
                        child: const Icon(Icons.movie_outlined)))));
  }
}
