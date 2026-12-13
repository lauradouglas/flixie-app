import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/profile/data/diary_entry_service.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_calendar_sheet.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_entry_flow.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_film_search_sheet.dart';
import 'package:flixie_app/features/profile/presentation/widgets/diary_entry_preview.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';

/// The destination of an occasional film check-in. Opening it only reads data.
class FilmCheckInScreen extends StatefulWidget {
  const FilmCheckInScreen(
      {super.key,
      required this.savedOnly,
      this.service = const DiaryEntryService()});
  final bool savedOnly;
  final DiaryEntryService service;

  @override
  State<FilmCheckInScreen> createState() => _FilmCheckInScreenState();
}

class _FilmCheckInScreenState extends State<FilmCheckInScreen> {
  late final String? owner = context.read<AuthProvider>().dbUser?.id;
  bool editing = false;
  MovieWatchEntry? entry;
  MovieShort? loggedFilm;
  bool removedSavedFilm = false;

  String get destination => widget.savedOnly ? '/watchlist' : '/profile/diary';

  Future<void> select(MovieShort movie) async {
    final auth = context.read<AuthProvider>();
    if (editing || owner == null || auth.dbUser?.id != owner) return;
    final wasSaved = auth.dbUser?.movieWatchlist
            ?.any((item) => item.movieId == movie.id && item.removed != true) ??
        false;
    editing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final saved = await editDiaryMemory(context,
          auth: auth,
          service: widget.service,
          fromFilmCheckIn: true,
          movie: movie,
          day: DateTime.now());
      if (!mounted || auth.dbUser?.id != owner || saved == null) return;
      setState(() {
        entry = saved;
        loggedFilm = movie;
        removedSavedFilm = wasSaved && saved.watchlistCleared;
      });
      unawaited(context.read<AnalyticsController?>()?.logEvent(
              'film_check_in_logged',
              {'variant': widget.savedOnly ? 'watchlist' : 'diary'}) ??
          Future<void>.value());
    } finally {
      editing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().dbUser;
    if (owner == null || owner != user?.id) {
      return const Scaffold(
          body: SafeArea(
              child: Center(
                  child: Text('This check-in is for another account.'))));
    }
    final savedFilms = [
      for (final item in user!.movieWatchlist ?? const [])
        if (item.removed != true && item.movie != null)
          MovieShort(
              id: item.movieId,
              name: item.movie!.title,
              releaseDate: item.movie!.releaseDate,
              poster: item.movie!.posterPath)
    ];
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.savedOnly ? 'Watchlist' : 'Film diary'),
          leading: BackButton(onPressed: () => context.replace(destination))),
      body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: entry == null
                  ? DiaryFilmSearchSheet(
                      service: widget.service,
                      savedOnly: widget.savedOnly,
                      savedFilms: savedFilms,
                      onSelected: select,
                      onClose: () => context.replace(destination),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      shrinkWrap: true,
                      children: [
                          Text('Added to your diary',
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 16),
                          DecoratedBox(
                              decoration: BoxDecoration(
                                  color: diaryPaper,
                                  borderRadius: BorderRadius.circular(14)),
                              child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: DiaryEntryPreview(
                                      entry: entry!,
                                      title: loggedFilm?.name,
                                      posterPath: loggedFilm?.poster))),
                          if (removedSavedFilm) ...[
                            const SizedBox(height: 12),
                            Text('${loggedFilm!.name} is off your watchlist.'),
                          ],
                          const SizedBox(height: 16),
                          FilledButton.icon(
                              icon: const Icon(Icons.auto_stories_outlined),
                              onPressed: () =>
                                  context.replace('/profile/diary'),
                              label: const Text('View in diary')),
                        ]),
            ),
          )),
    );
  }
}
