import 'dart:async';
import 'package:flixie_app/core/analytics/detail_source.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/core/utils/original_language.dart';
import 'widgets/pick_language_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'widgets/pick_group_availability.dart';
import 'widgets/pick_detail_section.dart';
import 'widgets/pick_fine_tune_sheet.dart';
import 'widgets/pick_services_card.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/settings/presentation/widgets/watch_providers_sheet.dart';
import 'widgets/pick_choice_tile.dart';
import 'widgets/pick_genre_sheet.dart';
export 'data/pick_for_us_service.dart';
export 'models/pick_for_us_result.dart';
import 'data/pick_for_us_service.dart';
import 'models/pick_for_us_result.dart';
import 'controllers/pick_people_controller.dart';
import 'widgets/pick_people_picker.dart';
import 'widgets/pick_result_card.dart';
import 'package:flixie_app/features/watchlist/domain/tonight_filters.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';

class PickForUsScreen extends StatelessWidget {
  const PickForUsScreen(
      {super.key,
      required this.userId,
      this.service,
      this.embedded = false,
      this.initialCompany = 'solo',
      this.initialFriendId,
      this.initialGroupId});
  final String userId;
  final PickForUsService? service;
  final bool embedded;
  final String initialCompany;
  final String? initialGroupId, initialFriendId;
  @override
  Widget build(BuildContext context) => _PickForUsFlow(
      key: ValueKey(
          (userId, service, initialCompany, initialGroupId, initialFriendId)),
      userId: userId,
      service: service,
      embedded: embedded,
      initialCompany: initialCompany,
      initialGroupId: initialGroupId,
      initialFriendId: initialFriendId);
}

class _PickForUsFlow extends StatefulWidget {
  const _PickForUsFlow(
      {super.key,
      required this.userId,
      this.service,
      required this.embedded,
      required this.initialCompany,
      this.initialFriendId,
      this.initialGroupId});
  final String userId;
  final PickForUsService? service;
  final bool embedded;
  final String initialCompany;
  final String? initialGroupId, initialFriendId;
  @override
  State<_PickForUsFlow> createState() => _PickForUsScreenState();
}

