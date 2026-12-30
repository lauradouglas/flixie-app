import 'package:flixie_app/features/close_friends/presentation/pages/recommendations_page.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/close_friends_sheet.dart';
import 'dart:async';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import '../../data/people_cache.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../data/starred_people.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import '../../data/community_service.dart';

/// Private account-synced stars; no public friendship ranking.
class PeopleDirectory extends StatefulWidget {
  const PeopleDirectory(
      {super.key,
      required this.userId,
      required this.friends,
      this.service = const CommunityService(),
      this.active = true,
      this.actions});
  final String userId;
  final List<FriendshipUser> friends;
  final CommunityService service;
  final bool active;
  final Widget? actions;

  @override
  State<PeopleDirectory> createState() => _PeopleDirectoryState();
}

class _PeopleDirectoryState extends State<PeopleDirectory>
    with WidgetsBindingObserver {
  Set<String> get _stars => StarredPeople.instance.ids;
  final _cache = PeopleCache.instance;
  Timer? _search;
  String _query = '';
  bool _showFollowing = false, _saving = false;
  bool _starsFailed = false, _needsStarsRefresh = false;
  final Set<String> _busy = {};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PeopleCache.instance.selectAccount(widget.userId);
    StarredPeople.instance.addListener(_starsChanged);
    _readStars();
    _cache.addListener(_cacheChanged);
  }

  @override
  void didUpdateWidget(covariant PeopleDirectory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      PeopleCache.instance.selectAccount(widget.userId);
      _search?.cancel();
      _query = '';
      _showFollowing = _saving = _starsFailed = false;
      _busy.clear();
      _needsStarsRefresh = true;
    }
    if (!identical(oldWidget.friends, widget.friends)) {
      _needsStarsRefresh = true;
    }
    if (_canSyncStars && _needsStarsRefresh) {
      _needsStarsRefresh = false;
      _readStars();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_canSyncStars) {
      _needsStarsRefresh = false;
      _readStars();
    } else {
      _needsStarsRefresh = true;
    }
  }

  bool get _canSyncStars =>
      widget.active &&
      TickerMode.valuesOf(context).enabled &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_canSyncStars || !_needsStarsRefresh) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _canSyncStars && _needsStarsRefresh) {
        _needsStarsRefresh = false;
        _readStars();
      }
    });
  }

  void _starsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _readStars() async {
    final userId = widget.userId;
    try {
      await StarredPeople.instance.refresh();
      if (mounted && widget.userId == userId) {
        setState(() => _starsFailed = false);
      }
    } catch (error) {
      // Social can stay mounted behind Home. Keep background failures in the
      // directory instead of posting a snackbar over an unrelated screen.
      apiLogger.w(
          'Starred people sync failed (${error is ApiException ? error.statusCode : error.runtimeType})');
      if (mounted && widget.userId == userId) {
        setState(() => _starsFailed = true);
      }
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _star(String id) async {
    final userId = widget.userId;
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final starred = !_stars.contains(id);
      await StarredPeople.instance.setStar(id, starred);
      if (starred && _cache.userId == userId) {
        _cache.starredOutsidePage(id);
        if (mounted && _showFollowing && _cache.following == null) {
          _loadFollowing();
        }
      }
    } catch (_) {
      if (mounted && widget.userId == userId) {
        _message('Couldn’t save starred friends. Try again.');
      }
    } finally {
      if (mounted && widget.userId == userId) setState(() => _saving = false);
    }
  }

  void _cacheChanged() {
    if (!mounted || PeopleCache.instance.userId != widget.userId) return;
    setState(() {});
  }

  @override
  void dispose() {
    _search?.cancel();
    _cache.removeListener(_cacheChanged);
    StarredPeople.instance.removeListener(_starsChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _loadFollowing({bool refresh = false, bool more = false}) {
    _search?.cancel();
    if (!mounted || !_showFollowing || _cache.userId != widget.userId) return;
    unawaited(_cache.load(widget.service.followedPeople,
        query: _query, refresh: refresh, more: more));
    setState(() {});
  }

  void _searchChanged(String value) {
    _search?.cancel();
    setState(() => _query = value.trim().toLowerCase());
    if (!_showFollowing || _cache.covers(_query)) return;
    _search = Timer(const Duration(milliseconds: 250), _loadFollowing);
  }

  Future<void> _unfollow(FriendshipUser person) async {
    final userId = widget.userId;
    if (_busy.contains(person.id)) return;
    setState(() => _busy.add(person.id));
    try {
      await widget.service.follow('profiles/${person.id}', false);
    } catch (_) {
      if (mounted && widget.userId == userId) {
        _message('Couldn’t unfollow. Try again.');
      }
    } finally {
      if (mounted && widget.userId == userId) {
        setState(() => _busy.remove(person.id));
      }
    }
  }

  String _name(FriendshipUser u) => [u.firstName, u.lastName]
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .join(' ')
          .trim()
          .isEmpty
      ? u.username
      : [u.firstName, u.lastName].whereType<String>().join(' ').trim();
  Widget _row(FriendshipUser u, {bool isFriend = false}) {
    return Row(children: [
      Expanded(
          child: InkWell(
        onTap: () async {
          await context.push('/community/profiles/${u.id}');
          if (mounted && _showFollowing) _loadFollowing(refresh: true);
        },
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(children: [
              ProfileAvatarView(
                  avatar: u.avatar,
                  fallbackColor: Theme.of(context).colorScheme.primary,
                  fallbackText: u.username.isEmpty ? '?' : u.username[0],
                  size: 44,
                  profileBadges: u.profileBadges),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_name(u),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                        '@${u.username}${_showFollowing && isFriend ? ' · Friends' : ''}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ])),
            ])),
      )),
      if (_showFollowing)
        _busy.contains(u.id)
            ? const SizedBox(
                width: 44,
                height: 44,
                child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2)))
            : PopupMenuButton<String>(
                tooltip: 'Following ${u.username}',
                onSelected: (_) => _unfollow(u),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'unfollow', child: Text('Unfollow'))
                ],
                child: MediaQuery.sizeOf(context).width < 400 ||
                        MediaQuery.textScalerOf(context).scale(14) > 18
                    ? const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.person_outline))
                    : const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('Following'),
                          Icon(Icons.expand_more, size: 18)
                        ])),
              ),
      IconButton(
          tooltip: _stars.contains(u.id)
              ? 'Unstar ${u.username}'
              : 'Star ${u.username}',
          onPressed: _saving ? null : () => _star(u.id),
          icon: Icon(
              _stars.contains(u.id)
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              color: _stars.contains(u.id) ? Colors.amber : null)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final friendIds = {
      if (_showFollowing)
        for (final friend in widget.friends) friend.id
    };
    final current = _cache.userId == widget.userId && _cache.covers(_query);
    final loading = !current || _cache.loading;
    final following = current ? _cache.following : null;
    final people = (_showFollowing
            ? following ?? const <FriendshipUser>[]
            : widget.friends)
        .where(
            (u) => '${_name(u)} ${u.username}'.toLowerCase().contains(_query))
        .toList()
      ..sort((a, b) {
        final priority =
            (_stars.contains(b.id) ? 1 : 0) - (_stars.contains(a.id) ? 1 : 0);
        return _showFollowing && priority != 0
            ? priority
            : _name(a).toLowerCase().compareTo(_name(b).toLowerCase());
      });
    final starred = people.where((u) => _stars.contains(u.id)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!_showFollowing) ...[
        const RecommendationsEntry(fromFriends: true),
        CloseFriendsEntry(active: widget.active),
      ],
      TextField(
          key: ValueKey(widget.userId),
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
              hintText: 'Search people',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: context.colors.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none)),
          onChanged: _searchChanged),
      const SizedBox(height: 12),
      if (widget.actions != null) ...[
        widget.actions!,
        const SizedBox(height: 16),
      ],
      Wrap(spacing: 8, children: [
        FlixiePill.choice(
            label: Text('Friends ${widget.friends.length}'),
            selected: !_showFollowing,
            onSelected: (_) {
              _search?.cancel();
              setState(() => _showFollowing = false);
            }),
        FlixiePill.choice(
            label: const Text('Following'),
            selected: _showFollowing,
            onSelected: (_) {
              setState(() => _showFollowing = true);
              _loadFollowing();
            }),
      ]),
      const SizedBox(height: 16),
      if (_starsFailed)
        Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text('Couldn’t sync starred people.'),
              TextButton(onPressed: _readStars, child: const Text('Retry')),
            ]),
      if (_showFollowing) ...[
        const Text('People whose posts appear in your Following feed'),
        for (final person in people)
          _row(person, isFriend: friendIds.contains(person.id)),
        if (loading)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()))
        else if (_cache.failed)
          TextButton(
              onPressed: () =>
                  _loadFollowing(refresh: true, more: _cache.retryMore),
              child: const Text('Couldn’t load following. Retry'))
        else if (_cache.hasMore)
          TextButton(
              onPressed: () => _loadFollowing(more: true),
              child: const Text('Load more people'))
        else if (people.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text('No people found.')),
        const SizedBox(height: 12),
        const Text('Unfollowing a friend keeps your friendship.'),
      ] else ...[
        if (starred.isNotEmpty) ...[
          const Text('Starred', style: TextStyle(fontWeight: FontWeight.w700)),
          ...starred.map(_row),
          const Divider()
        ],
        const Text('All friends · A–Z',
            style: TextStyle(fontWeight: FontWeight.w700)),
        ...people.where((u) => !_stars.contains(u.id)).map(_row),
        if (people.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text(
                  'No friends found. Find friends using the button above.')),
      ],
    ]);
  }
}
