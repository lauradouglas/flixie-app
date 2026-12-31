import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/pair_widgets.dart';
import '../../models/friendship_history.dart';
import '../controllers/friendship_films_controller.dart';
import '../widgets/film_widgets.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import '../widgets/film_details.dart';
import '../widgets/film_recap.dart';

Future<void> openFriendshipFilms(BuildContext context,
    {String? friendId}) async {
  final auth = context.read<AuthProvider>();
  final owner = auth.dbUser?.id;
  if (owner == null) return;
  await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      builder: (_) => AccountPromptGuard(
          owner: owner,
          child: FriendshipFilmsPage(owner: owner, initialFriend: friendId))));
}

class FriendshipFilmsPage extends StatefulWidget {
  const FriendshipFilmsPage(
      {super.key, required this.owner, this.initialFriend, this.recapYear});
  final int? recapYear;
  final String owner;
  final String? initialFriend;
  @override
  State<FriendshipFilmsPage> createState() => _PageState();
}

class _PageState extends State<FriendshipFilmsPage>
    with WidgetsBindingObserver {
  late final FriendshipFilmsController c;
  bool _concealed = false;
  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    c = FriendshipFilmsController(
        widget.owner, () => mounted && auth.dbUser?.id == widget.owner);
    WidgetsBinding.instance.addObserver(this);
    EndorsementChanges.instance.addListener(_refresh);
    c.load(friend: widget.initialFriend, year: widget.recapYear).then((_) {
      if (mounted &&
          widget.recapYear != null &&
          c.history?.recap?.year == widget.recapYear) {
        c.go(FilmView.recap);
      }
    });
  }

  void _refresh() {
    if (c.active && !_concealed) c.load();
  }

  @override
  void dispose() {
    EndorsementChanges.instance.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    c.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _concealed) {
      _concealed = false;
      _refresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _concealed = true;
      c.conceal();
    }
  }

  void _back() {
    if (c.view == FilmView.friends) {
      Navigator.pop(context);
    } else {
      c.back();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final h = c.history;
        final home = c.view == FilmView.friends || c.view == FilmView.pair;
        final back =
            home || h == null ? 'Close Friends' : 'You & ${h.friend.label}';
        final Widget body;
        if (c.error != null) {
          body = Column(children: [
            Text(c.error!),
            TextButton(onPressed: c.load, child: const Text('Try again'))
          ]);
        } else if (c.view == FilmView.friends) {
          body =
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Your friendship in films',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 7),
            Text(
                c.friends.isEmpty && !c.busy
                    ? 'Become Close Friends to start your first movie night.'
                    : 'Choose a Close Friend to look back at what you’ve watched together.',
                style: TextStyle(color: context.colors.light)),
            const SizedBox(height: 12),
            FilmRows([
              for (final f in c.friends)
                FilmLink(
                    f.user.label,
                    [
                      if (f.count > 0 || f.incoming == 0)
                        '${filmCount(f.count)} together',
                      if (f.incoming > 0)
                        '${f.incoming} ${f.incoming == 1 ? 'watch' : 'watches'} to confirm',
                      if (f.review != null)
                        '${f.review} recap awaiting approval'
                    ].join(' · '),
                    leading: FriendAvatar(f.user, size: 52),
                    onTap: () => c.load(friend: f.user.id, year: f.review))
            ]),
            const FilmNotice(
                'Your Close Friends appear here once a request is accepted.')
          ]);
        } else if (h == null) {
          body = const SizedBox.shrink();
        } else {
          body = switch (c.view) {
            FilmView.nights => MovieNights(c, h),
            FilmView.taste => TasteMatch(c, h),
            FilmView.picks || FilmView.shows => PicksAndShows(c, h),
            FilmView.recap => FilmRecapView(c, h),
            _ => _Overview(c, h)
          };
        }
        return PopScope(
            canPop: c.view == FilmView.friends,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop) c.back();
            },
            child: Scaffold(
                backgroundColor: context.colors.background,
                body: SafeArea(
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 540),
                            child: Column(children: [
                              Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(6, 4, 16, 4),
                                  child: Row(children: [
                                    Expanded(
                                        child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: TextButton.icon(
                                                onPressed: _back,
                                                icon: const Icon(
                                                    Icons.chevron_left),
                                                label: Text(back)))),
                                    const FlixieWordmark(fontSize: 22)
                                  ])),
                              if (c.busy) const LinearProgressIndicator(),
                              Expanded(
                                  child: RefreshIndicator(
                                      onRefresh: () async {
                                        if (!c.busy) await c.load();
                                      },
                                      child: SingleChildScrollView(
                                          key: ValueKey(c.view),
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          padding: const EdgeInsets.fromLTRB(
                                              18, 4, 18, 20),
                                          child: IgnorePointer(
                                              ignoring: c.busy,
                                              child: SizedBox(
                                                  width: double.infinity,
                                                  child: body)))))
                            ]))))));
      });
}

