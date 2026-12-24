import 'dart:async';

import 'package:flixie_app/core/utils/request_batches.dart';
import 'package:flixie_app/core/widgets/flixie_editor_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie_list.dart';
import '../../controllers/movie_lists_controller.dart';
import '../../controllers/list_editor_relationships.dart';
import '../movie_list_detail/movie_list_account_sheet.dart';
import 'list_collaborator_picker.dart';
import 'list_editor_layout.dart';

Future<void> showMovieListEditor(
  BuildContext context, {
  String? listId,
  String? initialName,
  String? initialDescription,
  String? initialVisibility,
  String? initialWhoCanAddMovies,
  String initialScope = ListScope.personal,
  String? initialGroupId,
  List<MovieListCollaborator> initialCollaborators = const [],
}) async {
  final auth = context.read<AuthProvider>();
  final userId = auth.dbUser?.id;
  if (userId == null) return;
  final provider = context.read<MovieListsProvider>();
  ModalRoute<dynamic>? route;
  final created = await showModalBottomSheet<MovieList>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: false,
    isDismissible: false,
    builder: (ctx) {
      route = ModalRoute.of(ctx);
      return MovieListAccountSheet(
        viewer: userId,
        child: _MovieListEditor(
            provider: provider,
            userId: userId,
            isCurrentUser: () => auth.dbUser?.id == userId,
            listId: listId,
            initialName: initialName,
            initialDescription: initialDescription,
            initialVisibility: initialVisibility,
            initialWhoCanAddMovies: initialWhoCanAddMovies,
            initialScope: initialScope,
            initialGroupId: initialGroupId,
            initialCollaborators: initialCollaborators),
      );
    },
  );
  await route?.completed;
  if (created != null && context.mounted && auth.dbUser?.id == userId) {
    await context
        .push(Uri(path: '/movie-lists/${created.id}', queryParameters: {
      'name': created.name,
      'isOwner': 'true',
      'canEdit': 'true',
      'add': 'true',
    }).toString());
    if (context.mounted && auth.dbUser?.id == userId) {
      await provider.loadLists();
    }
  }
}

class _MovieListEditor extends StatefulWidget {
  const _MovieListEditor(
      {required this.provider,
      required this.userId,
      required this.isCurrentUser,
      this.listId,
      this.initialName,
      this.initialDescription,
      this.initialVisibility,
      this.initialWhoCanAddMovies,
      required this.initialScope,
      this.initialGroupId,
      required this.initialCollaborators});
  final MovieListsProvider provider;
  final String userId;
  final bool Function() isCurrentUser;
  final String? listId,
      initialName,
      initialDescription,
      initialVisibility,
      initialWhoCanAddMovies,
      initialGroupId;
  final String initialScope;
  final List<MovieListCollaborator> initialCollaborators;
  @override
  State<_MovieListEditor> createState() => _MovieListEditorState();
}

class _MovieListEditorState extends State<_MovieListEditor> {
  late final name = TextEditingController(text: widget.initialName ?? '');
  late final description =
      TextEditingController(text: widget.initialDescription ?? '');
  late final relationships = ListEditorRelationships(
      userId: widget.userId, isCurrentUser: widget.isCurrentUser);
  late String visibility = widget.initialVisibility ?? ListVisibility.private;
  late String whoCanAdd = widget.initialWhoCanAddMovies ?? 'owner';
  late String scope = widget.initialScope;
  late String? groupId = widget.initialGroupId;
  late final originalFriends =
      widget.initialCollaborators.map((c) => c.id).toSet();
  late final selectedFriends = Set<String>.of(originalFriends);
  bool saving = false;
  String? nameError, relationshipError, saveError;
  bool get dirty =>
      name.text != (widget.initialName ?? '') ||
      description.text != (widget.initialDescription ?? '') ||
      visibility != (widget.initialVisibility ?? ListVisibility.private) ||
      whoCanAdd != (widget.initialWhoCanAddMovies ?? 'owner') ||
      scope != widget.initialScope ||
      groupId != widget.initialGroupId ||
      selectedFriends.length != originalFriends.length ||
      !selectedFriends.containsAll(originalFriends);
  void changed() {
    if (mounted) setState(() {});
  }

  bool get isEdit => widget.listId != null;
  bool get active => mounted && widget.isCurrentUser();

  @override
  void initState() {
    super.initState();
    name.addListener(changed);
    description.addListener(changed);
    if (scope == ListScope.friends) relationships.load(scope);
  }

  @override
  void dispose() {
    relationships.dispose();
    name.dispose();
    description.dispose();
    super.dispose();
  }

  void changeScope(String value) {
    setState(() {
      relationshipError = null;
      scope = value;
      if (!isEdit || scope != ListScope.group) groupId = null;
      if (!isEdit || scope == ListScope.personal) selectedFriends.clear();
      if (!isEdit) {
        whoCanAdd = scope == ListScope.personal ? 'owner' : 'members';
      }
    });
    relationships.load(scope);
  }

