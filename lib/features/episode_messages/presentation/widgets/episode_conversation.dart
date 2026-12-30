import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/episode_message.dart';
import '../controllers/episode_thread_controller.dart';
import 'episode_message_widgets.dart';
import 'episode_watch_sheets.dart';

class EpisodeConversation extends StatefulWidget {
  const EpisodeConversation(
      {super.key, required this.thread, required this.entry});
  final EpisodeThreadController thread;
  final EpisodeEnvelope entry;
  @override
  State<EpisodeConversation> createState() => _EpisodeConversationState();
}

class _EpisodeConversationState extends State<EpisodeConversation> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  String _draft = const Uuid().v4();
  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reply() async {
    if (!await widget.thread.reply(_text.text, _draft) || !mounted) return;
    setState(() {
      _text.clear();
      _draft = const Uuid().v4();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final thread = widget.thread, entry = widget.entry;
    final lines = thread.lines!;
    final me = context.read<AuthProvider>().dbUser!;
    final self = FriendshipUser(
        id: me.id,
        username: me.username,
        firstName: me.firstName,
        avatar: me.avatar,
        profileBadges: me.profileBadges);
    final summary = EpisodeSummary(entry.target,
        width: 50,
        panel: false,
        state: const EpisodeStatus(Icons.check_circle_outline, 'Watched',
            watched: true),
        action: Row(mainAxisSize: MainAxisSize.min, children: [
          if (MediaQuery.sizeOf(context).width >=
              MediaQuery.textScalerOf(context).scale(365))
            IconButton(
                tooltip: 'Refresh messages',
                onPressed: thread.busy ? null : thread.open,
                icon: const Icon(Icons.refresh, size: 20)),
          IconButton(
              tooltip: 'Edit watch',
              onPressed: thread.busy
                  ? null
                  : () => removeEpisodeWatch(context, thread, entry),
              icon: const Icon(Icons.edit_outlined))
        ]));
    final note = Text(
        'Stick to ${entry.target.code} and earlier episodes so you don’t spoil what comes next.',
        style: TextStyle(color: context.colors.light));
    return LayoutBuilder(builder: (context, box) {
      final compact =
          box.maxHeight < MediaQuery.textScalerOf(context).scale(365);
      return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 17),
          child: Column(children: [
            if (!compact) ...[
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: summary),
              const Divider(height: 1),
              const SizedBox(height: 10)
            ],
            if (thread.busy) const LinearProgressIndicator(),
            Expanded(
                child: Align(
                    alignment: Alignment.topCenter,
                    child: RefreshIndicator(
                        onRefresh: () => thread.open(),
                        child: ListView.builder(
                            controller: _scroll,
                            reverse: true,
                            shrinkWrap: true,
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: lines.length + 1 + (compact ? 2 : 0),
                            itemBuilder: (context, index) {
                              if (compact && index == 0) return note;
                              final i = index - (compact ? 1 : 0);
                              if (i == lines.length + 1) return summary;
                              if (i == lines.length) {
                                return thread.older == null
                                    ? const SizedBox.shrink()
                                    : TextButton(
                                        onPressed: thread.busy
                                            ? null
                                            : () => thread.open(more: true),
                                        child: const Text('Earlier messages'));
                              }
                              final line = lines[lines.length - 1 - i];
                              return _Bubble(
                                  line, line.mine ? self : entry.friend);
                            })))),
            if (!compact)
              Padding(padding: const EdgeInsets.only(top: 10), child: note),
            if (thread.error != null)
              Text(thread.error!,
                  style: TextStyle(color: context.colors.danger)),
            Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 4),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: TextField(
                              maxLines: compact ? 1 : 3,
                              minLines: 1,
                              maxLength: 240,
                              controller: _text,
                              readOnly: thread.busy,
                              onChanged: (_) =>
                                  setState(() => _draft = const Uuid().v4()),
                              decoration: InputDecoration(
                                  filled: true,
                                  hintText: 'Reply to ${entry.friend.label}',
                                  counterText:
                                      _text.text.length < 190 ? '' : null))),
                      const SizedBox(width: 8),
                      IconButton.filled(
                          tooltip: 'Send reply',
                          onPressed: thread.busy || _text.text.trim().isEmpty
                              ? null
                              : _reply,
                          icon: const Icon(Icons.send_rounded))
                    ]))
          ]));
    });
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.line, this.person);
  final EpisodeLine line;
  final FriendshipUser person;
  @override
  Widget build(BuildContext context) {
    final mine = line.mine;
    return Padding(
        padding: EdgeInsets.fromLTRB(mine ? 28 : 0, 8, mine ? 0 : 28, 12),
        child: Column(
            crossAxisAlignment:
                mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    if (!mine) FriendAvatar(person, size: 36),
                    Text(mine ? 'You' : person.label,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(DateFormat('d MMM, HH:mm').format(line.at),
                        style: TextStyle(
                            color: context.colors.light, fontSize: 12)),
                    if (mine) FriendAvatar(person, size: 30)
                  ]),
              const SizedBox(height: 6),
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color:
                          mine ? FlixieColors.primary : context.colors.surface,
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(mine ? 17 : 4),
                          topRight: Radius.circular(mine ? 4 : 17),
                          bottomLeft: const Radius.circular(17),
                          bottomRight: const Radius.circular(17))),
                  child: Text(line.text,
                      style: TextStyle(
                          color: mine ? Colors.white : null,
                          fontSize: 14,
                          height: 1.5)))
            ]));
  }
}