class _Overview extends StatelessWidget {
  const _Overview(this.c, this.h);
  final FriendshipFilmsController c;
  final FriendshipHistory h;
  @override
  Widget build(BuildContext context) {
    final friend = h.friend, recap = h.recap;
    final count = h.films.length;
    final plans = h.planCount();
    final ratings = h.shared('ratings'),
        picks = h.shared('picks'),
        shows = h.shared('shows');
    final score = h.stats.match, genre = h.stats.genre;
    final oneEach = h.hits.any((p) => p.mine) && h.hits.any((p) => !p.mine);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Your friendship in films',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800)),
      TextButton(
          onPressed: () => c.go(FilmView.friends),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            PairAvatars(friend, size: 35),
            const SizedBox(width: 8),
            Flexible(
                child: Text('You & ${friend.label}',
                    style: TextStyle(color: context.colors.textPrimary))),
            const Icon(Icons.expand_more, size: 19)
          ])),
      if (count > 0) ...[
        FilmFan([for (final n in h.films) n.movie],
            onTap: (movie) => openNight(context, c, h,
                h.films.firstWhere((m) => m.movie.id == movie.id))),
        InkWell(
            onTap: () => c.go(FilmView.nights),
            child: Padding(
                padding: const EdgeInsets.only(bottom: 16, top: 4),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Flexible(
                        child: Text('${filmCount(count)} together',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800))),
                    Icon(Icons.chevron_right, color: context.colors.primaryText)
                  ]),
                  const SizedBox(height: 4),
                  if (plans > 0)
                    Text(completedPlans(plans),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.colors.primaryText)),
                  if (h.firstNight case final first?)
                    Text(
                        'It all started with ${first.movie.name} on ${nightDate(first.date)}.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: context.colors.light))
                ])))
      ] else ...[
        const SizedBox(height: 24),
        Center(child: PairAvatars(friend, size: 60)),
        const Center(child: FilmSection('Your first film together')),
        Text(
            h.pending.isEmpty
                ? 'Log the same Watch Plan with ${friend.label} or confirm a movie night in Saved for us to start your history.'
                : 'A movie night enters your history once you both confirm it.',
            textAlign: TextAlign.center),
        const SizedBox(height: 16)
      ],
      if (h.pending.isNotEmpty) pendingWatches(context, c, h),
      FilmRows([
        if (ratings)
          FilmLink(
              score == null ? 'Your taste match' : '$score% taste match',
              score == null
                  ? 'Rate three films together to see your match.'
                  : genre == null
                      ? 'Compare your ratings.'
                      : 'You both love ${genre.toLowerCase()}.',
              icon: Icons.favorite_border,
              onTap: () => c.go(FilmView.taste)),
        if (picks)
          FilmLink(
              '${h.hits.length} ${h.hits.length == 1 ? 'recommendation' : 'recommendations'} you loved',
              oneEach && h.hits.length == 2
                  ? 'You picked one for each other.'
                  : 'Picks you watched and rated at least 8/10.',
              icon: Icons.star_border_rounded,
              onTap: () => c.go(FilmView.picks)),
        if (shows)
          FilmLink(
              '${h.shows.length} ${h.shows.length == 1 ? 'show' : 'shows'} you’re both watching',
              h.shows.isEmpty
                  ? 'Find the episodes you’ve both seen.'
                  : h.shows.take(2).map((t) => t.media.name).join(' and '),
              icon: Icons.tv,
              onTap: () => c.go(FilmView.shows)),
        if (!ratings && !picks && !shows)
          FilmLink('Choose what to share',
              'Compare ratings, recommendations and shows when you both opt in.',
              icon: Icons.lock_outline, onTap: () => editPrivacy(context, c, h))
      ], panel: true),
      const SizedBox(height: 18),
      if (recap != null)
        FilledButton.icon(
            icon: const Icon(Icons.confirmation_number_outlined, size: 20),
            onPressed: () => c.go(FilmView.recap),
            label: Text(
                recap.status == 'pending' && !recap.mine
                    ? 'Review your ${recap.year} recap'
                    : 'See your ${recap.year} recap',
                textAlign: TextAlign.center)),
      TextButton.icon(
          onPressed: () => editPrivacy(context, c, h),
          icon: const Icon(Icons.lock_outline, size: 16),
          label: const Text('Only you two · Privacy')),
    ]);
  }
}
