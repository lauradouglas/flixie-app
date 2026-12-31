import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/close_friend_request.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';
import 'recommend_title_sheet.dart';

Future<void> showInviteFriends(
    BuildContext context, List<FriendshipUser> friends) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  final sent = await showModalBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    constraints: const BoxConstraints(maxWidth: 580),
    showDragHandle: true,
    builder: (sheet) => AccountPromptGuard(
      owner: owner,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: SafeArea(
            top: false,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(sheet).height * .86),
                child: _InviteFriends(owner, friends))),
      ),
    ),
  );
  if (context.mounted && state.owner == owner && sent != null && sent > 0) {
    ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
        type: FlixieToastType.success,
        content:
            Text(sent == 1 ? 'Invite sent.' : '$sent separate invites sent.')));
  }
}

class _InviteFriends extends StatefulWidget {
  const _InviteFriends(this.owner, this.friends);
  final String owner;
  final List<FriendshipUser> friends;
  @override
  State<_InviteFriends> createState() => _InviteFriendsState();
}

class _InviteFriendsState extends State<_InviteFriends> {
  final selected = <String>{};
  bool sending = false;
  int sent = 0, attempt = 0;
  String? message;

  Future<void> _send(List<FriendshipUser> targets) async {
    final state = context.read<CloseFriendsController>();
    if (sending ||
        state.busy ||
        state.owner != widget.owner ||
        targets.isEmpty) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      sending = true;
      message = null;
    });
    final result = await state.inviteMany(targets);
    if (!mounted || state.owner != widget.owner) return;
    if (result != null) sent += result.sent;
    if (result != null && result.failed.isEmpty) {
      final route = ModalRoute.of(context);
      if (route?.isCurrent == true) {
        Navigator.pop(context, sent);
      } else if (route != null && route.isActive) {
        route.navigator?.removeRoute(route);
      }
      return;
    }
    setState(() {
      sending = false;
      attempt++;
      if (result != null) selected.retainAll(result.failed);
      final failed = targets.where((p) => selected.contains(p.id)).toList();
      final names = failed.length <= 3
          ? failed.map((p) => p.label).join(', ')
          : '${failed.length} friends';
      message =
          '$sent sent. Couldn’t invite $names. Check the selection and try again.';
    });
  }

  Widget _rows(BuildContext context, List<FriendshipUser> people) =>
      Column(children: [
        for (final (i, person) in people.indexed) ...[
          if (i != 0) Divider(height: 1, color: context.colors.tabBarBorder),
          Semantics(
            checked: selected.contains(person.id),
            button: true,
            label: 'Select ${person.label}, @${person.username}',
            child: InkWell(
              key: ValueKey('invite-option-${person.id}'),
              onTap: sending
                  ? null
                  : () => setState(() {
                        if (!selected.add(person.id)) {
                          selected.remove(person.id);
                        }
                      }),
              child: ExcludeSemantics(
                  child: FriendIdentity(person,
                      compactAction: true,
                      action: Icon(
                          selected.contains(person.id)
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: selected.contains(person.id)
                              ? context.colors.primaryText
                              : context.colors.light))),
            ),
          )
        ]
      ]);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController>();
    final eligible = {
      for (final p in widget.friends)
        if (state.canInvite(p.id)) p.id: p
    }.values.toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
    final chosen = eligible.where((p) => selected.contains(p.id)).toList();
    final disabled =
        sending || state.busy || state.membersLoading || chosen.isEmpty;
    final send = FilledButton(
        onPressed: disabled ? null : () => _send(chosen),
        child: Text(
            sending
                ? 'Sending…'
                : chosen.isEmpty
                    ? 'Choose friends'
                    : chosen.length == 1
                        ? 'Send 1 invite'
                        : 'Send ${chosen.length} invites',
            textAlign: TextAlign.center));
    return PopScope(
        canPop: !sending,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: LayoutBuilder(builder: (context, box) {
              final pin =
                  box.maxHeight > MediaQuery.textScalerOf(context).scale(250);
              final content = SingleChildScrollView(
                  key: ValueKey(attempt),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text('Add Close Friends',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall)),
                          IconButton(
                              tooltip: 'Close',
                              onPressed: sending
                                  ? null
                                  : () => Navigator.pop(context, sent),
                              icon: const Icon(Icons.close))
                        ]),
                        const SizedBox(height: 8),
                        const Text(
                            'Choose friends to invite. Each person gets a separate invitation.'),
                        const SizedBox(height: 10),
                        Text(closeFriendMatchingInfo,
                            style: TextStyle(color: context.colors.light)),
                        const SizedBox(height: 14),
                        if (message != null)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Semantics(
                                  liveRegion: true,
                                  child: Text(message!,
                                      style: TextStyle(
                                          color: context.colors.danger)))),
                        if (state.membersError != null)
                          TextButton(
                              onPressed: () => state.loadMembers(refresh: true),
                              child:
                                  const Text('Couldn’t check invites. Retry'))
                        else if (state.membersLoading)
                          const LinearProgressIndicator()
                        else if (eligible.isEmpty)
                          const Text(
                              'No more friends to invite. Check Invites for pending requests.')
                        else
                          FriendSearchScope<FriendshipUser>(
                              items: eligible,
                              userOf: (p) => p,
                              builder: _rows),
                        const SizedBox(height: 12),
                        if (!pin) send,
                      ]));
              return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(child: content),
                    if (pin) send,
                  ]);
            })));
  }
}

