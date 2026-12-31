import 'package:flutter/material.dart';
import 'package:flixie_app/features/friendship_films/presentation/pages/friendship_films_page.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_suggestion.dart';
import '../../models/close_friend_request.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';
import 'invite_friends_sheet.dart';
import 'recommendation_card.dart';

Future<void> showCloseFriends(BuildContext context) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  state.loadMembers(refresh: true);
  await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 580),
      builder: (sheet) => AccountPromptGuard(
          owner: owner,
          child: Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
            child: SafeArea(
                top: false,
                child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(sheet).height * .86),
                    child: _Manager(owner: owner))),
          )));
}

Future<void> _update(
    BuildContext context, Future<bool> Function() change) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  final saved = context.read<SavedForUsController?>();
  if (owner == null || state.busy) return;
  try {
    if (await change() && state.owner == owner) saved?.invalidate();
  } catch (_) {
    if (!context.mounted || state.owner != owner) return;
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text(
            'Couldn’t update Close Friends. Check the list and try again.')));
  }
}

Future<void> _confirm(BuildContext context, FriendshipUser person,
    {bool remove = false}) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  final legacy = state.wasSelected(person.id);
  final name = person.label;
  final title = remove
      ? (legacy
          ? 'Stop recommendations from $name?'
          : 'Remove $name from Close Friends?')
      : 'Ask $name to be Close Friends?';
  final message = remove
      ? (legacy
          ? 'You’ll still be friends. Their pending recommendations will disappear. Saved titles will stay on your Watchlist.'
          : 'You’ll still be friends. You’ll both lose access to shared features, pending recommendations and recap approvals. Your saved titles will stay on your Watchlist.')
      : 'We’ll send $name a request. Once they accept, you can recommend titles to each other and save things to watch together.\n\n$closeFriendMatchingInfo';
  final label = remove
      ? (legacy ? 'Stop recommendations' : 'Remove from Close Friends')
      : 'Send request';
  final yes = await showFlixiePromptSheet<bool>(
      context: context,
      maxWidth: 530,
      builder: (sheet) => AccountPromptGuard(
          owner: owner,
          child: FlixiePromptSheetContent(
              title: Text(title),
              content: Text(message),
              actions: [
                FilledButton(
                    style: remove
                        ? FilledButton.styleFrom(
                            backgroundColor: context.colors.danger,
                            foregroundColor: context.colors.background)
                        : null,
                    onPressed: () => Navigator.pop(sheet, true),
                    child: Text(label, textAlign: TextAlign.center)),
                OutlinedButton(
                    onPressed: () => Navigator.pop(sheet, false),
                    child: const Text('Cancel')),
              ])));
  if (yes != true ||
      !context.mounted ||
      state.owner != owner ||
      legacy != state.wasSelected(person.id)) {
    return;
  }
  await _update(
      context, () => remove ? state.remove(person) : state.invite(person));
}

class _RequestActions extends StatelessWidget {
  const _RequestActions(this.request);
  final CloseFriendRequest request;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    final id = request.person.id;
    if (state.changing == id) return const LinearProgressIndicator();
    VoidCallback? tap(CloseFriendDecision action) => state.busy
        ? null
        : () {
            // Accepting removes this row. Keep the route's overlay for the follow-up sheet.
            final route = ModalRoute.of(context);
            final overlay = Navigator.of(context, rootNavigator: true).overlay!;
            final owner = state.owner;
            _update(
                context,
                () => state.respond(request.id, id, action,
                        onRecommendation: (item) {
                      if (owner != null &&
                          owner == state.owner &&
                          overlay.mounted &&
                          route?.isCurrent == true) {
                        showInvitedRecommendation(overlay.context, owner, item);
                      }
                    }));
          };
    return Wrap(spacing: 8, runSpacing: 4, children: [
      if (request.hasRecommendation)
        Text(request.incoming
            ? '${request.person.label} wants to be your Close Friend and sent you a recommendation.'
            : 'Recommendation included. They’ll see it after accepting.'),
      if (request.incoming) ...[
        Text(closeFriendDecisionInfo(
            hasRecommendation: request.hasRecommendation)),
        FilledButton(
            onPressed: tap(CloseFriendDecision.accept),
            child: const Text('Accept')),
        TextButton(
            onPressed: tap(CloseFriendDecision.decline),
            child: const Text('Decline')),
      ] else
        OutlinedButton(
            onPressed: tap(CloseFriendDecision.cancel),
            child: const Text('Cancel request')),
    ]);
  }
}

/// Same account-scoped membership state on Friends and on a friend's profile.
class CloseFriendsEntry extends StatefulWidget {
  const CloseFriendsEntry({super.key, this.person, this.active = true});
  final FriendshipUser? person;
  final bool active;
  @override
  State<CloseFriendsEntry> createState() => _CloseFriendsEntryState();
}

