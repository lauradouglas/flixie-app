import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/friendship_films/presentation/pages/friendship_films_page.dart';
import 'package:flixie_app/features/saved_for_us/models/pair_collection.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/saved_for_us/presentation/pages/saved_for_us_page.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/pair_widgets.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'close_friends_sheet.dart';
import 'friend_identity.dart';
import 'recommend_title_sheet.dart';

enum _Action { profile, saved, recommend, films, remove }

Future<void> showCloseFriendActions(
    BuildContext context, FriendshipUser person) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null || !state.contains(person.id)) return;
  final choice =
      await pairSheet<_Action>(context, owner, _Actions(person, owner));
  if (!context.mounted || owner != state.owner || !state.contains(person.id)) {
    return;
  }
  switch (choice) {
    case _Action.profile:
      await context.push('/community/profiles/${person.id}');
    case _Action.saved:
      openPairCollection(context, friendId: person.id, backLabel: 'Friends');
    case _Action.recommend:
      await recommendToFriend(context, person.id);
    case _Action.films:
      await openFriendshipFilms(context, friendId: person.id);
    case _Action.remove:
      await confirmCloseFriendRemoval(context, person);
    case null:
      break;
  }
}

class _Actions extends StatefulWidget {
  const _Actions(this.person, this.owner);
  final FriendshipUser person;
  final String owner;
  @override
  State<_Actions> createState() => _ActionsState();
}

class _ActionsState extends State<_Actions> {
  // A preview must not switch the collection open on the Watchlist tab.
  PairCollection? pair;
  bool loading = true, failed = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = context.read<SavedForUsController?>();
    if (saved == null || saved.owner != widget.owner) return;
    PairCollection? detail;
    try {
      detail = await saved.service.collection(widget.person.id);
    } catch (_) {
      // Other shortcuts still work when matching is unavailable.
    }
    if (!mounted || saved.owner != widget.owner) return;
    setState(() {
      pair = detail;
      failed = detail == null;
      loading = false;
    });
  }

  Future<void> _sharing(bool enabled) async {
    final saved = context.read<SavedForUsController>();
    final state = context.read<CloseFriendsController>();
    final person = widget.person;
    final owner = widget.owner;
    if (loading ||
        saved.busy ||
        saved.owner != owner ||
        state.owner != owner ||
        !state.contains(person.id)) {
      return;
    }
    final ok =
        await confirmWatchlistMatching(context, owner, person.label, !enabled);
    if (!mounted ||
        ok != true ||
        saved.owner != owner ||
        state.owner != owner ||
        !state.contains(person.id)) {
      return;
    }
    setState(() => loading = true);
    try {
      await saved.service.sharing(person.id, enabled);
      if (saved.owner == owner) saved.invalidate();
    } catch (_) {
      if (mounted && saved.owner == owner) {
        pairNotice(context, 'Couldn’t change matching. Try again.',
            error: true);
      }
    }
    if (mounted && saved.owner == owner) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final state = context.watch<CloseFriendsController>();
    final saved = context.watch<SavedForUsController?>();
    if (state.owner != widget.owner || !state.contains(person.id)) {
      return const Column(children: [
        PairHeading('Close Friends'),
        Text('This friendship has changed.')
      ]);
    }
    final count = pair?.items
        .where((item) => item.agreed && item.group != PairGroup.together)
        .length;
    Widget action(_Action choice, IconData icon, String title,
            {String? detail}) =>
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: context.colors.primaryText),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: detail == null ? null : Text(detail),
            trailing: const Icon(Icons.chevron_right_rounded, size: 19),
            onTap: () => Navigator.pop(context, choice));
    final divider = Divider(height: 1, color: context.colors.tabBarBorder);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PairHeading('Close Friends'),
      InkWell(
          onTap: () => Navigator.pop(context, _Action.profile),
          child: FriendIdentity(person,
              compactAction: true,
              action: const Icon(Icons.chevron_right_rounded))),
      divider,
      if (saved?.owner == widget.owner) ...[
        action(_Action.saved, Icons.bookmark_outline_rounded, 'Saved for us',
            detail:
                count != null && count > 0 ? '$count saved together' : null),
        divider,
      ],
      action(_Action.recommend, Icons.send_outlined, 'Recommend a title'),
      divider,
      action(_Action.films, Icons.local_movies_outlined,
          'Your friendship in films'),
      if (saved != null && saved.owner == widget.owner) ...[
        divider,
        if (loading)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: LinearProgressIndicator())
        else if (failed)
          TextButton(
              onPressed: () {
                setState(() => loading = true);
                _load();
              },
              child: const Text('Couldn’t load matching. Retry'))
        else
          SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Watchlist matching'),
              subtitle: Text(pair!.matches
                  ? 'On for both of you'
                  : pair!.sharing
                      ? 'On for you'
                      : 'Off for you'),
              value: pair!.sharing,
              onChanged: saved.busy ? null : _sharing),
      ],
      const SizedBox(height: 12),
      Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
              style:
                  TextButton.styleFrom(foregroundColor: context.colors.danger),
              onPressed: state.busy || (loading && pair != null)
                  ? null
                  : () => Navigator.pop(context, _Action.remove),
              child: const Text('Remove from Close Friends'))),
    ]);
  }
}
