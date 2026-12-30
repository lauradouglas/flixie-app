import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/sharing/models/chat_share_media.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/media_share_sheet.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';

class RecommendTitleAction extends StatelessWidget {
  const RecommendTitleAction(this.media, {super.key});
  final ChatShareMedia media;
  @override
  Widget build(BuildContext context) {
    if (context.select<CloseFriendsController?, String?>((s) => s?.owner) ==
        null) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
        onPressed: () => showRecommendationComposer(context, media),
        icon: const Icon(Icons.send_outlined, size: 20),
        label: const Text('Recommend to a friend'));
  }
}

Future<void> showRecommendationComposer(
    BuildContext context, ChatShareMedia media,
    {String? recipientId}) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  final notice = await showMediaShareSheet<String>(
      context: context,
      builder: (_) => AccountPromptGuard(
          owner: owner, child: _Composer(media, owner, recipientId)));
  if (context.mounted && state.owner == owner && notice != null) {
    ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(type: FlixieToastType.info, content: Text(notice)));
  }
}

class _Composer extends StatefulWidget {
  const _Composer(this.media, this.owner, this.recipientId);
  final String? recipientId;
  final ChatShareMedia media;
  final String owner;
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  late Future<List<FriendshipUser>> _people = _fetch();
  final _note = TextEditingController();
  FriendshipUser? _selected;
  String? _error;
  bool _sending = false;
  Future<List<FriendshipUser>> _fetch() async {
    final people = await context
        .read<CloseFriendsController>()
        .service
        .friends(recipients: true);
    if (widget.recipientId == null) return people;
    final allowed = people.where((p) => p.id == widget.recipientId).toList();
    if (mounted) _selected = allowed.firstOrNull;
    return allowed;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final person = _selected;
    final state = context.read<CloseFriendsController>();
    if (_sending || person == null || widget.owner != state.owner) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final already = await state.service.send(
          recipient: person.id,
          titleId: widget.media.id,
          isShow: widget.media.isShow,
          note: _note.text);
      if (!mounted ||
          state.owner != widget.owner ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      Navigator.pop(
          context,
          already
              ? 'You’ve already recommended ${widget.media.title} to ${person.label}.'
              : 'Recommended ${widget.media.title} to ${person.label}.');
    } catch (e) {
      if (!mounted || state.owner != widget.owner) return;
      setState(() {
        if (e is ApiException && e.statusCode == 404) {
          _selected = null;
          _error = 'You can’t send this recommendation any more.';
          _people = _fetch();
        } else {
          _error = e is ApiException && e.statusCode == 400
              ? 'Check your note and try again.'
              : 'Couldn’t send your recommendation. Try again.';
        }
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _choices(BuildContext context, List<FriendshipUser> people) =>
      Column(children: [
        for (final (i, p) in people.indexed) ...[
          if (i != 0) Divider(height: 1, color: context.colors.tabBarBorder),
          Semantics(
              button: true,
              selected: _selected?.id == p.id,
              child: InkWell(
                  onTap: _sending
                      ? null
                      : () => setState(() {
                            _selected = p;
                            _error = null;
                          }),
                  child: FriendIdentity(p,
                      action: Icon(
                          _selected?.id == p.id
                              ? Icons.check_circle_outline_rounded
                              : Icons.radio_button_off,
                          color: context.colors.primaryText)))),
        ]
      ]);

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
            child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: context.colors.medium,
                    borderRadius: BorderRadius.circular(4)))),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: Text('Recommend to a friend',
                  style: Theme.of(context).textTheme.headlineSmall)),
          IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Close',
              icon: const Icon(Icons.close))
        ]),
        Text(widget.media.title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 10),
        if (widget.recipientId == null)
          Text('Choose a friend who’s added you to their Close Friends.',
              style: TextStyle(color: context.colors.light)),
        const SizedBox(height: 14),
        if (_error != null)
          Semantics(
              liveRegion: true,
              child: Text(_error!,
                  style: TextStyle(color: context.colors.danger))),
        FutureBuilder<List<FriendshipUser>>(
            future: _people,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Couldn’t load friends. Retry'),
                    onPressed: () => setState(() => _people = _fetch()));
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              final people = snapshot.requireData;
              if (people.isEmpty) {
                return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                        'Nobody has added you yet. You can still share this title in a chat.'));
              }
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (people.length > 4)
                      FriendSearchScope<FriendshipUser>(
                          items: people, userOf: (p) => p, builder: _choices)
                    else
                      _choices(context, people),
                    const SizedBox(height: 16),
                    const Text('Personal note (optional)',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    TextField(
                        controller: _note,
                        enabled: !_sending,
                        maxLength: 240,
                        minLines: 3,
                        maxLines: 5,
                        decoration: const InputDecoration(
                            helperText: 'Keep it spoiler-free.',
                            helperMaxLines: 3,
                            border: OutlineInputBorder())),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                        onPressed: _selected == null || _sending ? null : _send,
                        icon: const Icon(Icons.send_outlined, size: 19),
                        label: Text(
                            _sending
                                ? 'Sending…'
                                : _selected == null
                                    ? 'Send recommendation'
                                    : 'Send to ${_selected!.label}',
                            textAlign: TextAlign.center)),
                  ]);
            }),
      ]));
}
