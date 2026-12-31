import 'dart:async';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/features/settings/data/movie_rating_privacy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/home/models/home_watchlist_pick.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_watchlist_film_card.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/features/recommendations/models/friend_endorsement.dart';
import 'package:flixie_app/models/genre.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

const recommendations = [
  MovieShort(
      id: 1,
      name: 'Project Hail Mary',
      releaseDate: '2026-03-20',
      recommendationReasons: [
        'Matches your interest in space travel',
        'Because you liked Interstellar'
      ],
      friendEndorsements: [
        FriendEndorsement(
            userId: 'j',
            username: 'Jamie',
            action: 'recommendation',
            profileBadges: ['FOUNDER']),
        FriendEndorsement(
            userId: 'r',
            username: 'Robin',
            action: 'recommendation',
            profileBadges: ['EARLY_ADOPTER']),
        FriendEndorsement(
            userId: 'a',
            username: 'Alex',
            action: 'recommendation',
            profileBadges: ['OG_USER'])
      ]),
  MovieShort(
      id: 2, name: 'The Bear', mediaType: 'TV', releaseDate: '2022-06-23'),
  MovieShort(id: 3, name: 'Past Lives', previouslyWatched: true),
];
const films = [
  MovieShort(
      id: 157336,
      name: 'Interstellar',
      voteAverage: 8.7,
      releaseDate: 'Fri Nov 07 2014',
      trailer: Trailer(key: 'fictional-trailer'),
      overview:
          'A crew ventures through a wormhole in search of a new home for humanity.'),
  MovieShort(
      id: 120467, name: 'The Grand Budapest Hotel', releaseDate: '2014-03-28'),
];
const detail = Movie(
    id: 157336,
    title: 'Interstellar',
    runtime: 169,
    genres: [Genre(id: 878, name: 'Science Fiction')]);
const picks = [
  HomeWatchlistPick(WatchlistMovieDetails(id: 4, title: 'The Odyssey'),
      HomeWatchlistKind.cinema),
  HomeWatchlistPick(
      WatchlistMovieDetails(id: 5, title: 'Alien'), HomeWatchlistKind.included,
      provider: 'Netflix'),
  HomeWatchlistPick(
      WatchlistMovieDetails(id: 6, title: 'The Grand Budapest Hotel'),
      HomeWatchlistKind.free,
      provider: 'Channel 4')
];

