import 'package:flutter/material.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../models/pair_collection.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/sheets/unified_plan_sheets.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watchlist/data/watchlist_data_service.dart';
import 'package:flixie_app/features/watchlist/models/watchlist_show_entry.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'controllers/saved_for_us_controller.dart';
import 'widgets/pair_widgets.dart';
import 'widgets/save_for_us_sheet.dart';

Future<void> openPairPlan(BuildContext context, PairTitle title) async {
  final c = context.read<SavedForUsController>();
  final user = context.read<AuthProvider>().dbUser;
  final friend = c.selected?.user;
  if (user == null || friend == null || user.id != c.owner) return;
  if (title.planId case final id?) {
    await GoRouter.maybeOf(context)?.push('/plans/${Uri.encodeComponent(id)}');
    if (context.mounted && c.owner == user.id) await c.load(open: true);
    return;
  }
  final media = title.media;
  final plan = await showPlanSheet<UnifiedWatchPlan>(
      context,
      user.id,
      Builder(
          builder: (sheet) => UnifiedPlanComposer(
              guided: true,
              viewer: WatchRequestUser(
                  id: user.id,
                  username: user.username,
                  avatar: user.avatar,
                  profileBadges: user.profileBadges),
              initialMovie: media,
              initialFriendId: friend.id,
              onSaved: (saved) => Navigator.pop(sheet, saved))));
  if (plan != null && context.mounted && c.owner == user.id) {
    await GoRouter.maybeOf(context)?.push('/plans/${plan.id}');
    if (context.mounted && c.owner == user.id) await c.load(open: true);
  }
}

Future<void> chooseSavedTitle(BuildContext context) async {
  final c = context.read<SavedForUsController>();
  final owner = c.owner, friend = c.selected;
  if (owner == null || friend == null) return;
  final selected =
      await pairSheet<MovieShort>(context, owner, _SavedTitles(c, owner));
  if (selected != null && context.mounted && owner == c.owner) {
    await showSaveForUs(context, selected, friendId: friend.user.id);
  }
}

class _SavedTitles extends StatefulWidget {
  const _SavedTitles(this.controller, this.owner);
  final SavedForUsController controller;
  final String owner;
  @override
  State<_SavedTitles> createState() => _SavedTitlesState();
}

class _SavedTitlesState extends State<_SavedTitles> {
  late Future<List<MovieShort>> _list = _fetch();
  String _query = '';
  Future<List<MovieShort>> _fetch() async {
    final result = await const WatchlistDataService().getSavedTitles(
        widget.owner,
        current: () => mounted && widget.owner == widget.controller.owner);
    final titles = [
      for (final row in result.movies)
        if (row.removed != true && row.movie != null)
          MovieShort(
              id: row.movieId,
              name: row.movie!.title,
              poster: row.movie!.posterPath,
              releaseDate: row.movie!.releaseDate),
      for (final show in result.shows.map(WatchlistShowEntry.fromJson))
        if (!show.removed)
          MovieShort(
              id: show.showId,
              name: show.title,
              poster: show.posterPath,
              mediaType: 'show',
              releaseDate: show.firstAirDate)
    ];
    final collection = widget.controller.collection;
    final taken = {
      if (collection != null)
        ...[
          ...collection.pending,
          ...collection.items
              .where((t) => t.agreed || t.group == PairGroup.together)
        ].map((t) => t.media.homeKey)
    };
    return titles.where((t) => !taken.contains(t.homeKey)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const PairHeading('Add from Watchlist'),
        FutureBuilder<List<MovieShort>>(
            future: _list,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton(
                    onPressed: () => setState(() {
                          _list = _fetch();
                        }),
                    child: const Text('Couldn’t load Watchlist. Retry'));
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              if (snapshot.requireData.isEmpty) {
                return const Text(
                    'Save a new film or show to your Watchlist to invite a friend.');
              }
              final rows = snapshot.requireData
                  .where((t) => t.name.toLowerCase().contains(_query))
                  .toList();
              return Column(children: [
                TextField(
                    decoration: const InputDecoration(
                        hintText: 'Search Watchlist',
                        prefixIcon: Icon(Icons.search)),
                    onChanged: (s) => setState(() {
                          _query = s.trim().toLowerCase();
                        })),
                if (rows.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No matching titles.'))
                else
                  SizedBox(
                      height: MediaQuery.sizeOf(context).height * .45,
                      child: ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (_, i) => PairMediaRow(rows[i],
                              width: 46,
                              onTap: () => Navigator.pop(context, rows[i]))))
              ]);
            })
      ]);
}

