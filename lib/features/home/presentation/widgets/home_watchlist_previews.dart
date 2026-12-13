import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../models/home_watchlist_pick.dart';
import 'home_watchlist_film_card.dart';

// Fictional offer examples; the live rail still requires regional evidence.
const _picks = [
  HomeWatchlistPick(WatchlistMovieDetails(id: 348, title: 'Alien'),
      HomeWatchlistKind.included,
      provider: 'Netflix'),
  HomeWatchlistPick(WatchlistMovieDetails(id: 1368337, title: 'The Odyssey'),
      HomeWatchlistKind.cinema),
  HomeWatchlistPick(
      WatchlistMovieDetails(id: 120467, title: 'The Grand Budapest Hotel'),
      HomeWatchlistKind.free),
];

@Preview(
    name: 'Poster-led watchlist · phone', group: 'Home', size: Size(390, 844))
@Preview(
    name: 'Poster-led watchlist · small', group: 'Home', size: Size(320, 568))
@Preview(
    name: 'Poster-led watchlist · larger text',
    group: 'Home',
    size: Size(320, 568),
    textScaleFactor: 2)
@Preview(
    name: 'Poster-led watchlist · tablet', group: 'Home', size: Size(834, 1194))
@Preview(
    name: 'Poster-led watchlist · light',
    group: 'Home',
    size: Size(390, 844),
    brightness: Brightness.light)
Widget homeWatchlistPreview() => Builder(builder: (context) {
      final theme = Theme.of(context).brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme;
      return Theme(
          data: theme,
          child: Scaffold(
              body: Builder(
                  builder: (context) => SafeArea(
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Your watchlist',
                                    style: theme.textTheme.titleLarge),
                                const SizedBox(height: 12),
                                HomeWatchlistFilmRail(
                                    picks: _picks,
                                    posterImage: (pick) =>
                                        switch (pick.movie.id) {
                                          348 => const AssetImage(
                                              'assets/images/why-flixie-alien.jpg'),
                                          120467 => const AssetImage(
                                              'assets/images/welcome/grand-budapest-hotel.jpg'),
                                          _ => null,
                                        },
                                    onOpen: (pick) => ScaffoldMessenger.of(
                                            context)
                                        .showSnackBar(SnackBar(
                                            content: Text(
                                                '${pick.movie.title} · local preview'))),
                                    onShowtimes: (pick) => ScaffoldMessenger.of(
                                            context)
                                        .showSnackBar(SnackBar(
                                            content: Text(
                                                '${pick.movie.title} · showtimes preview')))),
                              ]))))));
    });
