import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flixie_app/features/movies/data/search_service.dart';
import 'package:flixie_app/features/sharing/models/chat_share_media.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/sharing/presentation/widgets/media_share_sheet.dart';
import 'package:flixie_app/features/social/presentation/widgets/friend_search_scope.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../models/close_friend_request.dart';
import '../../models/watchlist_suggestion.dart';
import '../controllers/close_friends_controller.dart';
import 'friend_identity.dart';

bool canRecommendTitle(BuildContext context) =>
    context.select<CloseFriendsController?, String?>((state) => state?.owner) !=
    null;

class RecommendTitleAction extends StatelessWidget {
  const RecommendTitleAction(this.media, {super.key, this.compact = false});
  final ChatShareMedia media;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    if (!canRecommendTitle(context)) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
        onPressed: () => showRecommendationComposer(context, media),
        icon: const Icon(Icons.send_outlined, size: 20),
        style: TextButton.styleFrom(
            foregroundColor: context.colors.primaryText,
            minimumSize: const Size(0, 48)),
        label: Text(compact ? 'Recommend' : 'Recommend to a friend'));
  }
}

Future<void> recommendToFriend(BuildContext context, String id,
    {FriendshipUser? invitee}) async {
  final owner = context.read<CloseFriendsController>().owner;
  if (owner == null) return;
  final title = await showModalBottomSheet<MovieShort>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .86, maxWidth: 600),
      builder: (_) => AccountPromptGuard(
          owner: owner,
          child: MovieSearchSheet(
              title: 'Recommend a film or show',
              searchLabel: 'Search films and TV shows',
              searchMovies: (q) async {
                final results = await SearchService.search(q, type: 'all');
                return [
                  for (final item in results.results)
                    if (item.movie case final movie?)
                      movie
                    else if (item.show case final show?)
                      MovieShort(
                          id: show.id,
                          name: show.name,
                          poster: show.posterPath,
                          releaseDate: show.firstAirDate,
                          mediaType: 'show')
                ];
              })));
  if (!context.mounted ||
      title == null ||
      context.read<CloseFriendsController>().owner != owner) {
    return;
  }
  await showRecommendationComposer(
      context,
      ChatShareMedia(
          id: title.id,
          title: title.name,
          posterPath: title.poster,
          isShow: title.isShow),
      recipientId: id,
      invitee: invitee);
}

Future<void> showRecommendationComposer(
    BuildContext context, ChatShareMedia media,
    {String? recipientId, FriendshipUser? invitee}) async {
  final state = context.read<CloseFriendsController>();
  final owner = state.owner;
  if (owner == null) return;
  final notice = await showMediaShareSheet<String>(
      context: context,
      builder: (_) => AccountPromptGuard(
          owner: owner, child: _Composer(media, owner, recipientId, invitee)));
  if (context.mounted && state.owner == owner && notice != null) {
    ScaffoldMessenger.of(context).showFlixieToast(
        FlixieToast(type: FlixieToastType.info, content: Text(notice)));
  }
}

class _Composer extends StatefulWidget {
  const _Composer(this.media, this.owner, this.recipientId, this.invitee);
  final FriendshipUser? invitee;
  final String? recipientId;
  final ChatShareMedia media;
  final String owner;
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  late Future<List<FriendshipUser>> _people = _fetch();
  final _note = TextEditingController();
  late FriendshipUser? _selected = widget.invitee;
  String? _error;
  bool _sending = false;
  late bool _inviting = widget.invitee != null;
  final _pending = <String, CloseFriendRequest>{};
  final _eligible = <String>{};