class _PickForUsScreenState extends State<_PickForUsFlow> {
  late final PickForUsService _service = widget.service ?? PickForUsService();
  final _scroll = ScrollController();
  late final _peopleController =
      PickPeopleController(userId: widget.userId, service: _service);
  List<Friendship> get _friends => _peopleController.friends;
  List<Group> get _groups => _peopleController.groups;
  String? _friendId, _groupId, _error;
  String _company = 'solo';
  WatchlistMood _mood = WatchlistMood.any;
  int _step = 0, _selectedPick = 0;
  int? _minutes;
  String _venue = 'streaming', _watching = 'together';
  bool _openToRent = false, _allowRewatches = false;
  bool _picking = false;
  final Set<String> _avoid = {};
  final Set<int> _shownIds = {};
  List<int> _genreIds = [];
  String _genreMatch = 'any';
  List<String> _originalLanguages = [];
  String get _languageLabel => _originalLanguages.isEmpty
      ? 'Any language'
      : _originalLanguages.map(originalLanguageLabel).join(' or ');
  final List<PickForUsResult> _passed = [];
  final List<PickForUsResult> _queue = [];
  PickForUsResponse? _result;
  bool get _solo => _company == 'solo';
  bool get _validCompany =>
      _solo ||
      (_company == 'friend'
          ? _friendId != null &&
              _friends.any((f) => f.friendUser?.id == _friendId)
          : _groupId != null &&
              _groups.any((g) =>
                  g.id == _groupId &&
                  (g.memberCount == null ||
                      (g.memberCount! >= 2 && g.memberCount! <= 12))));
  String get _genreLabel => _genreIds.isEmpty
      ? 'Any genre'
      : _genreIds
          .map((id) => pickGenres[id] ?? '$id')
          .join(_genreMatch == 'any' ? ' or ' : ' + ');
  Future<void> _chooseGenres() async {
    final selection = await showModalBottomSheet<(List<int>, String)>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        builder: (_) => PickGenreSheet(ids: _genreIds, match: _genreMatch));
    if (!mounted || selection == null) return;
    setState(() {
      _genreIds = selection.$1;
      _genreMatch = selection.$2;
    });
  }

  void _pass() {
    if (_result == null || _result!.choices.isEmpty) return;
    if (_queue.isEmpty) {
      _pick(different: true);
      return;
    }
    setState(() {
      _passed.add(_result!.choices[_selectedPick]);
      _result = PickForUsResponse([_queue.removeAt(0)], _result!.message,
          outcome: _result!.outcome, issues: _result!.issues);
      _selectedPick = 0;
    });
    _top();
  }

  void _undo() {
    if (_passed.isEmpty) return;
    setState(() {
      _queue.insert(0, _result!.choices[_selectedPick]);
      _result = PickForUsResponse([_passed.removeLast()], _result!.message,
          outcome: _result!.outcome, issues: _result!.issues);
      _selectedPick = 0;
    });
    _top();
  }

  String get _companyLabel {
    if (_solo) return 'Just me';
    if (_company == 'friend') {
      for (final f in _friends) {
        if (f.friendUser?.id == _friendId) {
          return 'With ${f.friendUser!.displayName}';
        }
      }
      return 'Choose a friend';
    }
    for (final g in _groups) {
      if (g.id == _groupId) return g.name;
    }
    return 'Choose a group';
  }

  @override
  void initState() {
    super.initState();
    _company = switch (widget.initialCompany) {
      'friend' => 'friend',
      'group' => 'group',
      _ => 'solo',
    };
    _groupId = _company == 'group' ? widget.initialGroupId : null;
    _friendId = _company == 'friend' ? widget.initialFriendId : null;
    _peopleController.addListener(_peopleChanged);
    EndorsementChanges.instance.addListener(_friendshipChanged);
    if (!_solo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_peopleController.load(_company));
      });
    }
  }

  @override
  void dispose() {
    EndorsementChanges.instance.removeListener(_friendshipChanged);
    _scroll.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  int _endorsementRevision = 0;
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _visible) {
          unawaited(context.read<AnalyticsController?>()?.pickerOpened());
        }
      });
    }
    _visible = visible;
  }

  void _friendshipChanged() {
    if (!mounted || EndorsementChanges.instance.viewerId != widget.userId) {
      return;
    }
    _endorsementRevision++;
    setState(() {
      _result = null;
      _queue.clear();
      _passed.clear();
    });
  }

  void _peopleChanged() {
    if (mounted) setState(() {});
  }

  void _top() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _back() {
    if (_picking) {
      if (widget.embedded) {
        context.go('/');
      } else {
        _close();
      }
      return;
    }
    if (_result != null) {
      setState(() {
        _result = null;
        _error = null;
        _step = 1;
      });
    } else if (_step > 0) {
      setState(() {
        _step = 0;
        _error = null;
      });
    } else {
      if (widget.embedded) {
        context.go('/');
      } else {
        _close();
      }
    }
    _top();
  }

  void _startOver() {
    setState(() {
      _friendId = _groupId = _error = null;
      _company = 'solo';
      _mood = WatchlistMood.any;
      _step = _selectedPick = 0;
      _minutes = null;
      _venue = 'streaming';
      _watching = 'together';
      _openToRent = _allowRewatches = false;
      _avoid.clear();
      _shownIds.clear();
      _genreIds = [];
      _genreMatch = 'any';
      _originalLanguages = [];
      _passed.clear();
      _queue.clear();
      _result = null;
    });
    _top();
  }

  Future<void> _pick({bool different = false}) async {
    if (_picking || !_validCompany) return;
    if (different && _shownIds.length >= 60) {
      setState(() => _error =
          'You’ve explored 60 films. Change your preferences to start a fresh search.');
      return;
    }
    setState(() {
      _picking = true;
      _error = null;
    });
    final endorsementRevision = _endorsementRevision;
    final excluded = different ? Set<int>.of(_shownIds) : <int>{};
    try {
      final response = await _service.pick(
        friendId: _company == 'friend' ? _friendId : null,
        groupId: _company == 'group' ? _groupId : null,
        maxMinutes: _minutes,
        mood: _mood.id,
        avoid: Set.of(_avoid),
        excludeMovieIds: excluded,
        genreIds: List.of(_genreIds),
        genreMatch: _genreMatch,
        originalLanguages: _originalLanguages,
        allowRewatches: _allowRewatches,
        venue: _venue,
        watching: _solo || _venue == 'cinema' ? 'together' : _watching,
        openToRent: _venue == 'streaming' &&
            (_solo || _watching == 'together') &&
            _openToRent,
      );
      if (!mounted || endorsementRevision != _endorsementRevision) return;
      // Also filter locally while an older server rolls forward to the optional field.
      final fresh = response.choices
          .where((c) => !excluded.contains(c.movie.id))
          .take(different ? (60 - _shownIds.length).clamp(0, 3) : 3)
          .toList();
      setState(() {
        if (different && fresh.isEmpty) {
          _error =
              'No different films matched this time. Your previous picks are still here. Change your preferences to widen the search.';
        } else {
          if (!different) _shownIds.clear();
          _shownIds.addAll(fresh.map((c) => c.movie.id));
          if (!different) {
            _passed.clear();
            _queue.clear();
          } else if (_result?.choices.isNotEmpty == true) {
            _passed.add(_result!.choices[_selectedPick]);
          }
          _queue.addAll(fresh.skip(1));
          _result = PickForUsResponse(fresh.take(1).toList(), response.message,
              outcome: response.outcome, issues: response.issues);
          _selectedPick = 0;
        }
      });
      unawaited(context.read<AnalyticsController?>()?.pickerResultsReturned(
          company: _company, venue: _venue, resultCount: fresh.length));
      _top();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is ApiException &&
                error.statusCode >= 400 &&
                error.statusCode < 500
            ? error.message
            : 'Couldn’t find your picks. Your choices are saved—please try again.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _plan(PickForUsResult pick) async {
    await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: context.colors.surface,
        builder: (sheetContext) => SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .9,
            child: MovieWatchRequestSheet(
                movieId: pick.movie.id,
                movieTitle: pick.movie.name,
                moviePoster: pick.movie.poster,
                requesterId: widget.userId,
                friends: _friends,
                initialCinema: _venue == 'cinema',
                initialFriendId: _friendId,
                initialGroupId: _groupId,
                initialGroupMode: _groupId != null,
                onSuccess: () {
                  if (mounted) {
                    unawaited(context
                        .read<AnalyticsController?>()
                        ?.pickerChoiceMade(
                            company: _company,
                            venue: _venue,
                            action: 'plan_created'));
                    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
                        type: FlixieToastType.success,
                        content: const Text('Watch Plan created'),
                        action: SnackBarAction(
                            label: 'View plans',
                            onPressed: () {
                              if (mounted) context.push('/plans');
                            })));
                  }
                },
                // Send failures are displayed with the preserved draft in the composer.
                onError: () {})));
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Semantics(
            header: true,
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontSize: 16, fontWeight: FontWeight.w700))),
      );
  Widget _note(String text) => Text(text,
      style:
          TextStyle(fontSize: 14, color: context.colors.medium, height: 1.5));
  Widget _primary(String label, VoidCallback? action, {bool busy = false}) =>
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              backgroundColor: _result == null
                  ? const Color(0xff7542ff)
                  : const Color(0xffb694f5),
              foregroundColor:
                  _result == null ? Colors.white : const Color(0xff181323),
              textStyle:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
          child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                if (busy)
                  const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                Text(label, textAlign: TextAlign.center),
              ]),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop:
            !widget.embedded && (_picking || (_step == 0 && _result == null)),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          backgroundColor: context.colors.background,
          appBar: AppBar(
              backgroundColor: context.colors.background,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              leading: widget.embedded && _step == 0 && _result == null
                  ? null
                  : BackButton(onPressed: _back),
              centerTitle: true,
              title: Text(_solo ? 'Pick for me' : 'Pick together',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              actions: [
                IconButton(
                    tooltip:
                        widget.embedded ? 'Start a new pick' : 'Close picker',
                    onPressed: widget.embedded
                        ? (_picking ? null : _startOver)
                        : _close,
                    icon: Icon(widget.embedded ? Icons.refresh : Icons.close)),
              ]),
          body: SafeArea(
              child: Center(
                  child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(children: [
              Expanded(
                  child: AbsorbPointer(
                      absorbing: _picking,
                      child: ListView(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        children: [
                          if (_result == null) ...[
                            if (_step == 0)
                              ..._moodStep()
                            else
                              ..._eveningStep(),
                          ] else
                            ..._results(),
                        ],
                      ))),
              _footer(),
            ]),
          ))),
        ),
      );

  Widget _summary({bool edit = false}) => Material(
      color: context.colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.colors.tabBarBorder)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: context.colors.tabBarBorder)),
        leading: Icon(Icons.layers_outlined, color: context.colors.secondary),
        title: Text(
            edit
                ? '${_mood == WatchlistMood.any ? 'Any mood' : _mood.label} · $_genreLabel'
                : 'Genre',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: edit
            ? null
            : Text(_genreLabel, style: const TextStyle(fontSize: 14)),
        trailing: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [Text('Edit'), Icon(Icons.chevron_right)]),
        onTap: edit
            ? () {
                setState(() {
                  _result = null;
                  _step = 0;
                });
                _top();
              }
            : _chooseGenres,
      ));
  List<Widget> _moodStep() => [
        const Text('What do you fancy?',
            style: TextStyle(
                fontSize: 28, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        _note('Pick a mood, a genre, or leave both open.'),
        const SizedBox(height: 20),
        PickChoiceTile(
            label: 'Keep my options open',
            subtitle: 'Find something great based on everything below.',
            selected: _mood == WatchlistMood.any,
            icon: Icons.radio_button_checked,
            onTap: () => setState(() => _mood = WatchlistMood.any)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final columns = constraints.maxWidth < 320 ||
                  MediaQuery.textScalerOf(context).scale(14) > 22
              ? 1
              : 2;
          const icons = [
            Icons.sentiment_satisfied_outlined,
            Icons.movie_outlined,
            Icons.wb_sunny_outlined,
            Icons.landscape_outlined,
            Icons.weekend_outlined,
            Icons.favorite_border,
            Icons.lightbulb_outline,
            Icons.nightlight_outlined
          ];
          const iconColors = [
            Color(0xffffca61),
            Color(0xffff6d85),
            Color(0xffffca61),
            Color(0xff69dbbd),
            Color(0xffb694f5),
            Color(0xffff6d85),
            Color(0xffffca61),
            Color(0xffe7e4f1)
          ];
          final moods = [
            WatchlistMood.funny,
            WatchlistMood.gripping,
            WatchlistMood.cozy,
            WatchlistMood.escape,
            WatchlistMood.switchOff,
            WatchlistMood.moving,
            WatchlistMood.challenged,
            WatchlistMood.scared
          ];
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < moods.length; i++)
              SizedBox(
                  width: (constraints.maxWidth - (columns - 1) * 10) / columns,
                  child: PickChoiceTile(
                      label: moods[i].label,
                      selected: _mood == moods[i],
                      icon: icons[i],
                      iconColor: iconColors[i],
                      onTap: () => setState(() => _mood = moods[i]))),
          ]);
        }),
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
        _summary(),
        const SizedBox(height: 8),
        _note('Mood is how it feels. Genre is the kind of story.'),
      ];

  Future<void> _chooseLanguage() async {
    final selection = await showModalBottomSheet<List<String>>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        builder: (sheetContext) => Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
            child: PickLanguageSheet(selected: _originalLanguages)));
    if (!mounted || selection == null) return;
    setState(() {
      _originalLanguages = selection;
      _error = null;
    });
  }

  Future<void> _fineTune() async {
    final selection = await showModalBottomSheet<(Set<String>, bool, bool)>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: context.colors.surface,
        builder: (_) => PickFineTuneSheet(
            avoid: _avoid,
            rewatches: _allowRewatches,
            rentals: _openToRent,
            canRent:
                _venue == 'streaming' && (_solo || _watching == 'together')));
    if (!mounted || selection == null) return;
    setState(() {
      _avoid
        ..clear()
        ..addAll(selection.$1);
      _allowRewatches = selection.$2;
      _openToRent = selection.$3;
    });
  }

  Widget _choiceRow(List<Widget> choices) =>
      LayoutBuilder(builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
        final columns = largeText
            ? 1
            : constraints.maxWidth < 330 && choices.length > 2
                ? 2
                : choices.length;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final choice in choices)
            SizedBox(
                width: (constraints.maxWidth - (columns - 1) * 8) / columns,
                child: choice),
        ]);
      });

  List<Widget> _eveningStep() => [
        const Text('Your evening',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        _note('Just a few final details.'),
        const SizedBox(height: 18),
        _summary(edit: true),
        _heading('Who’s watching?'),
        _choiceRow([
          for (final entry in {
            'solo': 'Just me',
            'friend': 'Friend',
            'group': 'Group'
          }.entries)
            PickChoiceTile(
                compact: true,
                label: entry.value,
                selected: _company == entry.key,
                icon: entry.key == 'solo'
                    ? Icons.person_outline
                    : entry.key == 'friend'
                        ? Icons.people_outline
                        : Icons.groups_outlined,
                onTap: () => setState(() {
                      _company = entry.key;
                      _error = null;
                      _peopleController.load(_company);
                    })),
        ]),
        if (!_solo) ..._people(),
        _heading('How much time?'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final minutes in <int?>[90, 120, 180, null])
            Semantics(
                selected: _minutes == minutes,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      backgroundColor: _minutes == minutes
                          ? const Color(0xffb694f5)
                          : context.colors.surface,
                      foregroundColor: _minutes == minutes
                          ? const Color(0xff181323)
                          : Theme.of(context).colorScheme.onSurface,
                      side: BorderSide(
                          color: _minutes == minutes
                              ? const Color(0xffb694f5)
                              : context.colors.tabBarBorder),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      textStyle: TextStyle(
                          fontSize: 14,
                          fontWeight: _minutes == minutes
                              ? FontWeight.w700
                              : FontWeight.w500)),
                  onPressed: () => setState(() => _minutes = minutes),
                  child: Text(minutes == null
                      ? 'Any length'
                      : minutes == 90
                          ? '1½ hours'
                          : '${minutes ~/ 60} hours'),
                )),
        ]),
        _heading('Where?'),
        _choiceRow([
          PickChoiceTile(
              compact: true,
              label: 'At home',
              icon: Icons.home_outlined,
              selected: _venue == 'streaming',
              onTap: () => setState(() => _venue = 'streaming')),
          PickChoiceTile(
              compact: true,
              label: 'Cinema',
              icon: Icons.chair_outlined,
              selected: _venue == 'cinema',
              onTap: () => setState(() => _venue = 'cinema')),
        ]),
        if (!_solo && _venue == 'streaming') ...[
          _heading('How are you watching?'),
          PickChoiceTile(
              compact: true,
              outlineSelection: true,
              icon: _watching == 'together'
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              iconColor: const Color(0xffb694f5),
              label: 'Together',
              subtitle: 'At the same place',
              selected: _watching == 'together',
              onTap: () => setState(() => _watching = 'together')),
          const SizedBox(height: 8),
          PickChoiceTile(
              compact: true,
              outlineSelection: true,
              icon: _watching == 'separately'
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              iconColor: const Color(0xffb694f5),
              label: 'Separately',
              subtitle: 'A service everyone has, in each viewer’s country',
              selected: _watching == 'separately',
              onTap: () => setState(() => _watching = 'separately')),
        ],
        const SizedBox(height: 12),
        if (_venue == 'cinema')
          _note(
              'Current releases in your saved country. Check local showtimes; allow time for adverts and trailers.')
        else
          PickServicesCard(
              userId: widget.userId,
              service: _service,
              region:
                  context.watch<AuthProvider?>()?.dbUser?.countryAbbreviation,
              onChange: () => showWatchProvidersSetup(context)),
        if (_venue == 'streaming' && (_solo || _watching == 'together'))
          SwitchListTile.adaptive(
              dense: true,
              visualDensity: VisualDensity.compact,
              contentPadding: EdgeInsets.zero,
              title: const Text('Include paid rentals',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: const Text('Rentals clearly labelled',
                  style: TextStyle(fontSize: 14)),
              value: _openToRent,
              onChanged: (v) => setState(() => _openToRent = v)),
        SwitchListTile.adaptive(
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: EdgeInsets.zero,
            title: const Text('Include films I’ve seen',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            value: _allowRewatches,
            onChanged: (v) => setState(() => _allowRewatches = v)),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.language_outlined),
            title: const Text('Original language',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(_languageLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: _chooseLanguage),
        const SizedBox(height: 8),
        Material(
            color: context.colors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: context.colors.tabBarBorder)),
            child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: context.colors.tabBarBorder)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                leading: const Icon(Icons.block_outlined),
                title: const Text('Anything to avoid?',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(_avoid.isEmpty
                    ? 'None selected'
                    : '${_avoid.length} selected'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _fineTune)),
      ];

  List<Widget> _people() => [
        PickPeoplePicker(
            key: ValueKey(_company),
            company: _company,
            friends: _friends,
            groups: _groups,
            loading: _peopleController.loading(_company),
            error: _peopleController.error(_company),
            friendId: _friendId,
            groupId: _groupId,
            onRetry: () => _peopleController.load(_company),
            onFriend: (id) => setState(() {
                  _friendId = id;
                  _error = null;
                  _groupId = null;
                }),
            onGroup: (id) => setState(() {
                  _groupId = id;
                  _error = null;
                  _friendId = null;
                }))
      ];

  void _openFilm(PickForUsResult pick) {
    unawaited(context.read<AnalyticsController?>()?.pickerChoiceMade(
        company: _company, venue: _venue, action: 'view_film'));
    context.push(movieDetailPath(pick.movie.id, source: DetailSource.pick));
  }

  List<Widget> _results() {
    final choices = _result!.choices;
    final groupId = _groupId;
    if (choices.isEmpty) {
      return [
        const Text('No matches for these preferences',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        _note(
            '$_languageLabel · $_genreLabel · ${_minutes == null ? 'Any length' : 'Up to $_minutes min'}'),
        _note(_result!.outcome == 'availability_unavailable'
            ? 'Viewing options couldn’t be checked. Try again before changing your preferences.'
            : _result!.outcome == 'incomplete'
                ? 'The search isn’t complete yet. Try checking again.'
                : _result!.outcome == 'no_matches'
                    ? _venue == 'cinema'
                        ? 'No current cinema candidates matched all these preferences.'
                        : 'No matches were found in the checked catalogue with these preferences and your saved services${_openToRent ? ' or rental options' : ''}. Try changing your services or genre, or include films you’ve seen.'
                    : 'Try a different mood or viewing preference. Your exclusions haven’t been relaxed.'),
        if (_result!.message != null && _result!.outcome != 'no_matches')
          _note(_result!.message!),
      ];
    }
    return [
      Material(
          color: context.colors.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: context.colors.tabBarBorder)),
          child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              leading: const Icon(Icons.movie_filter_outlined,
                  color: Color(0xffb694f5), size: 22),
              title: Text(
                  '${_originalLanguages.isEmpty ? '' : '$_languageLabel · '}$_companyLabel · ${_genreIds.isEmpty ? (_mood == WatchlistMood.any ? 'Any mood' : _mood.label) : _genreLabel} · ${_minutes == null ? 'Any length' : 'Up to $_minutes min'}',
                  style: const TextStyle(fontSize: 12, height: 1.4)),
              trailing: const Text('Edit',
                  style: TextStyle(fontSize: 13, color: Color(0xffb694f5))),
              onTap: _back)),
      const SizedBox(height: 22),
      Text(_solo ? 'Tonight’s pick' : 'Your pick together',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 20),
      PickResultCard(
          pick: choices[_selectedPick],
          onOpen: _picking ? null : () => _openFilm(choices[_selectedPick]),
          solo: _solo,
          groupAvailability: _company == 'group' &&
                  groupId != null &&
                  choices[_selectedPick].viewers.isNotEmpty
              ? PickGroupAvailability(
                  key: ValueKey((widget.userId, groupId)),
                  viewers: choices[_selectedPick].viewers,
                  rule: choices[_selectedPick].availabilityRule,
                  groupName: _companyLabel,
                  userId: widget.userId,
                  loadMembers: () => _service.groupMembers(groupId),
                  loadProviderLogos: _service.providerLogos)
              : null,
          viewerLabels: {
            widget.userId: 'You',
            for (final friend in _friends)
              if (friend.friendUser != null)
                friend.friendUser!.id: friend.friendUser!.displayName
          }),
      if (_result!.issues.isNotEmpty || _result!.message?.isNotEmpty == true)
        PickDetailSection(
            title: 'About this search',
            icon: Icons.info_outline,
            children: [
              if (_result!.issues.isNotEmpty)
                _note(
                    'We found a viewing option for this film. Some other films couldn’t be fully checked.'),
              if (_result!.message?.isNotEmpty == true)
                Padding(
                    padding:
                        EdgeInsets.only(top: _result!.issues.isEmpty ? 0 : 10),
                    child: _note(_result!.message!)),
            ]),
      Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextButton.icon(
                onPressed: _picking ? null : _back,
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Change preferences',
                    style: TextStyle(fontSize: 14))),
          )),
    ];
  }

  Widget _footer() {
    final hasResults = _result != null;
    return Container(
      decoration: BoxDecoration(
          color: context.colors.background,
          border: Border(top: BorderSide(color: context.colors.tabBarBorder))),
      child: SafeArea(
          top: false,
          child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .4),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (_error != null)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Semantics(
                            liveRegion: true,
                            child: Text(_error!,
                                style:
                                    TextStyle(color: context.colors.danger)))),
                  if (_picking)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                            liveRegion: true,
                            child: Text(
                                'Checking your taste, time and viewing options…',
                                textAlign: TextAlign.center,
                                style:
                                    TextStyle(color: context.colors.medium)))),
                  if (!hasResults && _step == 0)
                    _primary('Continue', () {
                      setState(() => _step = 1);
                      _top();
                    })
                  else if (!hasResults)
                    _primary(
                        _picking
                            ? 'Finding your picks…'
                            : _validCompany
                                ? (_solo ? 'Find my film' : 'Find our film')
                                : (_company == 'friend'
                                    ? 'Choose a friend to continue'
                                    : 'Choose a group to continue'),
                        _picking || !_validCompany ? null : () => _pick(),
                        busy: _picking)
                  else ...[
                    if (_result!.choices.isNotEmpty) ...[
                      _primary(
                          _solo ? 'View film' : 'Make a Watch Plan',
                          _picking
                              ? null
                              : () {
                                  final pick = _result!.choices[_selectedPick];
                                  if (_solo) {
                                    _openFilm(pick);
                                  } else {
                                    _plan(pick);
                                  }
                                }),
                      const SizedBox(height: 8),
                      SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  foregroundColor:
                                      Theme.of(context).colorScheme.onSurface,
                                  backgroundColor: context.colors.surface,
                                  side: BorderSide(
                                      color: context.colors.tabBarBorder),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12))),
                              onPressed: _picking ? null : _pass,
                              child: Text(_picking
                                  ? 'Finding different films…'
                                  : 'Not tonight'))),
                      if (_passed.isNotEmpty)
                        TextButton(
                            onPressed: _picking ? null : _undo,
                            child: const Text('Undo')),
                    ] else ...[
                      _primary('Change preferences', _picking ? null : _back),
                      TextButton(
                          onPressed: _picking ? null : () => _pick(),
                          child: Text(_picking ? 'Checking…' : 'Try again')),
                    ],
                  ],
                ]),
              ))),
    );
  }
}
