import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/presentation/widgets/friend_identity.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/pair_widgets.dart';
import '../../models/friendship_history.dart';
import '../controllers/friendship_films_controller.dart';
import '../widgets/film_widgets.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';

Widget _done(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: FilledButton(
        onPressed: () => Navigator.pop(context), child: const Text('Done')));

Future<void> openNight(BuildContext context, FriendshipFilmsController c,
    FriendshipHistory h, FilmNight n,
    {bool split = false}) async {
  final first = n == h.firstNight;
  final friend = h.friend;
  final mine = n.myScore, theirs = n.theirScore;
  final hit =
      h.hits.where((p) => p.media.homeKey == n.movie.homeKey).firstOrNull;
  final movie = n.movie;
  final year = DateTime.tryParse(movie.releaseDate ?? '')?.year;
  await filmSheet<void>(
      context,
      c,
      split
          ? 'Biggest disagreement'
          : first
              ? 'Your first film together'
              : 'Movie night',
      (sheet) => [
            Row(children: [
              PairPoster(movie, width: 81),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(movie.name,
                        style: Theme.of(context).textTheme.titleLarge),
                    Text(
                        ['Film', if (year != null) '$year', ...movie.genres]
                            .join(' · '),
                        style: TextStyle(
                            color: context.colors.light, fontSize: 13)),
                    const SizedBox(height: 12),
                    Text(nightDate(n.date)),
                    Row(children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: context.colors.primaryText),
                      const SizedBox(width: 5),
                      Expanded(
                          child: Text(
                              n.watchPlan
                                  ? 'Completed Watch Plan'
                                  : 'Both confirmed',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)))
                    ])
                  ]))
            ]),
            if (h.shared('ratings')) ...[
              const SizedBox(height: 16),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (user, name, score) in [
                  (viewer(context), 'You', mine),
                  (friend, friend.label, theirs)
                ])
                  Expanded(
                      child: Column(children: [
                    FriendAvatar(user, size: 36),
                    const SizedBox(height: 4),
                    Text(name, textAlign: TextAlign.center),
                    const SizedBox(height: 5),
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: FilmScore(score, full: true))
                  ]))
              ]),
              if (mine != null && theirs != null)
                Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                        mine == theirs
                            ? 'You both gave ${movie.name} a $mine out of 10.'
                            : 'Your ratings were ${_apart((mine - theirs).abs())}.',
                        textAlign: TextAlign.center))
            ],
            if (hit != null)
              FilmNotice(_credit(hit, friend.label), icon: Icons.star_outline),
            _done(sheet)
          ]);
}

String _apart(int n) => '$n ${n == 1 ? 'point' : 'points'} apart';

Widget pendingWatches(BuildContext context, FriendshipFilmsController c,
        FriendshipHistory h) =>
    FilmRows([
      for (final n in h.pending)
        FilmLink(n.movie.name,
            '${nightDate(n.date)} · ${n.mine ? 'Waiting for ${h.friend.label}' : 'Review watch'}',
            leading: PairPoster(n.movie, width: 46), onTap: () async {
          final decision = await filmSheet<String>(
              context,
              c,
              n.mine
                  ? 'Waiting for ${h.friend.label}'
                  : 'Did you watch ${n.movie.name} together?',
              (sheet) => [
                    PairMediaRow(n.movie, subtitle: nightDate(n.date)),
                    Text(n.mine
                        ? 'This will appear in your history when ${h.friend.label} confirms.'
                        : '${h.friend.label} marked this as watched together. Confirm to add this night to your shared history.'),
                    const SizedBox(height: 14),
                    if (!n.mine)
                      FilledButton(
                          onPressed: () => Navigator.pop(sheet, 'accept'),
                          child: const Text('Confirm watch')),
                    TextButton(
                        onPressed: () =>
                            Navigator.pop(sheet, n.mine ? 'cancel' : 'decline'),
                        child: Text(n.mine ? 'Cancel request' : 'Decline')),
                    TextButton(
                        onPressed: () => Navigator.pop(sheet),
                        child: const Text('Not now'))
                  ]);
          if (decision == null || !context.mounted || !c.active) return;
          final error = await c.change(
              h, () => c.service.answer(h.friend.id, n, decision));
          if (!context.mounted || !c.active) return;
          context.read<SavedForUsController?>()?.invalidate();
          if (error != null) pairNotice(context, error, error: true);
        })
    ]);

