import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'home_diary_card.dart';

const _longNote =
    'The detail in every scene makes this a lovely one to return to. '
    'The colour, timing and tiny background moments all add up. '
    'I noticed something different this time, and it made the ending feel more moving.';

Widget _preview(BuildContext context,
        {String? watched = '2026-11-12',
        double? rating = 8,
        bool empty = false,
        bool long = false}) =>
    Theme(
        data: Theme.of(context).brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme,
        child: Scaffold(
            body: SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: HomeDiaryCard(
                        clock: () => DateTime(2026, 11, 13, 12),
                        entry: empty
                            ? null
                            : MovieWatchEntry(
                                id: 'fictional-diary-preview',
                                userId: 'fictional-casey',
                                movieId: long ? 120467 : 348,
                                movie: WatchlistMovieDetails(
                                    id: long ? 120467 : 348,
                                    title: long
                                        ? 'The Grand Budapest Hotel'
                                        : 'Alien'),
                                removed: false,
                                watchedAt: watched,
                                rating: rating,
                                notes: long ? _longNote : 'Still holds up.'),
                        posterImage: AssetImage(
                            long ? 'assets/images/welcome/grand-budapest-hotel.jpg' : 'assets/images/why-flixie-alien.jpg'),
                        onOpen: () {})))));

@Preview(
    name: 'Recent diary · phone', group: 'Home diary', size: Size(390, 844))
@Preview(
    name: 'Recent diary · tablet', group: 'Home diary', size: Size(834, 1194))
@Preview(
    name: 'Recent diary · light',
    group: 'Home diary',
    size: Size(390, 844),
    brightness: Brightness.light)
Widget recentDiaryPreview() => Builder(builder: (context) => _preview(context));

@Preview(
    name: 'Long entry · small / large text',
    group: 'Home diary',
    size: Size(320, 568),
    textScaleFactor: 2)
Widget longHomeDiaryPreview() =>
    Builder(builder: (context) => _preview(context, long: true));

@Preview(
    name: 'Older history · shortcut', group: 'Home diary', size: Size(390, 844))
@Preview(
    name: 'Older history · large text',
    group: 'Home diary',
    size: Size(320, 568),
    textScaleFactor: 2)
Widget olderHomeDiaryPreview() =>
    Builder(builder: (context) => _preview(context, watched: '2026-04-03'));

@Preview(
    name: 'Undated viewing · shortcut',
    group: 'Home diary',
    size: Size(390, 844))
Widget undatedHomeDiaryPreview() =>
    Builder(builder: (context) => _preview(context, watched: null));

@Preview(name: 'No diary entries', group: 'Home diary', size: Size(390, 844))
Widget emptyHomeDiaryPreview() =>
    Builder(builder: (context) => _preview(context, empty: true));