  Future<List<FriendshipUser>> _directory() async {
    final service = context.read<CloseFriendsController>().service;
    final (all, membership) =
        await (service.directory(widget.owner), service.membership()).wait;
    _pending
      ..clear()
      ..addEntries(membership.requests.map((r) => MapEntry(r.person.id, r)));
    final excluded = {
      ..._eligible,
      for (final user in membership.friends) user.id
    };
    return all.where((user) => !excluded.contains(user.id)).toList();
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      if (_selected != null) {
        _selected = null;
        _note.clear();
      } else {
        _inviting = false;
        _people = _fetch();
      }
    });
  }

  Future<List<FriendshipUser>> _fetch() async {
    final people =
        await context.read<CloseFriendsController>().service.recipients();
    if (widget.recipientId == null) {
      _eligible
        ..clear()
        ..addAll(people.map((p) => p.id));
      return people;
    }
    final allowed = people.where((p) => p.id == widget.recipientId).toList();
    if (mounted) setState(() => _selected = allowed.firstOrNull);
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
      if (_inviting) {
        final sent = await state.inviteWithRecommendation(person,
            titleId: widget.media.id,
            isShow: widget.media.isShow,
            note: _note.text);
        if (!sent) throw StateError('Close Friends busy');
        if (mounted &&
            state.owner == widget.owner &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(
              context, 'Invite and recommendation sent to ${person.label}.');
        }
        return;
      }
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
        if (e is ApiException &&
            e.statusCode == 404 &&
            widget.invitee != null) {
          _error = 'You can’t send this invitation any more.';
        } else if (e is ApiException && e.statusCode == 404) {
          _selected = null;
          _note.clear();
          _error = 'You can’t send this recommendation any more.';
          _people = _inviting ? _directory() : _fetch();
        } else if (e is ApiException && e.statusCode == 409) {
          _error = switch (e.code) {
            'REQUEST_PENDING' =>
              'An invite is already pending. Check Close Friends for its status.',
            'ALREADY_SENT' =>
              'You’ve already recommended this title to ${person.label}.',
            'ALREADY_CLOSE' =>
              'You’re already Close Friends. Reopen Recommend to send the title directly.',
            _ => e.message,
          };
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
        for (final (i, person) in people.indexed) ...[
          if (i != 0) Divider(height: 1, color: context.colors.tabBarBorder),
          if (_inviting && _pending[person.id] != null)
            FriendIdentity(person,
                action: Text(
                    _pending[person.id]!.incoming
                        ? 'Invited you'
                        : 'Invite sent',
                    style: TextStyle(color: context.colors.light)))
          else
            Semantics(
                button: true,
                child: InkWell(
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _selected = person;
                        _error = null;
                      });
                    },
                    child: FriendIdentity(person,
                        compactAction: true,
                        action: Icon(Icons.chevron_right_rounded,
                            color: context.colors.light)))),
        ]
      ]);

  Widget _picker() => FutureBuilder<List<FriendshipUser>>(
      future: _people,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (snapshot.hasError) {
          return TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Couldn’t load friends. Retry'),
              onPressed: () => setState(
                  () => _people = _inviting ? _directory() : _fetch()));
        }
        final people = snapshot.requireData;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (people.isEmpty)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(_inviting
                        ? 'No one else to invite yet. Add more people in Friends.'
                        : 'Become Close Friends to recommend titles. You can still share this title in a chat.'))
              else if (people.length > 4 || _inviting)
                FriendSearchScope<FriendshipUser>(
                    items: people, userOf: (p) => p, builder: _choices)
              else
                _choices(context, people),
              if (_inviting && _pending.values.any((r) => r.incoming))
                const Text('You can answer existing invites in Close Friends.'),
              if (!_inviting && widget.recipientId == null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                    icon: const Icon(Icons.person_add_alt_outlined),
                    label: const Text('Add a Close Friend',
                        textAlign: TextAlign.center),
                    onPressed: () => setState(() {
                          _inviting = true;
                          _error = null;
                          _people = _directory();
                        })),
              ],
            ]);
      });

  Widget _errorMessage() => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
          liveRegion: true,
          child:
              Text(_error!, style: TextStyle(color: context.colors.danger))));

  Widget _review(FriendshipUser person) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        FriendIdentity(person, action: const SizedBox.shrink()),
        if (_inviting) ...[
          const SizedBox(height: 8),
          Text(
              '${person.label} will see the title and your note only after accepting your Close Friend invite.'),
          const SizedBox(height: 8),
          Text(closeFriendMatchingInfo,
              style: TextStyle(color: context.colors.light)),
        ],
        const SizedBox(height: 16),
        const Text('Personal note (optional)',
            style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(
            controller: _note,
            enabled: !_sending,
            maxLength: 240,
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(
                helperText: 'Keep it spoiler-free.',
                helperMaxLines: 3,
                border: OutlineInputBorder())),
        const SizedBox(height: 16),
        if (_error != null) _errorMessage(),
        FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: const Icon(Icons.send_outlined, size: 19),
            label: Text(
                _sending
                    ? 'Sending…'
                    : _inviting
                        ? 'Send invite & recommendation'
                        : 'Send to ${person.label}',
                textAlign: TextAlign.center)),
      ]);

  @override
  Widget build(BuildContext context) {
    final media = widget.media;
    return Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
              child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: context.colors.medium,
                      borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 8),
          Row(children: [
            if (widget.recipientId == null && (_inviting || _selected != null))
              IconButton(
                  onPressed: _sending ? null : _back,
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_rounded)),
            Expanded(
                child: Text(
                    _inviting
                        ? (_selected == null
                            ? 'Add a Close Friend'
                            : 'Invite & recommend')
                        : 'Recommend to a Close Friend',
                    style: Theme.of(context).textTheme.headlineSmall)),
            IconButton(
                onPressed: _sending ? null : () => Navigator.pop(context),
                tooltip: 'Close',
                icon: const Icon(Icons.close))
          ]),
          const SizedBox(height: 14),
          Row(children: [
            if (media.posterPath?.isNotEmpty == true) ...[
              ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CachedNetworkImage(
                      imageUrl:
                          'https://image.tmdb.org/t/p/w342${media.posterPath}',
                      width: 44,
                      height: 66,
                      fit: BoxFit.contain,
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.image_outlined))),
              const SizedBox(width: 12),
            ],
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(media.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(media.isShow ? 'TV show' : 'Film',
                      style: TextStyle(color: context.colors.light)),
                ])),
          ]),
          const SizedBox(height: 14),
          if (_error != null && _selected == null) _errorMessage(),
          if (_selected case final person?) _review(person) else _picker(),
        ]));
  }
}