  void feedback(String message, FlixieToastType type) {
    ScaffoldMessenger.of(context)
        .showFlixieToast(FlixieToast(type: type, content: Text(message)));
  }

  Future<void> save() async {
    if (!active || saving) return;
    setState(() {
      nameError = name.text.trim().isEmpty ? 'Give your list a name.' : null;
      relationshipError = null;
      saveError = null;
    });
    if (nameError != null) return;
    if (scope == ListScope.friends &&
        selectedFriends.length > MovieList.maxCollaborators) {
      setState(() => relationshipError =
          'Choose up to ${MovieList.maxCollaborators} friends.');
      return;
    }
    if (scope == ListScope.friends && selectedFriends.isEmpty) {
      setState(() => relationshipError = 'Select at least one friend.');
      return;
    }
    if (scope == ListScope.group && groupId == null) {
      setState(() => relationshipError = 'Choose a group.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    MovieList? created;
    MovieListEditReceipt? receipt;
    final collaborators = scope == ListScope.friends
        ? selectedFriends.toList()
        : const <String>[];
    if (isEdit) {
      receipt = await widget.provider.renameList(
          widget.listId!, name.text.trim(),
          description: description.text.trim(),
          visibility: visibility,
          whoCanAddMovies: whoCanAdd,
          scope: scope,
          groupId: groupId,
          collaboratorIds: collaborators);
    } else {
      created = await widget.provider.createList(name.text.trim(),
          description: description.text.trim(),
          visibility: visibility,
          whoCanAddMovies: whoCanAdd,
          scope: scope,
          groupId: groupId,
          collaboratorIds: collaborators);
    }
    if (!active) return;
    if (receipt == null && created == null) {
      setState(() {
        saving = false;
        saveError = 'Couldn’t confirm your changes. Your edits are still here.';
      });
      return;
    }
    if (receipt == MovieListEditReceipt.legacy && scope == ListScope.friends) {
      try {
        final added = selectedFriends.difference(originalFriends);
        final removed = originalFriends.difference(selectedFriends);
        // Preserve sharing notifications and checkpoint each success so
        // retrying a partial failure only sends the outstanding changes.
        await runRequestBatches(added.toList(),
            isCurrent: () => active,
            run: (id) async {
              await UserService.addMovieListMember(
                  widget.userId, widget.listId!, id);
              originalFriends.add(id);
            });
        await runRequestBatches(removed.toList(),
            isCurrent: () => active,
            run: (id) async {
              await UserService.removeMovieListMember(
                  widget.userId, widget.listId!, id);
              originalFriends.remove(id);
            });
      } catch (_) {
        if (!active) return;
        setState(() {
          saving = false;
          saveError =
              'Couldn’t save all list changes. Access was updated, but some friends may not have been notified.';
        });
        return;
      }
    }
    if (!mounted || !widget.isCurrentUser()) return;
    // The write is committed. A failed overview refresh has its own retry UI.
    if (isEdit) unawaited(widget.provider.loadLists());
    feedback(isEdit ? 'List saved' : 'List created', FlixieToastType.success);
    Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: relationships,
        builder: (context, _) => FlixieEditorSheet(
            title: isEdit ? 'Edit list' : 'Create list',
            dirty: dirty,
            busy: saving,
            saveLabel: isEdit ? 'Save' : 'Create',
            onSave: save,
            error: saveError,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('A collection of films and shows.'),
              TextField(
                  controller: name,
                  maxLength: 50,
                  decoration: InputDecoration(
                      errorText: nameError,
                      labelText: 'List name',
                      hintText: 'Films for a rainy Sunday')),
              TextField(
                  controller: description,
                  maxLength: 140,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Description (optional)')),
              ListChoiceGroup(
                  value: visibility,
                  title: 'Who can see it?',
                  items: const [
                    DropdownMenuItem(
                        value: ListVisibility.private, child: Text('Private')),
                    DropdownMenuItem(
                        value: ListVisibility.friends,
                        child: Text('Friends only')),
                    DropdownMenuItem(
                        value: ListVisibility.public, child: Text('Public')),
                  ],
                  onChanged: (value) => setState(
                      () => visibility = value ?? ListVisibility.private)),
              const SizedBox(height: 8),
              if (relationshipError != null)
                Semantics(
                    liveRegion: true,
                    child: Text(relationshipError!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error))),
              ListCollaboratorPicker(
                  isEdit: isEdit,
                  initialScope: widget.initialScope,
                  scope: scope,
                  groupId: groupId,
                  selectedFriends: selectedFriends,
                  relationships: relationships,
                  onScope: changeScope,
                  onGroup: (value) => setState(() => groupId = value),
                  onFriend: (id, selected) => setState(() {
                        relationshipError = null;
                        if (selected) {
                          selectedFriends.add(id);
                        } else {
                          selectedFriends.remove(id);
                        }
                      })),
            ])),
      );
}