Widget frame(Widget child,
        {double width = 390, double scale = 1, bool light = false}) =>
    MaterialApp(
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        home: Scaffold(
            body: MediaQuery(
                data: MediaQueryData(
                    size: Size(width, 844),
                    textScaler: TextScaler.linear(scale)),
                child: SingleChildScrollView(
                    child: SizedBox(width: width - 32, child: child)))));

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
  });

  for (final width in [402.0, 320.0]) {
    testWidgets(
        'trending details end at the poster above the synopsis at $width',
        (t) async {
      const movie = MovieShort(
          id: 1,
          name: 'Avengers: Doomsday',
          poster: '/portrait.jpg',
          voteAverage: 6.5,
          releaseDate: '2026-12-18',
          runtime: 152,
          genres: ['Science Fiction'],
          overview: 'Heroes from three universes face a shared threat.');
      MovieShort? opened;
      await t.pumpWidget(frame(
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: CompactTrendingCarousel(
                  cinematic: true,
                  movies: const [movie],
                  onDetails: (m) => opened = m,
                  onSave: (_) {},
                  onWatch: (_) {},
                  onTrailer: (_) {})),
          width: width));

      final bottom = t.getRect(find.byType(CachedNetworkImage)).bottom;
      final synopsis = find.text(movie.overview!);
      if (width == 402) {
        expect(t.getRect(find.text('6.5')).bottom, closeTo(bottom, .1));
      }
      expect(t.getRect(find.text('Sci-Fi')).bottom, closeTo(bottom, .1));
      expect(t.getRect(synopsis).top - bottom, closeTo(8, .1));
      await t.tap(synopsis);
      expect(opened, movie);
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
        'narrow chart stays level when the next film has no trailer at $scale',
        (t) async {
      await t.pumpWidget(frame(
          CompactTrendingCarousel(
              cinematic: true,
              movies: films,
              onSave: (_) {},
              onDetails: (_) {},
              onTrailer: (_) {}),
          width: 320,
          scale: scale));
      final chart = find.byType(CompactTrendingCarousel);
      final before = t.getSize(chart);
      await t.drag(find.byType(PageView), const Offset(-270, 0));
      await t.pumpAndSettle();
      expect(find.text('No. 2 today'), findsOneWidget);
      expect(t.getSize(chart), before);
      expect(find.byTooltip('Trailer for Interstellar'), findsNothing);
    });
  }

  testWidgets(
      'cached still fills the landscape and the full poster stays portrait without a request',
      (t) async {
    final reads = <int>[];
    final cached = detail.copyWith(backdropPath: '/landscape.jpg');
    await t.pumpWidget(frame(CompactTrendingCarousel(
        cinematic: true,
        movies: const [
          MovieShort(id: 157336, name: 'Interstellar', poster: '/portrait.jpg')
        ],
        cachedDetails: (_) => cached,
        loadDetails: (id) async {
          reads.add(id);
          return cached;
        },
        onSave: (_) {},
        onDetails: (_) {},
        onTrailer: (_) {})));
    await t.pump(const Duration(milliseconds: 350));
    expect(reads, isEmpty);
    final images =
        t.widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(images.singleWhere((i) => i.imageUrl.endsWith('/landscape.jpg')).fit,
        BoxFit.cover);
    expect(images.singleWhere((i) => i.imageUrl.endsWith('/portrait.jpg')).fit,
        BoxFit.contain);
    final poster = find.byWidgetPredicate(
        (w) => w is CachedNetworkImage && w.imageUrl.endsWith('/portrait.jpg'));
    final size = t.getSize(poster);
    expect(size.width / size.height, closeTo(2 / 3, .001));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'shelf selects neighbours, keeps actions still and explains the selected film',
      (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final events = <String>[];
    await t.pumpWidget(frame(HomeForYouCarousel(
        movies: recommendations,
        onOpen: (movie, _) => events.add('open ${movie.name}'),
        onTune: () => events.add('tune'),
        onSave: (movie) => events.add('save ${movie.homeKey}'),
        onSeen: (movie, _) => events.add('seen ${movie.homeKey}'),
        onNotInterested: (movie) => events.add('hide ${movie.homeKey}'))));
    await t.pumpAndSettle();
    expect(find.text('3 friends recommend'), findsOneWidget);
    final saveY = t.getTopLeft(find.text('Save')).dy;
    await t.tap(find.text('Why this pick'));
    await t.pumpAndSettle();
    expect(find.text('Because you liked Interstellar'), findsOneWidget);
    Navigator.of(t.element(find.byType(BottomSheet))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('shelf-poster--2')));
    await t.pumpAndSettle();
    expect(find.text('The Bear'), findsOneWidget);
    expect(t.getTopLeft(find.text('Save')).dy, closeTo(saveY, 1));
    await t.tap(find.text('Save'));
    await t.tap(find.text('View show'));
    await t.tap(find.text('Details'));
    await t.tap(find.text('Not interested'));
    await t.tap(find.text('Tune your picks'));
    expect(events, ['save -2', 'seen -2', 'open The Bear', 'hide -2', 'tune']);
    await t.drag(find.byType(PageView), const Offset(-340, 0));
    await t.pumpAndSettle();
    expect(find.text('Log again'), findsOneWidget);
    expect(t.getTopLeft(find.text('Save')).dy, closeTo(saveY, 1));
  });
  testWidgets(
      'spotlight defers hidden reads, keeps chart order and ignores stale or failed art',
      (t) async {
    final requests = <int>[], events = <String>[];
    final first = Completer<Movie>();
    Widget app(bool enabled) => frame(TickerMode(
        enabled: enabled,
        child: CompactTrendingCarousel(
            cinematic: true,
            movies: films,
            loadDetails: (id) async {
              requests.add(id);
              if (id == 157336) return first.future;
              throw const FormatException('Offline');
            },
            onDetails: (m) => events.add('open ${m.id}'),
            onSave: (m) => events.add('save ${m.id}'),
            onTrailer: (m) => events.add('trailer ${m.id}'))));
    await t.pumpWidget(app(false));
    await t.pump(const Duration(seconds: 1));
    expect(requests, isEmpty);
    await t.pumpWidget(app(true));
    await t.pump(const Duration(milliseconds: 300));
    expect(requests, [157336]);
    final height = t.getSize(find.byType(PageView)).height;
    await t.tap(find.text('Trailer'));
    await t.tap(find.text('Save'));
    await t.drag(find.byType(PageView), const Offset(-340, 0));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 300));
    first.complete(detail);
    await t.pumpAndSettle();
    expect(requests, [157336, 120467]);
    expect(find.text('No. 2 today'), findsOneWidget);
    expect(find.textContaining('Sci-Fi'), findsNothing);
    expect(find.text('Trailer'), findsNothing);
    expect(t.getSize(find.byType(PageView)).height, height);
    await t.tap(find.text('Details'));
    expect(events, ['trailer 157336', 'save 157336', 'open 120467']);
    await t.drag(find.byType(PageView), const Offset(340, 0));
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('2h 49m'), findsOneWidget);
    expect(requests, [157336, 120467]);
  });

  testWidgets('hidden scores stay hidden when the metadata arrives', (t) async {
    final privacy = MovieRatingPrivacy()
      ..userId = 'local'
      ..enabled = true
      ..loaded = true;
    addTearDown(privacy.dispose);
    await t.pumpWidget(frame(ChangeNotifierProvider.value(
        value: privacy,
        child: CompactTrendingCarousel(
            cinematic: true,
            movies: films,
            loadDetails: (_) async => detail,
            onSave: (_) {},
            onDetails: (_) {},
            onTrailer: (_) {}))));
    await t.pump(const Duration(milliseconds: 350));
    await t.pumpAndSettle();
    expect(find.text('Rate to see score'), findsOneWidget);
    expect(find.text('8.7'), findsNothing);
    privacy.ratingSaved('local', 157336, 9);
    await t.pumpAndSettle();
    expect(find.text('8.7'), findsOneWidget);
  });

  testWidgets(
      'featured watchlist preserves order and separates showtimes from details',
      (t) async {
    final actions = <String>[];
    await t.pumpWidget(frame(HomeWatchlistFilmRail(
        highlights: true,
        picks: picks,
        onOpen: (p) => actions.add('details ${p.movie.id}'),
        onShowtimes: (p) => actions.add('cinema ${p.movie.id}'))));
    expect(find.text('Free on Channel 4'), findsOneWidget);
    expect(find.text('On Netflix'), findsOneWidget);
    expect(t.getTopLeft(find.text('The Odyssey')).dy,
        lessThan(t.getTopLeft(find.text('Alien')).dy));
    await t.tap(find.text('Check showtimes'));
    await t.tap(find.text('The Odyssey'));
    await t.tap(find.byKey(const ValueKey('home-availability-6')));
    expect(actions, ['cinema 4', 'details 4', 'details 6']);
  });
  for (final spec in [
    (320.0, 1.0),
    (320.0, 2.0),
    (430.0, 1.25),
    (834.0, 1.0),
    (844.0, 2.0)
  ]) {
    testWidgets('inspiration fits width and text scale $spec', (t) async {
      t.view.physicalSize = Size(spec.$1, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      for (final child in [
        HomeForYouCarousel(
            movies: recommendations,
            onOpen: (_, __) {},
            onSave: (_) {},
            onSeen: (_, __) {},
            onNotInterested: (_) {},
            onTune: () {}),
        CompactTrendingCarousel(
            cinematic: true,
            movies: films,
            onDetails: (_) {},
            onSave: (_) {},
            onTrailer: (_) {},
            loadDetails: (_) async => detail),
        HomeWatchlistFilmRail(
            highlights: true, picks: picks, onOpen: (_) {}, onShowtimes: (_) {})
      ]) {
        await t.pumpWidget(
            frame(child, width: spec.$1, scale: spec.$2, light: spec.$2 > 1));
        await t.pump(const Duration(milliseconds: 350));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  }
}
