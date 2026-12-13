// Offline UI preview only. No auth, API calls, notifications or real accounts.
// flutter run -t tool/preview_rewatch_reflections.dart -d <dedicated-device>
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/models/watch_log_details.dart';
import 'package:flixie_app/features/movies/models/rewatch_reflection.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_reflection_sheet.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_history_sheet.dart';

void main() =>
    runApp(MaterialApp(theme: AppTheme.darkTheme, home: const _Preview()));

class _Preview extends StatefulWidget {
  const _Preview();
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  final watches = <MovieWatchEntry>[
    const MovieWatchEntry(
        id: 'fixture-original',
        userId: 'fixture-casey',
        movieId: 157336,
        watchedAt: '2023-11-12T18:00:00Z',
        rating: 6,
        notes:
            'Beautiful to look at, but I did not connect with it as much as I expected.',
        removed: false)
  ];
  final reflections = <RewatchReflection>[];
  static const friends = [
    FriendshipUser(
        id: 'fixture-sophie', username: 'Sophie', profileBadges: ['FOUNDER']),
    FriendshipUser(
        id: 'fixture-robin',
        username: 'Robin',
        profileBadges: ['EARLY_ADOPTER'])
  ];
  Future<void> reflect(MovieWatchEntry current, MovieWatchEntry previous,
      [String body = '']) async {
    await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => RewatchReflectionSheet(
            movieTitle: 'Interstellar',
            current: current,
            previous: previous,
            initialBody: body,
            onSave: (value) async {
              reflections
                  .removeWhere((item) => item.watchEntryId == current.id);
              reflections.add(RewatchReflection(
                  watchEntryId: current.id,
                  previousWatchEntryId: previous.id,
                  body: value));
            }));
  }

  Future<void> history() async {
    await showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => RewatchHistorySheet(
            movieTitle: 'Interstellar',
            loadHistory: () async => watches,
            loadReflections: () async => reflections,
            onReflect: reflect));
  }

  Future<void> log() async {
    MovieWatchEntry? saved;
    var details = const WatchLogDetails();
    await showMovieWatchLogSheet<void>(
        context: context,
        builder: (_) => RewatchLogSheet(
            movieTitle: 'Interstellar',
            isRewatch: true,
            previousWatch: watches.first,
            loadFriends: () async => friends
                .map((friend) => Friendship(
                    id: friend.id,
                    friend: friend,
                    createdAt: '',
                    updatedAt: ''))
                .toList(),
            onDetailsChanged: (value) => details = value,
            onSubmit: (
                {required watchedAt,
                required rating,
                required recommended,
                required notes}) async {
              saved = MovieWatchEntry(
                  id: 'fixture-${DateTime.now().microsecondsSinceEpoch}',
                  userId: 'fixture-casey',
                  movieId: 157336,
                  watchedAt: watchedAt,
                  rating: rating,
                  recommended: recommended,
                  notes: notes,
                  watchedAtCinema: details.watchedAtCinema,
                  companions: details.companions,
                  removed: false);
              watches.insert(0, saved!);
            }));
    if (!mounted || saved == null) return;
    final previous = previousWatchFor(saved!, watches);
    if (previous != null) await reflect(saved!, previous);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Rewatch · offline preview')),
      body: Padding(
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text(
                'Fictional Interstellar history. Your real account is not connected.'),
            const SizedBox(height: 24),
            FilledButton(onPressed: log, child: const Text('Log a rewatch')),
            const SizedBox(height: 12),
            OutlinedButton(
                onPressed: history, child: const Text('Then & now history'))
          ])));
}
