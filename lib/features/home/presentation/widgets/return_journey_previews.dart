import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/watch_log_feedback.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'home_diary_card.dart';
import 'find_tonights_film_section.dart';
import 'home_discovery_section.dart';
import 'package:flixie_app/models/movie_short.dart';

const _entry = MovieWatchEntry(
    id: 'fictional-preview',
    userId: 'fictional-casey',
    movieId: 348,
    movie: WatchlistMovieDetails(id: 348, title: 'Alien'),
    removed: false,
    watchedAt: '2026-04-03',
    rating: 8,
    notes: 'Still holds up.');

Widget _frame(BuildContext context, Widget child) => Theme(
    data: Theme.of(context).brightness == Brightness.light
        ? AppTheme.lightTheme
        : AppTheme.darkTheme,
    child: Scaffold(
        body: SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24), child: child))));

@Preview(
    name: 'First log · phone', group: 'Return journey', size: Size(390, 844))
@Preview(
    name: 'First log · larger text',
    group: 'Return journey',
    size: Size(320, 568),
    textScaleFactor: 2)
Widget firstLogPreview() => Builder(
    builder: (context) =>
        _frame(context, LoggedFilmGuidance(entry: _entry, onDiary: () {})));

@Preview(
    name: 'Returning diary · phone',
    group: 'Return journey',
    size: Size(390, 844))
@Preview(
    name: 'Returning diary · tablet',
    group: 'Return journey',
    size: Size(834, 1194))
@Preview(
    name: 'Returning diary · light',
    group: 'Return journey',
    size: Size(390, 844),
    brightness: Brightness.light)
Widget returningDiaryPreview() => Builder(
    builder: (context) =>
        _frame(context, HomeDiaryCard(entry: _entry, onOpen: () {})));

@Preview(
    name: 'Home discovery and Pip · phone',
    group: 'Return journey',
    size: Size(390, 844))
@Preview(
    name: 'Home discovery and Pip · large text',
    group: 'Return journey',
    size: Size(320, 568),
    textScaleFactor: 2)
Widget discoveryAndPipPreview() => Builder(
    builder: (context) => _frame(
        context,
        Column(children: [
          FindTonightsFilmSection(onPick: () {}),
          HomeDiscoverySection(
              hasPersonalPicks: false,
              onBrowse: (_) {},
              forYou: (_) => const Text(
                  'Personal picks appear with your viewing history.'),
              watchlist: (_) =>
                  const Text('Availability-checked saves appear here.'),
              trending: (_) => HomeFilmGrid(movies: const [
                    MovieShort(id: 348, name: 'Alien'),
                    MovieShort(id: 1368337, name: 'The Odyssey'),
                    MovieShort(id: 634649, name: 'Spider-Man')
                  ], onOpen: (_, index) {})),
        ])));
