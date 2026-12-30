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
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';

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

Future<void> toggleCloseFriend(
    BuildContext context, FriendshipUser person) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  final remove = state.contains(person.id);
  if (remove) {
    final yes = await showFlixiePromptSheet<bool>(
        context: context,
        maxWidth: 530,
        builder: (sheet) => AccountPromptGuard(
            owner: owner,
            child: FlixiePromptSheetContent(
                title: Text('Remove ${person.label}?'),
                content: Text(
                    'You’ll still be friends. ${person.label} won’t be able to send you new recommendations. Their pending suggestions will disappear. Your shared film history will close and recap approvals will be cleared. Your saved titles will stay.'),
                actions: [
                  FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: context.colors.danger,
                          foregroundColor: context.colors.background),
                      onPressed: () => Navigator.pop(sheet, true),
                      child: const Text('Remove from Close Friends',
                          textAlign: TextAlign.center)),
                  OutlinedButton(
                      onPressed: () => Navigator.pop(sheet, false),
                      child: const Text('Cancel')),
                ])));
    if (yes != true || !context.mounted || state.owner != owner) return;
  }
  try {
    await state.setMember(person, !remove);
    if (context.mounted && state.owner == owner) {
      context.read<SavedForUsController?>()?.invalidate();
    }
  } catch (_) {
    if (!context.mounted || state.owner != owner) return;
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.error,
        content: const Text('Couldn’t update Close Friends. Try again.')));
    state.loadMembers(refresh: true);
  }
}

/// Same private membership state on the Friends list and the friend's profile.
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
    final count = state.members.length;
    final failed = state.membersError != null;
    final disabled = state.changing != null || state.answering != null;
    final title = person == null || !state.membersLoaded || failed
        ? 'Close Friends'
        : selected
            ? 'Remove from Close Friends'
            : 'Add to Close Friends';
    final subtitle = failed
        ? 'Couldn’t load Close Friends. Tap to retry.'
        : !state.membersLoaded
            ? 'Loading Close Friends…'
            : person != null
                ? selected
                    ? '${person.label} can recommend titles to you.'
                    : 'Let ${person.label} recommend films and shows to you.'
                : count == 0
                    ? 'Choose who can recommend titles to you.'
                    : state.members.take(3).map((p) => p.label).join(', ') +
                        (count > 3 ? ' and ${count - 3} more' : '');
    final entry = Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 8),
        child: Material(
            borderRadius: BorderRadius.circular(14),
            color: context.colors.surface,
            child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: failed
                    ? () => state.loadMembers(refresh: true)
                    : person == null
                        ? () => showCloseFriends(context)
                        : !state.membersLoaded || disabled
                            ? null
                            : () => toggleCloseFriend(context, person),
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Icon(
                          selected
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: context.colors.primaryText),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(title,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(subtitle,
                                style: TextStyle(
                                    color: context.colors.light, fontSize: 13)),
                          ])),
                      if (person == null && count > 0) ...[
                        const SizedBox(width: 6),
                        Badge.count(
                            count: count,
                            backgroundColor: context.colors.primaryText,
                            textColor: context.colors.background)
                      ],
                      Icon(
                          failed
                              ? Icons.refresh_rounded
                              : Icons.chevron_right_rounded,
                          color: context.colors.primaryText),
                    ])))));
    if (person == null) return entry;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      entry,
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.lock_outline_rounded,
            color: context.colors.primaryText, size: 16),
        const SizedBox(width: 8),
        Expanded(
            child: Text(
                'To recommend titles to ${person.label}, they need to add you to their Close Friends.',
                style: TextStyle(color: context.colors.light, fontSize: 13))),
      ])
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
                        'Only friends you add here can recommend films and shows to your Watchlist.'),
                    TextButton.icon(
                        onPressed: () => openFriendshipFilms(context),
                        icon: const Icon(Icons.local_movies_outlined),
                        label: const Text('Your friendship in films')),
                    FutureBuilder<List<FriendshipUser>>(
                        future: _people,
                        builder: (context, snapshot) {
                          if (snapshot.hasError || state.membersError != null) {
                            return TextButton.icon(
                                onPressed: () {
                                  state.loadMembers(refresh: true);
                                  setState(() => _people = _fetch());
                                },
                                icon: const Icon(Icons.refresh),
                                label:
                                    const Text('Couldn’t load friends. Retry'));
                          }
                          if (!snapshot.hasData || !state.membersLoaded) {
                            return const LinearProgressIndicator();
                          }
                          final people = snapshot.requireData.toList()
                            ..sort((a, b) => a.label
                                .toLowerCase()
                                .compareTo(b.label.toLowerCase()));
                          if (people.isEmpty) {
                            return const Text(
                                'Add a friend on Flixie to get started.');
                          }
                          return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      Text(
                                          count == 0
                                              ? 'Nobody selected'
                                              : '$count selected',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      Text(
                                          count == 0
                                              ? 'Recommendations are off'
                                              : 'Only you can see this list',
                                          style: TextStyle(
                                              color: context.colors.light,
                                              fontSize: 13))
                                    ]),
                                const SizedBox(height: 10),
                                FriendSearchScope<FriendshipUser>(
                                    items: people,
                                    userOf: (p) => p,
                                    builder: (context, visible) =>
                                        Column(children: [
                                          for (final (i, person)
                                              in visible.indexed) ...[
                                            if (i > 0)
                                              Divider(
                                                  height: 1,
                                                  color: context
                                                      .colors.tabBarBorder),
                                            FriendIdentity(person,
                                                action: _action(state, person)),
                                          ]
                                        ])),
                              ]);
                        }),
                  ]))),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done')),
            ]));
  }

  Widget _action(CloseFriendsController state, FriendshipUser person) {
    final selected = state.contains(person.id);
    final tap = state.changing != null || state.answering != null
        ? null
        : () => toggleCloseFriend(context, person);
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
