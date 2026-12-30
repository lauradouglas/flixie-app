import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import '../../data/episode_message_service.dart';
import '../../models/episode_message.dart';
import '../widgets/episode_message_widgets.dart';

class EpisodeMessagesPage extends StatelessWidget {
  const EpisodeMessagesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final owner = context.select<AuthProvider, String?>((a) => a.dbUser?.id);
    return Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 570),
                    child: Column(children: [
                      MessageHeader('Notifications', back: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/notifications');
                        }
                      }),
                      Expanded(
                          child: owner == null
                              ? const Center(
                                  child: Text('Sign in to see your messages.'))
                              : _Archive(key: ValueKey(owner), owner: owner))
                    ])))));
  }
}

class _Archive extends StatefulWidget {
  const _Archive({super.key, required this.owner});
  final String owner;
  @override
  State<_Archive> createState() => _ArchiveState();
}

class _ArchiveState extends State<_Archive> with WidgetsBindingObserver {
  final _items = <String, EpisodeEnvelope>{};
  String? _cursor;
  bool _busy = false, _failed = false;
  int _generation = 0;
  bool get current =>
      mounted && context.read<AuthProvider>().dbUser?.id == widget.owner;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _load();
    }
  }

  Future<void> _load({bool more = false}) async {
    final token = ++_generation;
    final cursor = more ? _cursor : null;
    setState(() {
      _busy = true;
      _failed = false;
      if (!more) {
        _items.clear();
        _cursor = null;
      }
    });
    try {
      final page = await const EpisodeMessageService().inbox(cursor: cursor);
      if (!current || token != _generation) return;
      setState(() {
        _items.addEntries(page.items.map((e) => MapEntry(e.id, e)));
        _cursor = page.next == cursor ? null : page.next;
      });
    } catch (_) {
      if (current && token == _generation) setState(() => _failed = true);
    } finally {
      if (current && token == _generation) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items.values.toList();
    return RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: items.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text('Episode messages',
                        style: Theme.of(context).textTheme.headlineMedium));
              }
              if (index == items.length + 1) {
                return Column(children: [
                  if (_busy)
                    const LinearProgressIndicator()
                  else if (_failed) ...[
                    const Text('Couldn’t load your messages.'),
                    TextButton(
                        onPressed: () => _load(more: _cursor != null),
                        child: const Text('Try again'))
                  ] else if (_cursor != null)
                    TextButton(
                        onPressed: () => _load(more: true),
                        child: const Text('Show more'))
                  else if (items.isEmpty)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: Text(
                            'No messages yet. Open a show and tap the chat icon beside a watched episode to leave a message for a Close Friend.')),
                  const SizedBox(height: 20),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.lock_outline,
                        color: context.colors.light, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(
                            'Messages and replies stay out of notification previews.',
                            style: TextStyle(color: context.colors.light)))
                  ])
                ]);
              }
              final item = items[index - 1];
              return Column(children: [
                if (index > 1) const Divider(height: 1),
                _Preview(item, onTap: () async {
                  await context.push('/episode-messages/${item.id}');
                  if (current) await _load();
                })
              ]);
            }));
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.item, {required this.onTap});
  final EpisodeEnvelope item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final name = item.friend.label;
    final who = item.mine
        ? 'You sent $name a message about'
        : '$name left you a message about';
    final state = !item.watched
        ? 'Locked until you log it'
        : item.mine
            ? (item.replied ? 'You replied' : 'Sent')
            : item.unread
                ? 'Ready to read'
                : 'Read';
    return InkWell(
        onTap: onTap,
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FriendAvatar(item.friend),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(who),
                    Text('${item.target.title} · ${item.target.code}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    EpisodeStatus(
                        !item.watched
                            ? Icons.lock_outline
                            : item.unread
                                ? Icons.lock_open_outlined
                                : Icons.check,
                        state,
                        watched: item.watched),
                    const SizedBox(height: 5),
                    Text(DateFormat('d MMM, HH:mm').format(item.time),
                        style: TextStyle(
                            color: context.colors.light, fontSize: 12))
                  ])),
              const SizedBox(width: 12),
              EpisodePoster(item.target.poster, width: 46)
            ])));
  }
}