class _CloseFriendsEntryState extends State<CloseFriendsEntry> {
  String? _loaded;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController?>();
    if (state == null ||
        state.owner == null ||
        !widget.active ||
        !TickerMode.valuesOf(context).enabled) {
      _loaded = null;
      return const SizedBox.shrink();
    }
    if (_loaded != state.owner) {
      _loaded = state.owner;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _loaded == state.owner) state.loadMembers(refresh: true);
      });
    }
    final person = widget.person;
    final selected = person != null && state.contains(person.id);
    final request = person == null ? null : state.requestFor(person.id);
    final count = state.members.length;
    final waiting = state.incoming.length;
    final failed = state.membersError != null;
    final ready = state.membersLoaded && !failed;
    String title = 'Close Friends';
    String subtitle;
    VoidCallback? tap;
    if (failed) {
      subtitle = 'Couldn’t load Close Friends. Tap to retry.';
      tap = () => state.loadMembers(refresh: true);
    } else if (!ready) {
      subtitle = 'Loading Close Friends…';
    } else if (person == null) {
      tap = () => showCloseFriends(context);
      subtitle = waiting > 0
          ? (waiting == 1
              ? '1 request to review'
              : '$waiting requests to review')
          : count == 0
              ? state.outgoing.isEmpty
                  ? 'Invite friends to recommend titles to each other.'
                  : 'Waiting for a response'
              : state.members.take(3).map((p) => p.label).join(', ') +
                  (count > 3 ? ' and ${count - 3} more' : '');
    } else if (request != null) {
      title = request.incoming ? 'Close Friends request' : 'Request sent';
      subtitle = request.incoming
          ? '${person.label} wants to be Close Friends with you.'
          : 'You’ll become Close Friends when ${person.label} accepts.';
    } else {
      title = selected ? 'Remove from Close Friends' : 'Add to Close Friends';
      subtitle = selected
          ? 'You can recommend titles to each other.'
          : 'Send ${person.label} a request to become Close Friends.';
      if (!state.busy) tap = () => _confirm(context, person, remove: selected);
    }
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Material(
            borderRadius: BorderRadius.circular(14),
            color: context.colors.surface,
            child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: tap,
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            Icon(
                                selected
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: context.colors.primaryText),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(title,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 3),
                                  Text(subtitle,
                                      style: TextStyle(
                                          color: context.colors.light,
                                          fontSize: 14)),
                                ])),
                            if (ready &&
                                person == null &&
                                (count > 0 || waiting > 0)) ...[
                              const SizedBox(width: 6),
                              Badge.count(
                                  count: waiting > 0 ? waiting : count,
                                  backgroundColor: context.colors.primaryText,
                                  textColor: context.colors.background)
                            ],
                            if (tap != null)
                              Icon(
                                  failed
                                      ? Icons.refresh_rounded
                                      : Icons.chevron_right_rounded,
                                  color: context.colors.primaryText),
                          ]),
                          if (ready && request != null) ...[
                            const SizedBox(height: 10),
                            _RequestActions(request)
                          ],
                          if (ready &&
                              person != null &&
                              state.wasSelected(person.id))
                            _PreviousGrant(person),
                        ])))));
  }
}

class _PreviousGrant extends StatelessWidget {
  const _PreviousGrant(this.person);
  final FriendshipUser person;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 6),
      Text(
          'You previously allowed ${person.label} to recommend titles to you.'),
      TextButton(
          onPressed:
              state.busy ? null : () => _confirm(context, person, remove: true),
          child: const Text('Stop recommendations')),
    ]);
  }
}

class _Manager extends StatefulWidget {
  const _Manager({required this.owner});
  final String owner;
  @override
  State<_Manager> createState() => _ManagerState();
}

