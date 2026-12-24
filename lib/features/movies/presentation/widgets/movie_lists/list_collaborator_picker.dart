import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/models/movie_list.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../controllers/list_editor_relationships.dart';
import 'list_editor_layout.dart';
import 'list_friend_limit_notice.dart';

class ListCollaboratorPicker extends StatelessWidget {
  const ListCollaboratorPicker(
      {super.key,
      required this.isEdit,
      required this.initialScope,
      required this.scope,
      required this.groupId,
      required this.selectedFriends,
      required this.relationships,
      required this.onScope,
      required this.onGroup,
      required this.onFriend});
  final bool isEdit;
  final String initialScope, scope;
  final String? groupId;
  final Set<String> selectedFriends;
  final ListEditorRelationships relationships;
  final ValueChanged<String> onScope;
  final ValueChanged<String?> onGroup;
  final void Function(String, bool) onFriend;

  @override
  Widget build(BuildContext context) {
    final lockedGroup = isEdit && initialScope == ListScope.group;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (isEdit)
        DropdownButtonFormField<String>(
          initialValue: scope,
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: 'Who can add to this list'),
          items: lockedGroup
              ? const [
                  DropdownMenuItem(
                      value: ListScope.group, child: Text('Group members'))
                ]
              : const [
                  DropdownMenuItem(
                      value: ListScope.personal, child: Text('Just me')),
                  DropdownMenuItem(
                      value: ListScope.friends,
                      child: Text('Selected friends')),
                  DropdownMenuItem(
                      value: ListScope.group, child: Text('With a group')),
                ],
          onChanged: lockedGroup
              ? null
              : (value) => onScope(value ?? ListScope.personal),
        )
      else
        ListChoiceGroup(
            value: scope,
            title: 'Who’s making it?',
            items: const [
              DropdownMenuItem(
                  value: ListScope.personal, child: Text('Just me')),
              DropdownMenuItem(
                  value: ListScope.friends, child: Text('With friends')),
              DropdownMenuItem(
                  value: ListScope.group, child: Text('With a group')),
            ],
            onChanged: (value) => onScope(value ?? ListScope.personal)),
      if (scope == ListScope.friends) ...[
        const SizedBox(height: 12),
        const Text('Choose friends',
            style: TextStyle(fontWeight: FontWeight.w700)),
        if (relationships.loadingFriends)
          const LinearProgressIndicator(semanticsLabel: 'Loading friends')
        else if (relationships.friendsError != null)
          TextButton(
              onPressed: () => relationships.load(scope),
              child: Text(relationships.friendsError!))
        else if (relationships.friends.isEmpty)
          const Text('No accepted friends available.')
        else
          ListFriendPicker(
              friends: relationships.friends,
              selected: selectedFriends,
              onChanged: onFriend),
      ],
      if (scope == ListScope.group && !lockedGroup) ...[
        const SizedBox(height: 12),
        if (relationships.loadingGroups)
          const LinearProgressIndicator(semanticsLabel: 'Loading groups')
        else if (relationships.groupsError != null)
          TextButton(
              onPressed: () => relationships.load(scope),
              child: Text(relationships.groupsError!))
        else if (relationships.groups.isEmpty)
          const Text('No groups available.')
        else
          DropdownButtonFormField<String>(
            initialValue: groupId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Choose group'),
            items: relationships.groups
                .where((g) => g.id != null)
                .map((g) => DropdownMenuItem(value: g.id, child: Text(g.name)))
                .toList(),
            onChanged: onGroup,
          ),
      ],
      if (lockedGroup)
        const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Group lists cannot be changed to solo lists.')),
    ]);
  }
}

/// Both list creation flows and the editor share the same selection limit.
class ListFriendPicker extends StatelessWidget {
  const ListFriendPicker({
    super.key,
    required this.friends,
    required this.selected,
    required this.onChanged,
  });

  final List<FriendshipUser> friends;
  final Set<String> selected;
  final void Function(String, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final full = selected.length >= MovieList.maxCollaborators;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (full) const ListFriendLimitNotice(),
      FriendSearchScope<FriendshipUser>(
          items: friends,
          userOf: (friend) => friend,
          builder: (context, visible) =>
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final friend in visible)
                  FlixiePill.filter(
                      label: Text('@${friend.username}'),
                      selected: selected.contains(friend.id),
                      onSelected: full && !selected.contains(friend.id)
                          ? null
                          : (value) => onChanged(friend.id, value)),
              ])),
    ]);
  }
}
