import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/core/widgets/tmdb_thumbnail.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';
import 'package:flixie_app/features/flixie_picks/presentation/widgets/flixie_pick_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_detail_images.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'compact Watch History requests a 62 pixel slot and keeps the original artwork visible',
      (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1170, 2532);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var opened = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: WatchHistoryCard(
      title: 'Alien',
      compact: true,
      formattedDate: '18 Dec 2026',
      posterPath: '/alien.jpg',
      onTap: () => opened = true,
    ))));
    final image =
        tester.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(image.imageUrl, 'https://image.tmdb.org/t/p/w342/alien.jpg');
    expect(image.memCacheWidth, 186);
    expect(image.memCacheHeight, isNull);
    expect(image.fit, BoxFit.contain);
    expect(tester.getSize(find.byType(CachedNetworkImage)), const Size(62, 93));
    await tester.tap(find.text('Alien'));
    expect(opened, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  test(
      'poster requests cap decode size, resize TMDB URLs and preserve external URLs',
      () {
    const poster =
        TmdbImage.poster('https://image.tmdb.org/t/p/original/alien.jpg');
    expect(poster.resolve(90),
        (url: 'https://image.tmdb.org/t/p/w154/alien.jpg', decodeWidth: 90));
    expect(poster.resolve(400),
        (url: 'https://image.tmdb.org/t/p/w342/alien.jpg', decodeWidth: 342));
    const external = 'https://example.org/poster.jpg?size=w500';
    expect(const TmdbImage.poster(external).resolve(130).url, external);
    expect(const TmdbImage.hero('/alien.jpg').resolve(480).url,
        endsWith('/w500/alien.jpg'));
    expect(const TmdbImage.hero('/alien.jpg').resolve(550).url,
        endsWith('/w780/alien.jpg'));
  });

  testWidgets(
      'Picks, seasons and episode stills use the actual slot at device density',
      (tester) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(800, 1600);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      SizedBox(
          width: 84,
          child: FlixiePickPoster(
              film: FlixiePickFilm(
                  id: 'alien',
                  mediaId: 348,
                  title: 'Alien',
                  year: 1979,
                  paragraphs: const [],
                  cue: '',
                  source: Uri.parse('https://example.org/alien'),
                  posterPath: '/alien.jpg'))),
      const SizedBox(
          width: 120, height: 180, child: ShowPoster(path: '/season.jpg')),
      const SizedBox(
          width: 100, height: 56, child: EpisodeStill(path: '/still.jpg')),
    ]))));
    final images = tester
        .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
        .toList();
    expect(images.map((image) => image.imageUrl), [
      'https://image.tmdb.org/t/p/w185/alien.jpg',
      'https://image.tmdb.org/t/p/w342/season.jpg',
      'https://image.tmdb.org/t/p/w300/still.jpg',
    ]);
    expect(images.map((image) => image.memCacheWidth), [168, 240, 200]);
    expect(images.every((image) => image.memCacheHeight == null), isTrue);
    expect(
        images.take(2).every((image) => image.fit == BoxFit.contain), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
