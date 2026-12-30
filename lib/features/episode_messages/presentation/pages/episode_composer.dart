import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/show.dart';
import '../../models/episode_message.dart';
import '../../data/episode_message_service.dart';
import '../widgets/episode_message_widgets.dart';

Future<void> composeEpisodeMessage(
    BuildContext context, TvShow show, TvEpisode episode) async {
  final auth = context.read<AuthProvider>();
  final owner = auth.dbUser?.id;
  if (owner == null || !episode.watched || episode.seasonNumber < 1) return;
  final options = show
      .episodesForSeason(episode.seasonNumber)
      .where((e) => e.watched)
      .map((e) => EpisodeTarget.fromShow(show, e))
      .toList();
  final sent = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
          builder: (_) => AccountPromptGuard(
              owner: owner,
              child: EpisodeComposer(
                  owner: owner,
                  initial: EpisodeTarget.fromShow(show, episode),
                  options: options))));
  if (context.mounted && auth.dbUser?.id == owner && sent != null) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Episode message sent to $sent.')));
  }
}

class EpisodeComposer extends StatefulWidget {
  const EpisodeComposer(
      {super.key,
      required this.owner,
      required this.initial,
      required this.options});
  final String owner;
  final EpisodeTarget initial;
  final List<EpisodeTarget> options;
  @override
  State<EpisodeComposer> createState() => _ComposerState();
}

class _ComposerState extends State<EpisodeComposer> {
  final _text = TextEditingController();
  static const _service = EpisodeMessageService();
  late EpisodeTarget _target = widget.initial;
  List<FriendshipUser>? _people;
  FriendshipUser? _who;
  bool _sending = false;
  String? _error;
  String _draft = const Uuid().v4();
  bool get current =>
      mounted && context.read<AuthProvider>().dbUser?.id == widget.owner;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final users = await _service.friends();
      if (current) {
        setState(() {
          _people = users;
          _who = users.where((p) => p.id == _who?.id).firstOrNull;
          _error = null;
        });
      }
    } catch (_) {
      if (current) {
        setState(() {
          _error = 'Couldn’t load Close Friends.';
          _people = null;
        });
      }
    }
  }

  void _changed() {
    _draft = const Uuid().v4();
    _error = null;
  }

  Future<void> _friend() async {
    final people = _people!;
    final pick = await messageSheet<FriendshipUser>(
        context,
        widget.owner,
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MessageHeading('Choose a Close Friend'),
          for (final (i, p) in people.indexed) ...[
            if (i > 0) const Divider(height: 1),
            InkWell(
                onTap: () => Navigator.of(context, rootNavigator: true).pop(p),
                child: FriendIdentity(p,
                    compactAction: true,
                    action: Icon(
                        _who?.id == p.id
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: context.colors.primaryText)))
          ],
          const SizedBox(height: 10),
          const Text(
              'Only you and the friend you choose can read this conversation.')
        ]));
    if (current && pick != null) {
      setState(() {
        _who = pick;
        _changed();
      });
    }
  }

  Future<void> _episode() async {
    final pick = await messageSheet<EpisodeTarget>(
        context,
        widget.owner,
        Column(children: [
          const MessageHeading('Pick an episode'),
          for (final (i, e) in widget.options.indexed) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e.label),
                subtitle: const Text('Watched'),
                trailing: Icon(e.id == _target.id
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked),
                onTap: () => Navigator.of(context, rootNavigator: true).pop(e))
          ]
        ]));
    if (current && pick != null) {
      setState(() {
        _target = pick;
        _changed();
      });
    }
  }

  Future<void> _send() async {
    final friend = _who;
    if (_sending || !current || friend == null || _text.text.trim().isEmpty) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await _service.send(
          id: _draft, friend: friend.id, target: _target, text: _text.text);
      if (mounted && current && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, friend.label);
      }
    } catch (e) {
      if (!current) return;
      setState(() {
        _sending = false;
        final code = e is ApiException ? e.statusCode : null;
        if (code == 404) _who = null;
        _error = switch (code) {
          400 => 'Check your message and try again.',
          404 => 'You both need to select each other in Close Friends.',
          409 => 'Log this episode before leaving a message.',
          _ => 'Couldn’t send. Your message is still here. Try again.'
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final friend = _who;
    final canChange = widget.options.length > 1;
    return Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 570),
                    child: Column(children: [
                      const MessageHeader('Episodes'),
                      Expanded(
                          child: ListView(
                              padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                              children: [
                            Text('Leave a message',
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: 16),
                            EpisodeSummary(_target,
                                width: 52,
                                action: canChange
                                    ? const Icon(Icons.expand_more)
                                    : null,
                                onTap:
                                    _sending || !canChange ? null : _episode),
                            const SizedBox(height: 12),
                            if (_people == null) ...[
                              if (_error == null)
                                const LinearProgressIndicator()
                              else
                                TextButton(
                                    onPressed: _load,
                                    child: const Text('Retry loading friends'))
                            ] else if (_people!.isEmpty) ...[
                              const Text(
                                  'You can leave a message when you’ve both added each other to Close Friends.'),
                              TextButton(
                                  onPressed: () async {
                                    await showCloseFriends(context);
                                    if (current) await _load();
                                  },
                                  child: const Text('Manage Close Friends'))
                            ] else
                              InkWell(
                                  onTap: _sending ? null : _friend,
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 7),
                                      child: Row(children: [
                                        if (friend == null)
                                          Icon(Icons.people_outline,
                                              color: context.colors.primaryText,
                                              size: 30)
                                        else
                                          FriendAvatar(friend, size: 44),
                                        const SizedBox(width: 12),
                                        Expanded(
                                            child: friend == null
                                                ? const Text(
                                                    'Choose a Close Friend',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700))
                                                : Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                        Text(
                                                            'To ${friend.label}',
                                                            style: Theme.of(
                                                                    context)
                                                                .textTheme
                                                                .titleMedium),
                                                        const EpisodeStatus(
                                                            Icons
                                                                .people_outline,
                                                            'Close Friends')
                                                      ])),
                                        Icon(Icons.expand_more,
                                            color: context.colors.primaryText)
                                      ]))),
                            const Divider(height: 28),
                            const Text('Your message',
                                style: TextStyle(fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            TextField(
                                controller: _text,
                                maxLength: 240,
                                minLines: 4,
                                maxLines: 7,
                                enabled: !_sending,
                                onChanged: (_) => setState(_changed),
                                decoration: const InputDecoration(
                                    hintText:
                                        'What did you think of this episode?',
                                    filled: true)),
                            const SizedBox(height: 8),
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.lock_outline,
                                      color: context.colors.primaryText,
                                      size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(
                                          '${friend?.label ?? 'Your friend'} can read this once they log ${_target.code}, even if they haven’t started the show yet. Keep later episodes out of your message.',
                                          style: TextStyle(
                                              color: context.colors.light)))
                                ]),
                            if (_error != null)
                              Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Text(_error!,
                                      style: TextStyle(
                                          color: context.colors.danger))),
                            const SizedBox(height: 20),
                            FilledButton.icon(
                                onPressed: _sending ||
                                        friend == null ||
                                        _text.text.trim().isEmpty
                                    ? null
                                    : _send,
                                icon: const Icon(Icons.send_outlined, size: 19),
                                label: Text(
                                    _sending
                                        ? 'Sending…'
                                        : friend == null
                                            ? 'Send message'
                                            : 'Send to ${friend.label}',
                                    textAlign: TextAlign.center))
                          ]))
                    ])))));
  }
}
