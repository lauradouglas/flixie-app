import 'package:flixie_app/features/social/data/starred_people.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/group.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';

class PickPeoplePicker extends StatefulWidget {
  const PickPeoplePicker(
      {super.key,
      required this.company,
      required this.friends,
      required this.groups,
      required this.loading,
      required this.error,
      required this.friendId,
      required this.groupId,
      required this.onRetry,
      required this.onFriend,
      required this.onGroup});
  final String company;
  final List<Friendship> friends;
  final List<Group> groups;
  final bool loading;
  final String? error, friendId, groupId;
  final VoidCallback onRetry;
  final ValueChanged<String> onFriend, onGroup;
  @override
  State<PickPeoplePicker> createState() => _PickPeoplePickerState();
}

class _PickPeoplePickerState extends State<PickPeoplePicker>
    with StarredFriendsState<PickPeoplePicker> {
  final _search = TextEditingController();
  bool _editingSelection = false;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Widget _avatar(FriendshipUser friend) => ProfileAvatarView(
      avatar: friend.avatar,
      profileBadges: friend.profileBadges,
      fallbackText: friend.initials ?? friend.displayName,
      fallbackColor: FlixieColors.primary,
      size: 40);
  Widget _friendName(FriendshipUser friend) => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Text(friend.displayName, style: const TextStyle(fontSize: 14)),
            if (StarredPeople.instance.ids.contains(friend.id))
              const Tooltip(
                  message: 'Favourite friend',
                  child: Icon(Icons.star_rounded,
                      size: 16, color: Color(0xffffca61))),
          ]);

  bool _eligibleGroup(Group group) =>
      group.memberCount == null ||
      (group.memberCount! >= 2 && group.memberCount! <= 12);
  String _groupLabel(Group group) {
    final count = group.memberCount;
    if (count == null) return 'Accepted members · 2–12 viewers';
    if (count < 2) {
      return '$count accepted ${count == 1 ? 'member' : 'members'} · Needs at least 2';
    }
    if (count > 12) return '$count accepted members · Maximum 12 for picks';
    return '$count accepted members';
  }

  Widget _note(String text) =>
      Text(text, style: TextStyle(color: context.colors.medium, height: 1.5));
  @override
  Widget build(BuildContext context) {
    final selectedFriend = widget.friends
        .map((f) => f.friendUser)
        .whereType<FriendshipUser>()
        .where((f) => f.id == widget.friendId)
        .firstOrNull;
    if (widget.company == 'friend' &&
        selectedFriend != null &&
        !_editingSelection) {
      return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Material(
            color: context.colors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: context.colors.tabBarBorder)),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              leading: _avatar(selectedFriend),
              title: _friendName(selectedFriend),
              trailing: TextButton(
                  onPressed: () => setState(() {
                        _editingSelection = true;
                        _search.clear();
                      }),
                  child: const Text('Edit')),
            ),
          ));
    }
    final selectedGroup =
        widget.groups.where((g) => g.id == widget.groupId).firstOrNull;
    if (widget.company == 'group' &&
        selectedGroup != null &&
        !_editingSelection) {
      return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Material(
            color: context.colors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: context.colors.tabBarBorder)),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              leading: const Icon(Icons.groups_outlined),
              title: Text(selectedGroup.name,
                  style: const TextStyle(fontSize: 14)),
              subtitle: Text(_groupLabel(selectedGroup),
                  style: const TextStyle(fontSize: 14)),
              trailing: TextButton(
                  onPressed: () => setState(() {
                        _editingSelection = true;
                        _search.clear();
                      }),
                  child: const Text('Edit')),
            ),
          ));
    }
    final query = _search.text.trim().toLowerCase();
    final friends = orderedFriends(
        widget.friends.map((f) => f.friendUser).whereType<FriendshipUser>(),
        (f) => f,
        query);
    final groups = widget.groups
        .where((g) => g.name.toLowerCase().contains(query))
        .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      if (widget.loading) const LinearProgressIndicator(),
      if (widget.error != null) ...[
        _note(widget.error!),
        TextButton(
            onPressed: widget.loading ? null : widget.onRetry,
            child: const Text('Retry viewers')),
      ],
      TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
              labelText:
                  widget.company == 'friend' ? 'Find a friend' : 'Find a group',
              prefixIcon: const Icon(Icons.search))),
      const SizedBox(height: 8),
      if (!widget.loading &&
          (widget.company == 'friend' ? friends.isEmpty : groups.isEmpty))
        _note(query.isNotEmpty
            ? 'No matches. Try another name.'
            : widget.error != null
                ? 'Your saved viewers will appear here when loading succeeds.'
                : widget.company == 'friend'
                    ? 'No friends yet. You can pick solo, or add friends in Social.'
                    : 'No groups yet. You can pick solo, or create a group in Social.'),
      ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .3),
          child: ListView(
            shrinkWrap: true,
            primary: false,
            children: widget.company == 'friend'
                ? [
                    for (final friend in friends)
                      Semantics(
                          selected: widget.friendId == friend.id,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 4),
                            leading: _avatar(friend),
                            title: _friendName(friend),
                            trailing: Icon(widget.friendId == friend.id
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off),
                            onTap: () {
                              setState(() {
                                _editingSelection = false;
                                _search.clear();
                              });
                              widget.onFriend(friend.id);
                            },
                          )),
                  ]
                : [
                    for (final group in groups)
                      Semantics(
                          selected: widget.groupId == group.id,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.groups_outlined),
                            title: Text(group.name),
                            subtitle: Text(_groupLabel(group),
                                style: const TextStyle(fontSize: 14)),
                            enabled: _eligibleGroup(group),
                            trailing: Icon(widget.groupId == group.id
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off),
                            onTap: !_eligibleGroup(group)
                                ? null
                                : () {
                                    setState(() {
                                      _editingSelection = false;
                                      _search.clear();
                                    });
                                    widget.onGroup(group.id!);
                                  },
                          )),
                  ],
          )),
    ]);
  }
}
