import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'home_for_you_carousel.dart';

@Preview(
    name: 'Film journal · Pro', group: 'Home For you', size: Size(402, 874))
@Preview(
    name: 'Classic split · small', group: 'Home For you', size: Size(320, 568))
@Preview(
    name: 'Classic split · larger text',
    group: 'Home For you',
    size: Size(320, 568),
    textScaleFactor: 2)
@Preview(
    name: 'Classic split · tablet',
    group: 'Home For you',
    size: Size(834, 1194))
@Preview(
    name: 'Classic split · light',
    group: 'Home For you',
    size: Size(390, 844),
    brightness: Brightness.light)
Widget homeForYouPreview() => const _Preview();

class _Preview extends StatefulWidget {
  const _Preview();
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  final saved = <int>{}, watched = <int>{}, hidden = <int>{};
  static const movies = [
    MovieShort(
        id: 348,
        name: 'Alien',
        releaseDate: '1979-05-25',
        recommendationReasons: [
          'Matches your interest in spacecraft',
          'Highly rated by movie fans',
          'Because you enjoy Science Fiction',
        ],
        friendEndorsements: [
          FriendEndorsement(
              userId: 'fictional-jamie',
              username: 'Jamie With A Long Display Name',
              action: 'recommendation',
              profileBadges: ['FOUNDER']),
          FriendEndorsement(
              userId: 'fictional-robin',
              username: 'Robin With A Long Display Name',
              action: 'recommendation',
              profileBadges: ['EARLY_ADOPTER']),
          FriendEndorsement(
              userId: 'fictional-alex',
              username: 'Alex',
              action: 'recommendation',
              profileBadges: ['OG_USER']),
        ]),
    MovieShort(
        id: 666277,
        name: 'Past Lives',
        releaseDate: '2023-06-02',
        recommendationReasons: [
          'From your drama favourites',
          'Quiet, character-led storytelling.'
        ]),
    MovieShort(
        id: 120467,
        name: 'The Grand Budapest Hotel',
        releaseDate: '2014-03-07',
        recommendationReasons: ['From your comedy favourites']),
  ];
  @override
  Widget build(BuildContext context) => Theme(
      data: Theme.of(context).brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      child: Scaffold(
          body: SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: HomeForYouCarousel(
                      movies:
                          movies.where((m) => !hidden.contains(m.id)).toList(),
                      savedIds: saved,
                      watchedIds: watched,
                      posterImage: (m) => AssetImage(switch (m.id) {
                            348 => 'assets/images/why-flixie-alien.jpg',
                            666277 => 'assets/images/welcome/past-lives.jpg',
                            _ =>
                              'assets/images/welcome/grand-budapest-hotel.jpg'
                          }),
                      onOpen: (_, __) {},
                      onSave: (m) => setState(() {
                            if (!saved.remove(m.id)) saved.add(m.id);
                          }),
                      onSeen: (m, _) => setState(() => watched.add(m.id)),
                      onNotInterested: (m) =>
                          setState(() => hidden.add(m.id)))))));
}