Future<void> logPairWatch(BuildContext context, MovieShort media) async {
  final c = context.read<SavedForUsController>();
  final owner = c.owner, friend = c.selected?.user;
  if (owner == null || friend == null) return;
  final reply = await pairSheet<String>(context, owner, _Log(media));
  if (!context.mounted || owner != c.owner || reply == null) return;
  if (reply == 'episodes') {
    await GoRouter.maybeOf(context)?.push('/shows/${media.id}');
    if (context.mounted && owner == c.owner) await c.load(open: true);
  } else {
    pairNotice(context, reply);
  }
}

class _Log extends StatefulWidget {
  const _Log(this.media);
  final MovieShort media;
  @override
  State<_Log> createState() => _LogState();
}

class _LogState extends State<_Log> {
  final _id = const Uuid().v4();
  bool _together = true, _yesterday = false, _submitting = false;
  String? _error;
  Future<void> _submit(SavedForUsController c) async {
    final friend = c.selected?.user, owner = c.owner;
    if (friend == null || owner == null || _submitting) return;
    if (!_together && widget.media.isShow) {
      Navigator.pop(context, 'episodes');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final now = DateTime.now();
    final date = DateTime(now.year, now.month, now.day - (_yesterday ? 1 : 0));
    final failure = await c.change(friend.id, () async {
      if (_together) {
        await c.service.send(friend.id, widget.media, _id, date: date);
      } else {
        await UserService.logMovieWatch(
            owner,
            LogMovieWatchRequest(
                movieId: widget.media.id,
                draftId: _id,
                watchedAt: (_yesterday
                        ? DateTime(date.year, date.month, date.day, 12)
                        : now)
                    .toUtc()
                    .toIso8601String()));
        if (!mounted || owner != c.owner) return;
        context.read<AuthProvider>().markChanged(ActivityArea.diary);
        context.read<WatchSoonController?>()?.watchLogged(widget.media.id);
      }
    });
    if (!mounted || owner != c.owner) return;
    if (failure != null) {
      setState(() {
        _error = failure;
        _submitting = false;
      });
      return;
    }
    Navigator.pop(context,
        _together ? 'Confirmation requested.' : 'Saved to your diary.');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SavedForUsController>();
    final peer = state.selected?.user;
    if (peer == null) return const Text('This collection has changed.');
    final episodes = !_together && widget.media.isShow;
    return AbsorbPointer(
        absorbing: _submitting,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const PairHeading('Log a watch'),
          PairMediaRow(widget.media, width: 50),
          if (!episodes) ...[
            const Text('When did you watch it?'),
            Wrap(spacing: 12, children: [
              for (final yesterday in [false, true])
                FlixiePill.choice(
                    label: Text(yesterday ? 'Yesterday' : 'Today'),
                    selected: yesterday == _yesterday,
                    onSelected: (_) => setState(() => _yesterday = yesterday))
            ])
          ],
          for (final together in [false, true])
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: together
                    ? FriendAvatar(peer, size: 34)
                    : const Icon(Icons.person_outline),
                title: Text(together ? 'With ${peer.label}' : 'Just me'),
                trailing: Icon(_together == together
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked),
                selected: together == _together,
                onTap: () => setState(() => _together = together)),
          Text(_together
              ? 'We’ll add this to Watched together when ${peer.label} confirms. Your individual diaries stay separate.'
              : episodes
                  ? 'Choose which episodes you watched on the show page.'
                  : 'Only your diary will be updated.'),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 14),
          FilledButton(
              onPressed: _submitting ? null : () => _submit(state),
              child: Text(_submitting
                  ? 'Saving…'
                  : _together
                      ? 'Ask ${peer.label} to confirm'
                      : episodes
                          ? 'Choose episodes'
                          : 'Log in my diary'))
        ]));
  }
}