Future<void> editPrivacy(BuildContext context, FriendshipFilmsController c,
    FriendshipHistory h) async {
  final next = Map.of(h.permissions);
  final name = h.friend.label;
  final save = await filmSheet<bool>(
      context,
      c,
      'Only you two',
      (sheet) => [
            Text(
                'You and $name can see movie nights you both confirm and Watch Plans you both log together. Each extra below appears only when you both turn it on.'),
            StatefulBuilder(
                builder: (context, update) => FilmRows([
                      for (final (key, label, detail) in [
                        (
                          'ratings',
                          'Ratings and taste',
                          'Your scores, taste match and favourite genre.'
                        ),
                        (
                          'picks',
                          'Recommendations',
                          'Picks you watched and rated at least 8/10.'
                        ),
                        (
                          'shows',
                          'Shows in common',
                          'Episodes you’ve both watched.'
                        )
                      ])
                        SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(label),
                            subtitle: Text([
                              detail,
                              if (h.theirs[key] != true) 'Off for $name.'
                            ].join(' ')),
                            value: next[key]!,
                            onChanged: (value) =>
                                update(() => next[key] = value))
                    ])),
            const FilmNotice(
                'Notes and messages stay private. Changing these settings clears recap approvals for both of you.'),
            FilledButton(
                onPressed: () => Navigator.pop(sheet, true),
                child: const Text('Save preferences'))
          ]);
  if (save != true || !c.active) return;
  final error = await c.change(h, () => c.service.privacy(h.friend.id, next));
  if (context.mounted && c.active && error != null) {
    pairNotice(context, error, error: true);
  }
}

class MovieNights extends StatelessWidget {
  const MovieNights(this.c, this.h, {super.key});
  final FriendshipFilmsController c;
  final FriendshipHistory h;
  @override
  Widget build(BuildContext context) {
    final me = viewer(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Movie nights', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 6),
      Text('${filmCount(h.films.length)} you watched together.',
          style: TextStyle(color: context.colors.light)),
      FilmRows([
        for (final n in h.nights)
          InkWell(
              onTap: () => openNight(context, c, h, n),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(children: [
                    PairPoster(n.movie, width: 54),
                    const SizedBox(width: 13),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                              [
                                if (n == h.firstNight) '♥  Your first film',
                                nightDate(n.date),
                                if (n.watchPlan) 'Watch Plan',
                              ].join(' · '),
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: context.colors.primaryText)),
                          Text(n.movie.name,
                              style: Theme.of(context).textTheme.titleMedium),
                          if (h.shared('ratings')) ...[
                            const SizedBox(height: 6),
                            Wrap(spacing: 14, runSpacing: 6, children: [
                              for (final (person, label, score) in [
                                (me, 'You', n.myScore),
                                (h.friend, h.friend.label, n.theirScore)
                              ])
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  FriendAvatar(person, size: 25),
                                  const SizedBox(width: 4),
                                  Flexible(
                                      child: Text(label,
                                          style: TextStyle(
                                              color: context.colors.light,
                                              fontSize: 12))),
                                  const SizedBox(width: 4),
                                  FilmScore(score)
                                ])
                            ])
                          ]
                        ])),
                    Icon(Icons.chevron_right,
                        size: 18, color: context.colors.primaryText)
                  ])))
      ]),
      if (h.pending.isNotEmpty) pendingWatches(context, c, h),
      TextButton(
          onPressed: () => filmSheet<void>(
              context,
              c,
              'Watching together',
              (sheet) => [
                    const Text(
                        'A movie night appears when you both log the same Watch Plan together or confirm a watch in Saved for us. The same film and date count once across both. Rewatches add nights, but each film counts once towards your taste match.'),
                    const SizedBox(height: 10),
                    const Text(
                        'Missed and separate viewings don’t count. Nights without a date stay in your history and out of yearly recaps.'),
                    _done(sheet)
                  ]),
          child: const Text('What counts as watching together?',
              textAlign: TextAlign.center))
    ]);
  }
}

