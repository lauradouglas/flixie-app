import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'close_friend_actions.dart';
import 'close_friends_sheet.dart';
import 'friend_identity.dart';
import 'invite_friends_sheet.dart';

class CloseFriendsDirectory extends StatefulWidget {
  const CloseFriendsDirectory(
      {super.key,
      required this.userId,
      required this.friends,
      required this.visible,
      required this.active,
      required this.rowBuilder,
      required this.searching});
  final List<FriendshipUser> friends, visible;
  final String userId;
  final bool active, searching;
  final Widget Function(FriendshipUser, Widget?) rowBuilder;

  @override
  State<CloseFriendsDirectory> createState() => _CloseFriendsDirectoryState();
}

class _CloseFriendsDirectoryState extends State<CloseFriendsDirectory> {
  String? _loaded;

  Widget _action(CloseFriendsController state, FriendshipUser person) {
    final request = state.requestFor(person.id);
    if (request != null) {
      void review() => showCloseFriendInvites(context, personId: person.id);
      return request.incoming
          ? FilledButton.tonal(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(70, 44),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  backgroundColor:
                      context.colors.primaryText.withValues(alpha: .14),
                  foregroundColor: context.colors.primaryText,
                  textStyle: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontSize: 14, fontWeight: FontWeight.w600)),
              onPressed: review,
              child: const Text('Review'))
          : TextButton.icon(
              onPressed: review,
              icon: const Icon(Icons.schedule, size: 18),
              label: const Text('Sent'));
    }
    return TextButton.icon(
        key: ValueKey('invite-${person.id}'),
        onPressed: state.busy || !state.canInvite(person.id)
            ? null
            : () => showCloseFriendInvite(context, person),
        icon: const Icon(Icons.favorite_border_rounded, size: 18),
        label: const Text('Invite'));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CloseFriendsController?>();
    final state = controller?.owner == widget.userId ? controller : null;
    if (state == null ||
        !widget.active ||
        !TickerMode.valuesOf(context).enabled) {
      _loaded = null;
    } else if (_loaded != state.owner) {
      _loaded = state.owner;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !widget.active ||
            _loaded != state.owner ||
            widget.userId != state.owner) {
          return;
        }
        state.loadMembers(refresh: true);
        state.loadInbox();
      });
    }
    final ready =
        state != null && state.membersLoaded && state.membersError == null;
    final close = ready
        ? widget.visible.where((p) => state.contains(p.id)).toList()
        : <FriendshipUser>[];
    final others = ready
        ? widget.visible.where((p) => !state.contains(p.id)).toList()
        : widget.visible;
    const heading = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (state?.membersError != null)
        TextButton.icon(
            onPressed: () => state!.loadMembers(refresh: true),
            icon: const Icon(Icons.refresh),
            label: const Text('Couldn’t load Close Friends. Retry'))
      else if (state != null && !ready)
        const LinearProgressIndicator()
      else if (ready && (!widget.searching || close.isNotEmpty)) ...[
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Close Friends', style: heading),
              TextButton.icon(
                  onPressed: () => showCloseFriendInvites(context),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Invites'),
                        if (state.incoming.isNotEmpty)
                          Badge.count(
                              count: state.incoming.length,
                              backgroundColor: context.colors.primaryText,
                              textColor: context.colors.background),
                      ])),
            ]),
        if (widget.friends.isNotEmpty)
          _AvatarRow(
              people: close,
              onAdd: () => showInviteFriends(context, widget.friends))
        else
          const Text(
              'Find a friend on Flixie to start sharing recommendations.'),
        const SizedBox(height: 18),
      ],
      if (others.isNotEmpty) ...[
        Text(
            ready && state.members.isNotEmpty
                ? 'Other friends'
                : 'All friends · A–Z',
            style: heading),
        const SizedBox(height: 4),
        for (final (i, person) in others.indexed) ...[
          if (i > 0) Divider(height: 1, color: context.colors.tabBarBorder),
          widget.rowBuilder(person, ready ? _action(state, person) : null),
        ],
      ] else if (widget.visible.isEmpty && (widget.searching || !ready))
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('No friends found.')),
    ]);
  }
}

class _AvatarRow extends StatelessWidget {
  const _AvatarRow({required this.people, required this.onAdd});
  final List<FriendshipUser> people;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final names = <String, int>{};
    for (final person in people) {
      names.update(person.label.toLowerCase(), (v) => v + 1, ifAbsent: () => 1);
    }
    return LayoutBuilder(builder: (context, box) {
      final width = (box.maxWidth / 4).clamp(74.0, 96.0);
      Widget tile(String name, Widget avatar, VoidCallback tap,
              {String? handle}) =>
          Semantics(
              button: true,
              child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: tap,
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minWidth: width,
                          maxWidth: (box.maxWidth * .52).clamp(width, 240.0)),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 6, horizontal: 6),
                          child: Column(children: [
                            SizedBox.square(
                                dimension: 60, child: Center(child: avatar)),
                            const SizedBox(height: 6),
                            Text(name,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: handle == null
                                        ? context.colors.primaryText
                                        : null)),
                            if (handle != null &&
                                names[name.toLowerCase()]! > 1)
                              Text('@$handle',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall)
                          ])))));
      final add = tile(
          'Add',
          CircleAvatar(
              radius: 28,
              backgroundColor:
                  context.colors.primaryText.withValues(alpha: .14),
              child: Icon(Icons.add, color: context.colors.primaryText)),
          onAdd);
      return Row(
          crossAxisAlignment: people.isEmpty
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (people.isEmpty) ...[
              add,
              const SizedBox(width: 12),
              const Expanded(
                  child: Text(
                      'Invite one or more friends to swap recommendations and find titles you both want to watch.')),
            ] else ...[
              Flexible(
                  child: SingleChildScrollView(
                      primary: false,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final person in people)
                              tile(person.label, FriendAvatar(person, size: 56),
                                  () => showCloseFriendActions(context, person),
                                  handle: person.username),
                          ]))),
              add,
            ]
          ]);
    });
  }
}
