import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import '../../models/episode_message.dart';
import '../controllers/episode_thread_controller.dart';
import '../widgets/episode_message_widgets.dart';
import '../widgets/episode_watch_sheets.dart';
import '../widgets/episode_conversation.dart';

class EpisodeThreadPage extends StatefulWidget {
  const EpisodeThreadPage({super.key, required this.id});
  final String id;
  @override
  State<EpisodeThreadPage> createState() => _EpisodeThreadPageState();
}

class _EpisodeThreadPageState extends State<EpisodeThreadPage>
    with WidgetsBindingObserver {
  late final AuthProvider auth;
  late final EpisodeThreadController thread;
  late int _progress, _social;
  bool _publishingWatch = false;
  @override
  void initState() {
    super.initState();
    auth = context.read<AuthProvider>();
    final owner = auth.dbUser?.id;
    thread = EpisodeThreadController(widget.id, owner ?? '',
        current: () => mounted && owner != null && auth.dbUser?.id == owner,
        progressChanged: () {
          _publishingWatch = true;
          try {
            auth.markChanged(ActivityArea.showProgress);
          } finally {
            _publishingWatch = false;
          }
        });
    _progress = auth.revisionFor(ActivityArea.showProgress);
    _social = auth.revisionFor(ActivityArea.social);
    auth.addListener(_check);
    WidgetsBinding.instance.addObserver(this);
    thread.load(openRead: true);
  }

  void _check() {
    if (!thread.current()) {
      thread.conceal();
      return;
    }
    final progress = auth.revisionFor(ActivityArea.showProgress);
    final social = auth.revisionFor(ActivityArea.social);
    if (progress == _progress && social == _social) return;
    _progress = progress;
    _social = social;
    // Cancel an in-flight open too. Our own changeWatch reloads after saving.
    if (!_publishingWatch && (thread.envelope != null || thread.busy)) {
      thread.load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      thread.load();
    } else {
      thread.conceal();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    auth.removeListener(_check);
    thread.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/episode-messages');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 570),
                  child: Column(children: [
                    MessageHeader('Episode messages', back: _back),
                    Expanded(
                        child: ListenableBuilder(
                            listenable: thread,
                            builder: (context, _) {
                              if (!thread.current()) {
                                return const Center(
                                    child:
                                        Text('Sign in to see your messages.'));
                              }
                              final entry = thread.envelope;
                              if (entry == null) {
                                if (thread.error == null) {
                                  return const Center(
                                      child: CircularProgressIndicator());
                                }
                                return Center(
                                    child: SingleChildScrollView(
                                        padding: const EdgeInsets.all(24),
                                        child: Column(children: [
                                          Text(thread.error!,
                                              textAlign: TextAlign.center),
                                          TextButton(
                                              onPressed: thread.load,
                                              child: const Text('Try again'))
                                        ])));
                              }
                              if (thread.lines != null) {
                                return EpisodeConversation(
                                    thread: thread, entry: entry);
                              }
                              return _Envelope(thread, entry, _back);
                            }))
                  ])))));
}

class _Envelope extends StatelessWidget {
  const _Envelope(this.thread, this.entry, this.back);
  final EpisodeThreadController thread;
  final EpisodeEnvelope entry;
  final VoidCallback back;
  @override
  Widget build(BuildContext context) {
    final ready = entry.watched, name = entry.friend.label;
    final title = ready
        ? 'Message unlocked'
        : entry.mine
            ? 'Your conversation with $name'
            : '$name left you a message';
    final detail = ready
        ? (entry.mine
            ? 'You can now read your conversation with $name.'
            : 'You can now read what $name thought of this episode.')
        : thread.removed
            ? 'Watch removed. Your conversation is hidden again until you log this episode.'
            : 'Watch and log this episode to unlock the message.';
    final letter = Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 288),
            child: Column(children: [
              const SizedBox(height: 18),
              EpisodeLetter(entry.friend, open: ready),
              const SizedBox(height: 10),
              Text(title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                  textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(detail,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.colors.light))
            ])));
    final actions =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: EpisodeSummary(entry.target,
              width: 70,
              state: EpisodeStatus(
                  ready ? Icons.check_circle_outline : Icons.tv,
                  entry.progressLabel(DateTime.now()),
                  watched: ready))),
      if (thread.error != null)
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(thread.error!,
                style: TextStyle(color: context.colors.danger))),
      if (thread.busy) const LinearProgressIndicator(),
      FilledButton.icon(
          onPressed: thread.busy
              ? null
              : ready
                  ? thread.open
                  : () => logEpisode(context, thread, entry),
          icon: Icon(ready ? Icons.drafts_outlined : Icons.check),
          label: Text(
              ready ? 'Read message' : 'Log episode ${entry.target.number}')),
      const SizedBox(height: 4),
      TextButton(
          onPressed: thread.busy
              ? null
              : ready
                  ? () => removeEpisodeWatch(context, thread, entry)
                  : back,
          child: Text(ready ? 'Undo watch' : 'Keep for later'))
    ]);
    return LayoutBuilder(
        builder: (context, box) => RefreshIndicator(
            onRefresh: thread.load,
            child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(21, 10, 21, 16),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const SizedBox.shrink(),
                              letter,
                              actions
                            ]))))));
  }
}