class TasteMatch extends StatelessWidget {
  const TasteMatch(this.c, this.h, {super.key});
  final FriendshipFilmsController c;
  final FriendshipHistory h;
  @override
  Widget build(BuildContext context) {
    final s = h.stats;
    final split = h.films.where((n) => n.movie.id == s.splitId).firstOrNull;
    final name = h.friend.label;
    final compact = MediaQuery.sizeOf(context).width < 355 ||
        MediaQuery.textScalerOf(context).scale(14) > 17 ||
        name.length > 9;
    final muted = TextStyle(fontSize: 12, color: context.colors.light);
    final titles = s.titles.length == 2
        ? s.titles.join(' and ')
        : '${s.titles.length} films';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Taste match',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 14,
              children: [
                FriendAvatar(viewer(context), size: 50),
                Text(s.match != null ? '${s.match}%' : '${s.rated}/3',
                    style: TextStyle(
                        fontSize: 40,
                        color: context.colors.primaryText,
                        fontWeight: FontWeight.w800)),
                FriendAvatar(h.friend, size: 50)
              ])),
      Text(
          s.match != null
              ? 'You rated ${s.close} of your ${s.rated} films within one point of each other.'
              : 'You’ll see a match once you’ve both rated three films you watched together.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.colors.light)),
      const SizedBox(height: 20),
      if (h.films.isNotEmpty)
        Row(children: [
          Expanded(child: Text('Watched together', style: muted)),
          if (!compact) ...[
            for (final label in ['You', name])
              SizedBox(
                  width: 65,
                  child:
                      Text(label, textAlign: TextAlign.center, style: muted)),
            const SizedBox(width: 16)
          ]
        ]),
      FilmRows([
        for (final n in h.films)
          InkWell(
              onTap: () => openNight(context, c, h, n),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(children: [
                    PairPoster(n.movie, width: 31),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(n.movie.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          if (compact)
                            Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text('You', style: muted),
                                  FilmScore(n.myScore),
                                  Text(name, style: muted),
                                  FilmScore(n.theirScore)
                                ])
                        ])),
                    if (!compact)
                      for (final score in [n.myScore, n.theirScore])
                        SizedBox(
                            width: 65, child: Center(child: FilmScore(score))),
                    Icon(Icons.chevron_right,
                        size: 16, color: context.colors.primaryText)
                  ])))
      ]),
      if (s.genre != null)
        FilmLink('Your favourite genre is ${s.genre!.toLowerCase()}',
            '$titles averaged ${s.mean}/10 between you.',
            icon: Icons.favorite_outline),
      if (split != null)
        FilmLink(
            'Biggest disagreement', '${split.movie.name} · ${_apart(s.gap!)}',
            icon: Icons.shuffle,
            onTap: () => openNight(context, c, h, split, split: true)),
      TextButton(
          onPressed: () => filmSheet<void>(
              context,
              c,
              'How taste match works',
              (sheet) => [
                    const Text(
                        'We compare your latest ratings for films you both confirmed and rated. Scores within one point count as a match. Three matches out of four give you 75%.'),
                    const SizedBox(height: 10),
                    const Text(
                        'Your favourite genre has the highest average across both sets of ratings, with at least two films. Your biggest disagreement is the film with the widest gap.'),
                    _done(sheet)
                  ]),
          child: const Text('How is this worked out?'))
    ]);
  }
}

String _credit(FriendPick p, String friend) =>
    p.mine ? 'You recommended it to $friend' : '$friend recommended it to you';

class PicksAndShows extends StatelessWidget {
  const PicksAndShows(this.c, this.h, {super.key});
  final FriendshipFilmsController c;
  final FriendshipHistory h;
  @override
  Widget build(BuildContext context) {
    final friend = h.friend.label;
    final picks =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const FilmSection('Recommendations you loved'),
      Text(
          h.hits.isEmpty
              ? 'Picks appear when you accept them, watch them and rate them at least 8/10.'
              : 'You accepted each other’s picks, watched them and rated them at least 8/10.',
          style: TextStyle(color: context.colors.light)),
      FilmRows([
        for (final p in h.hits)
          FilmLink(p.media.name, _credit(p, friend),
              leading: PairPoster(p.media, width: 50),
              extra: p.score == null
                  ? null
                  : Text('${p.mine ? friend : 'You'} rated it ${p.score}/10',
                      style: TextStyle(
                          color: context.colors.primaryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)), onTap: () {
            final n = h.films
                .where((n) => n.movie.homeKey == p.media.homeKey)
                .firstOrNull;
            if (n != null) {
              openNight(context, c, h, n);
              return;
            }
            filmSheet<void>(
                context,
                c,
                'A pick you loved',
                (sheet) => [
                      PairMediaRow(p.media, subtitle: _credit(p, friend)),
                      if (p.score != null) FilmScore(p.score, full: true),
                      _done(sheet)
                    ]);
          })
      ])
    ]);
    final shows =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const FilmSection('Shows you’re both watching'),
      if (h.shows.isEmpty)
        const Text(
            'Ongoing shows will appear here once you’ve both logged the first episode.'),
      FilmRows([
        for (final s in h.shows)
          FilmLink(s.media.name, 'You’ve both watched through ${s.code}',
              leading: PairPoster(s.media, width: 46),
              onTap: () => filmSheet<void>(
                  context,
                  c,
                  'Watching together',
                  (sheet) => [
                        PairMediaRow(s.media,
                            subtitle: 'You’ve both watched through ${s.code}'),
                        const FilmNotice(
                            'Later episodes stay hidden until you’ve both watched them. No episode titles, messages or spoilers appear here.'),
                        _done(sheet)
                      ]))
      ]),
      const FilmNotice('Only episodes you’ve both seen appear here.')
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Picks & shows', style: Theme.of(context).textTheme.headlineMedium),
      if (c.view == FilmView.shows && h.shared('shows')) shows,
      if (h.shared('picks')) picks,
      if (c.view != FilmView.shows && h.shared('shows')) shows,
      TextButton.icon(
          onPressed: () => editPrivacy(context, c, h),
          icon: const Icon(Icons.lock_outline, size: 16),
          label: const Text('Only you two · Privacy'))
    ]);
  }
}