class _ManagerState extends State<_Manager> {
  late Future<List<FriendshipUser>> _people = _fetch();
  Future<List<FriendshipUser>> _fetch() =>
      context.read<CloseFriendsController>().service.directory(widget.owner);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    final count = state.members.length;
    return Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                  child: SingleChildScrollView(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                    Row(children: [
                      Expanded(
                          child: Text('Close Friends',
                              style:
                                  Theme.of(context).textTheme.headlineSmall)),
                      IconButton(
                          tooltip: 'Close',
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context))
                    ]),
                    const SizedBox(height: 8),
                    const Text(
                        'Once a request is accepted, you’re both Close Friends. You can recommend titles to each other and plan what to watch together.'),
                    if (state.membersError != null)
                      TextButton.icon(
                          onPressed: () => state.loadMembers(refresh: true),
                          icon: const Icon(Icons.refresh),
                          label:
                              const Text('Couldn’t load Close Friends. Retry'))
                    else if (!state.membersLoaded)
                      const LinearProgressIndicator()
                    else ...[
                      if (state.incoming.isNotEmpty)
                        _requests(context, 'Requests', state.incoming),
                      if (state.outgoing.isNotEmpty)
                        _requests(context, 'Sent requests', state.outgoing),
                      const SizedBox(height: 14),
                      Text(
                          count == 1
                              ? '1 Close Friend'
                              : '$count Close Friends',
                          style: Theme.of(context).textTheme.titleMedium),
                      TextButton.icon(
                          onPressed: () => openFriendshipFilms(context),
                          icon: const Icon(Icons.local_movies_outlined),
                          label: const Text('Your friendship in films')),
                      FutureBuilder<List<FriendshipUser>>(
                          future: _people,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return TextButton.icon(
                                  onPressed: () =>
                                      setState(() => _people = _fetch()),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text(
                                      'Couldn’t load friends. Retry'));
                            }
                            if (!snapshot.hasData) {
                              return const LinearProgressIndicator();
                            }
                            final directory = {
                              for (final p in [
                                ...snapshot.requireData,
                                ...state.members,
                                ...state.legacy
                              ])
                                p.id: p
                            };
                            final people = directory.values
                                .where((p) => state.requestFor(p.id) == null)
                                .toList()
                              ..sort((a, b) {
                                if (state.contains(a.id) !=
                                    state.contains(b.id)) {
                                  return state.contains(a.id) ? -1 : 1;
                                }
                                return a.label
                                    .toLowerCase()
                                    .compareTo(b.label.toLowerCase());
                              });
                            if (directory.isEmpty) {
                              return const Text(
                                  'Add a friend on Flixie to get started.');
                            }
                            if (people.isEmpty) return const SizedBox.shrink();
                            return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (people
                                          .where((person) =>
                                              state.canInvite(person.id))
                                          .length >
                                      1)
                                    TextButton.icon(
                                        onPressed: state.busy
                                            ? null
                                            : () => showInviteFriends(
                                                context, people),
                                        icon: const Icon(
                                            Icons.group_add_outlined),
                                        label: const Text('Add several')),
                                  FriendSearchScope<FriendshipUser>(
                                      items: people,
                                      userOf: (p) => p,
                                      builder: (context, visible) => Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                for (final (i, person)
                                                    in visible.indexed) ...[
                                                  if (i > 0)
                                                    Divider(
                                                        height: 1,
                                                        color: context.colors
                                                            .tabBarBorder),
                                                  FriendIdentity(person,
                                                      action: _action(
                                                          state, person)),
                                                  if (state
                                                      .wasSelected(person.id))
                                                    _PreviousGrant(person),
                                                ]
                                              ]))
                                ]);
                          }),
                    ]
                  ]))),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done')),
            ]));
  }

  Widget _action(CloseFriendsController state, FriendshipUser person) {
    final selected = state.contains(person.id);
    final tap =
        state.busy ? null : () => _confirm(context, person, remove: selected);
    return Semantics(
        label: person.label,
        selected: selected,
        child: state.changing == person.id
            ? const SizedBox.square(
                dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
            : selected
                ? TextButton.icon(
                    onPressed: tap,
                    icon: Icon(Icons.check_circle_outline,
                        size: 18, color: context.colors.success),
                    label: const Text('Remove'))
                : OutlinedButton.icon(
                    onPressed: tap,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add')));
  }
}

Widget _requests(BuildContext context, String heading,
        Iterable<CloseFriendRequest> requests) =>
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Text(heading, style: Theme.of(context).textTheme.titleMedium),
      for (final (i, request) in requests.indexed) ...[
        if (i > 0) Divider(height: 1, color: context.colors.tabBarBorder),
        FriendIdentity(request.person, action: const SizedBox.shrink()),
        _RequestActions(request),
        if (context
            .read<CloseFriendsController>()
            .wasSelected(request.person.id))
          _PreviousGrant(request.person),
        const SizedBox(height: 10),
      ]
    ]);

Future<void> confirmCloseFriendRemoval(
        BuildContext context, FriendshipUser person) =>
    _confirm(context, person, remove: true);

Future<void> showCloseFriendInvites(BuildContext context,
    {String? personId}) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  await showFlixiePromptSheet<void>(
      context: context,
      maxWidth: 560,
      maxHeightFraction: .86,
      builder: (sheet) => AccountPromptGuard(
          owner: owner,
          child: Consumer<CloseFriendsController>(builder: (context, state, _) {
            bool visible(CloseFriendRequest request) =>
                personId == null || request.person.id == personId;
            final received = state.incoming.where(visible),
                sent = state.outgoing.where(visible);
            final previous = state.legacy.where(
                (p) => personId == null && state.requestFor(p.id) == null);
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text('Close Friend invites',
                            style: Theme.of(context).textTheme.headlineSmall)),
                    IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheet))
                  ]),
                  if (received.isEmpty && sent.isEmpty)
                    const Text('No pending invites.'),
                  if (received.isNotEmpty)
                    _requests(context, 'Received', received),
                  if (sent.isNotEmpty) _requests(context, 'Sent', sent),
                  if (previous.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text('Previous permissions',
                        style: Theme.of(context).textTheme.titleMedium),
                    for (final person in previous) ...[
                      FriendIdentity(person, action: const SizedBox.shrink()),
                      _PreviousGrant(person),
                    ]
                  ],
                ]);
          })));
}
