import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../models/pair_collection.dart';
import '../controllers/saved_for_us_controller.dart';
import '../pages/saved_for_us_page.dart' show openPairCollection;
import 'pair_widgets.dart';

class SaveForUsAction extends StatelessWidget {
  const SaveForUsAction(this.media,
      {super.key, this.ensureSaved, this.enabled = true});
  final MovieShort media;
  final bool enabled;
  final Future<bool> Function()? ensureSaved;
  @override
  Widget build(BuildContext context) {
    final owner =
        context.select<SavedForUsController?, String?>((c) => c?.owner);
    if (owner == null) return const SizedBox.shrink();
    return TextButton.icon(
        icon: const Icon(Icons.bookmarks_outlined, size: 20),
        label: const Text('Save this for us'),
        onPressed: !enabled
            ? null
            : () async {
                if (ensureSaved != null && !await ensureSaved!()) return;
                if (!context.mounted ||
                    context.read<SavedForUsController>().owner != owner) {
                  return;
                }
                await showSaveForUs(context, media);
              });
  }
}

typedef _PickerResult = ({String friendId, String? message});

Future<void> showSaveForUs(BuildContext context, MovieShort media,
    {String? friendId}) async {
  final state = context.read<SavedForUsController>();
  final owner = state.owner;
  if (owner == null) return;
  state.load(friendId: friendId, open: friendId != null);
  final result =
      await pairSheet<_PickerResult>(context, owner, _Picker(media, friendId));
  if (!context.mounted || state.owner != owner) return;
  if (result == null) {
    if (friendId != null && state.collection?.friendId != friendId) {
      await state.load(friendId: friendId, open: true);
    }
    return;
  }
  if (result.message case final message?) {
    pairNotice(context, message);
  } else {
    openPairCollection(context, friendId: result.friendId);
  }
}

class _Picker extends StatefulWidget {
  const _Picker(this.media, this.friendId);
  final MovieShort media;
  final String? friendId;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  final _note = TextEditingController();
  String _draft = const Uuid().v4();
  late String? _friend = widget.friendId;
  String? _error;
  bool _sending = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send(SavedForUsController c, PairFriend target) async {
    if (_sending || c.busy) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    final error = await c.change(
        target.user.id,
        () => c.service
            .send(target.user.id, widget.media, _draft, note: _note.text));
    if (!mounted) return;
    if (error == null) {
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop<_PickerResult>(context, (
          friendId: target.user.id,
          message: 'Waiting for ${target.user.label} to reply.'
        ));
      }
    } else {
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SavedForUsController>();
    final selected = c.friends.where((p) => p.user.id == _friend).firstOrNull;
    final pair = selected != null && c.collection?.friendId == _friend
        ? c.collection
        : null;
    final pending = pair?.waiting(widget.media) == true;
    final saved = pair?.saved(widget.media);
    final both = pair
            ?.inGroup(PairGroup.both)
            .any((item) => item.media.homeKey == widget.media.homeKey) ==
        true;
    final locked = _sending || c.busy;
    Widget choices(BuildContext context, List<PairFriend> friends) =>
        Column(children: [
          for (final (i, p) in friends.indexed) ...[
            if (i > 0) const Divider(height: 1),
            Semantics(
                button: true,
                selected: selected == p,
                child: InkWell(
                    onTap: locked
                        ? null
                        : () {
                            if (p == selected && pair != null) return;
                            setState(() {
                              _friend = p.user.id;
                              _draft = const Uuid().v4();
                              _error = null;
                            });
                            c.load(friendId: p.user.id, open: true);
                          },
                    child: FriendIdentity(p.user,
                        compactAction: true,
                        action: Icon(
                            selected == p
                                ? Icons.check_circle
                                : Icons.radio_button_off,
                            color: selected == p
                                ? context.colors.primaryText
                                : context.colors.light))))
          ]
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const PairHeading('Save this for us'),
      PairMediaRow(widget.media, width: 54),
      if (c.loading && !_sending)
        const LinearProgressIndicator()
      else if (c.error != null && !_sending)
        TextButton(
            onPressed: () => c.load(friendId: _friend, open: _friend != null),
            child: const Text('Couldn’t load friends. Retry'))
      else if (c.friends.isEmpty && !_sending) ...[
        const Text(
            'You can invite friends once you’ve both added each other to Close Friends. Your title is saved on your Watchlist.'),
        TextButton(
            onPressed: () async {
              await showCloseFriends(context);
              if (mounted) await c.load();
            },
            child: const Text('Manage Close Friends'))
      ] else ...[
        Text(both && !pending
            ? 'You both saved ${widget.media.name}. Want to watch it together?'
            : 'Who would you like to watch this with?'),
        const SizedBox(height: 10),
        if (c.friends.length > 6)
          FriendSearchScope<PairFriend>(
              items: c.friends, userOf: (p) => p.user, builder: choices)
        else
          choices(context, c.friends),
        const SizedBox(height: 12),
        if (!locked && selected != null && (pending || saved != null)) ...[
          Text(pending
              ? 'You already have a request with ${selected.user.label} for this title.'
              : saved?.group == PairGroup.together
                  ? 'You and ${selected.user.label} watched this together.'
                  : 'You and ${selected.user.label} have already agreed to watch this.'),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () => Navigator.pop<_PickerResult>(
                  context, (friendId: selected.user.id, message: null)),
              child: Text(pending ? 'View request' : 'View collection'))
        ] else ...[
          TextField(
              controller: _note,
              enabled: !locked,
              maxLength: 240,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) {
                _draft = const Uuid().v4();
              },
              decoration: const InputDecoration(
                  labelText: 'Message (optional)',
                  hintText: 'Fancy a movie night?')),
          Text(
              'It stays on your Watchlist either way. It’s added to Saved for us when ${selected?.user.label ?? 'your friend'} accepts.',
              style: TextStyle(fontSize: 14, color: context.colors.light)),
          if (_error != null)
            Text(_error!, style: TextStyle(color: context.colors.danger)),
          const SizedBox(height: 16),
          FilledButton.icon(
              onPressed: locked || selected == null || pair == null
                  ? null
                  : () => _send(c, selected),
              icon: const Icon(Icons.send_outlined, size: 18),
              label: Text(_sending
                  ? 'Sending…'
                  : selected == null
                      ? 'Send invitation'
                      : 'Invite ${selected.user.label}')),
        ],
      ],
      TextButton(
          onPressed: locked ? null : () => Navigator.pop(context),
          child: const Text('Just keep it on my Watchlist'))
    ]);
  }
}