enum _InviteChoice { plain, withTitle }

Future<void> _sendOne(BuildContext context, FriendshipUser person) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null || state.busy || !state.canInvite(person.id)) return;
  var sent = false;
  try {
    sent = await state.invite(person);
  } catch (_) {
    // The controller refreshes membership if another request crossed this one.
  }
  if (!context.mounted || state.owner != owner) return;
  ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: sent ? FlixieToastType.success : FlixieToastType.error,
      content: Text(sent
          ? 'Invite sent to ${person.label}.'
          : 'Couldn’t invite ${person.label}. Check Invites and try again.')));
}

Future<void> showCloseFriendInvite(
    BuildContext context, FriendshipUser person) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null || !state.canInvite(person.id)) return;
  final choice = await showFlixiePromptSheet<_InviteChoice>(
      context: context,
      maxWidth: 560,
      maxHeightFraction: .86,
      builder: (sheet) => AccountPromptGuard(
          owner: owner,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                  child: Text('Invite to Close Friends',
                      style: Theme.of(context).textTheme.headlineSmall)),
              IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(sheet))
            ]),
            FriendIdentity(person, action: const SizedBox.shrink()),
            const Text(
                'Swap recommendations and save films and shows to watch together.'),
            const SizedBox(height: 12),
            Text(closeFriendMatchingInfo,
                style: TextStyle(color: context.colors.light)),
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.send_outlined,
                    color: context.colors.primaryText),
                title: const Text('Include a recommendation'),
                subtitle: const Text('Optional'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.pop(sheet, _InviteChoice.withTitle)),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () => Navigator.pop(sheet, _InviteChoice.plain),
                child: const Text('Send invite')),
          ])));
  if (!context.mounted || owner != state.owner || !state.canInvite(person.id)) {
    return;
  }
  if (choice == _InviteChoice.plain) return _sendOne(context, person);
  if (choice == _InviteChoice.withTitle) {
    await recommendToFriend(context, person.id, invitee: person);
  }
}

class ProfileCloseFriendInvite extends StatelessWidget {
  const ProfileCloseFriendInvite(this.person,
      {super.key, required this.onReview});
  final FriendshipUser person;
  final VoidCallback onReview;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<CloseFriendsController?>();
    if (state == null || state.owner == null || state.contains(person.id)) {
      return const SizedBox.shrink();
    }
    final request = state.requestFor(person.id);
    if (request != null) {
      return TextButton.icon(
          onPressed: onReview,
          icon: Icon(request.incoming ? Icons.mail_outline : Icons.schedule),
          label: Text(request.incoming
              ? 'Review Close Friend invite'
              : 'Close Friend invite sent'));
    }
    if (!state.canInvite(person.id)) return const SizedBox.shrink();
    return Padding(
        padding: const EdgeInsets.only(top: 14),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(closeFriendMatchingInfo,
              style: TextStyle(color: context.colors.light)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: state.busy ? null : () => _sendOne(context, person),
              icon: const Icon(Icons.favorite_border_rounded, size: 18),
              label: const Text('Send Close Friend invite')),
          TextButton(
              onPressed: state.busy
                  ? null
                  : () =>
                      recommendToFriend(context, person.id, invitee: person),
              child: const Text('Invite with a recommendation')),
        ]));
  }
}
