import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/startup_wordmark.dart';
import 'package:flixie_app/models/friend_media_interaction.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../models/home_section.dart';
import 'compact_trending_carousel.dart';
import 'home_discovery_section.dart';

@Preview(name: 'Compact Trending · phone', group: 'Home', size: Size(390, 844))
@Preview(
    name: 'Compact Trending · small phone', group: 'Home', size: Size(320, 568))
@Preview(
    name: 'Compact Trending · large text',
    group: 'Home',
    size: Size(320, 568),
    textScaleFactor: 2)
@Preview(
    name: 'Compact Trending · tablet', group: 'Home', size: Size(834, 1194))
Widget compactTrendingPreview() => const CompactTrendingPreview();

@Preview(name: 'Compact Trending · light', group: 'Home', size: Size(390, 844))
Widget compactTrendingLightPreview() =>
    const CompactTrendingPreview(light: true);

/// Offline, fictional activity; the production tab uses its account-bound owner.
class CompactTrendingPreview extends StatefulWidget {
  const CompactTrendingPreview({super.key, this.light = false});
  final bool light;
  @override
  State<CompactTrendingPreview> createState() => _CompactTrendingPreviewState();
}

class _CompactTrendingPreviewState extends State<CompactTrendingPreview> {
  static const _movies = [
    MovieShort(
        id: 348,
        name: 'Alien',
        releaseDate: '1979-05-25',
        voteAverage: 8.5,
        trailer: Trailer(key: 'preview')),
    MovieShort(
        id: 666277,
        name: 'Past Lives',
        releaseDate: '2023-06-02',
        voteAverage: 7.9),
    MovieShort(
        id: 120467,
        name: 'The Grand Budapest Hotel',
        releaseDate: '2014-03-07',
        voteAverage: 8.1),
  ];
  static const _artwork = {
    348: 'assets/images/why-flixie-alien.jpg',
    666277: 'assets/images/welcome/past-lives.jpg',
    120467: 'assets/images/welcome/grand-budapest-hotel.jpg',
  };
  final _saved = <int>{};
  final _activity = HomeSection<List<FriendMediaInteraction>>(const [
    FriendMediaInteraction(
        userId: 'fictional-jo',
        username: 'Jo',
        onWatchlist: true,
        favourited: false,
        profileBadges: ['FOUNDER']),
    FriendMediaInteraction(
        userId: 'fictional-robin',
        username: 'Robin',
        onWatchlist: false,
        favourited: true,
        profileBadges: ['EARLY_ADOPTER']),
    FriendMediaInteraction(
        userId: 'fictional-alex',
        username: 'Alex',
        onWatchlist: true,
        favourited: true,
        profileBadges: ['VERIFIED']),
    FriendMediaInteraction(
        userId: 'fictional-sam',
        username: 'Sam',
        onWatchlist: true,
        favourited: false),
  ]);

  @override
  void dispose() {
    _activity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: widget.light ? AppTheme.lightTheme : AppTheme.darkTheme,
      home: Builder(
          builder: (context) => Scaffold(
              backgroundColor: context.colors.background,
              appBar: AppBar(
                  backgroundColor: context.colors.background,
                  title: const StartupWordmark(width: 84)),
              body: SingleChildScrollView(
                  child: HomeDiscoverySection(
                      hasPersonalPicks: false,
                      onBrowse: (_) {},
                      forYou: (_) =>
                          const Text('Your personal picks appear here.'),
                      watchlist: (_) => const Text(
                          'Your available-now watchlist appears here.'),
                      trending: (context) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CompactTrendingCarousel(
                                    movies: _movies,
                                    savedIds: _saved,
                                    posterImage: (movie) =>
                                        AssetImage(_artwork[movie.id]!),
                                    friendActivity: (_) => _activity,
                                    onDetails: (movie) => ScaffoldMessenger.of(
                                            context)
                                        .showSnackBar(SnackBar(
                                            content: Text(
                                                'Preview details: ${movie.name}'))),
                                    onTrailer: (_) =>
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content: Text(
                                                    'Preview trailer action'))),
                                    onSave: (movie) => setState(() {
                                          if (!_saved.add(movie.homeKey)) {
                                            _saved.remove(movie.homeKey);
                                          }
                                        })),
                                const SizedBox(height: 24),
                                Text('Curated lists',
                                    style:
                                        Theme.of(context).textTheme.titleLarge),
                                const SizedBox(height: 12),
                                const Text(
                                    'Fictional friend activity · offline preview',
                                    style: TextStyle(fontSize: 12)),
                              ]))))));
}
