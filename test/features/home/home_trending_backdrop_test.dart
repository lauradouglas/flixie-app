import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/models/home_image_urls.dart';
import 'package:flixie_app/features/home/presentation/widgets/compact_trending_carousel.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  final movies = [
    for (final (index, name)
        in ['Ray Gunn', 'The Odyssey', 'Club Kid', 'Revenge'].indexed)
      MovieShort.fromJson({
        'id': index + 1,
        'name': name,
        'backdropPath': '/still-${index + 1}.jpg'
      })
  ];
  final reads = <int>[], prepared = <int>{};
  Widget home(
          {bool visible = true,
          List<MovieShort>? chart,
          Future<Movie> Function(int)? load}) =>
      MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: TickerMode(
                      enabled: visible,
                      child: SizedBox(
                          width: 358,
                          child: CompactTrendingCarousel(
                              cinematic: true,
                              movies: chart ?? movies,
                              backdropImage: (m) {
                                prepared.add(m.id);
                                return null;
                              },
                              loadDetails: (id) async {
                                reads.add(id);
                                return load == null
                                    ? Movie(
                                        id: id,
                                        title: 'Fixture',
                                        backdropPath: '/still-$id.jpg')
                                    : await load(id);
                              },
                              onDetails: (_) {},
                              onTrailer: (_) {},
                              onSave: (_) {}))))));
  Future<void> swipe(WidgetTester t) async {
    await t.drag(find.byType(PageView), const Offset(-350, 0));
    await t.pumpAndSettle();
  }

  void expectStill(WidgetTester t, int id) {
    final image = t.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(image.imageUrl, 'https://image.tmdb.org/t/p/w780/still-$id.jpg');
    expect(image.fadeInDuration, Duration.zero);
    expect(image.fit, BoxFit.cover);
  }

  setUp(() {
    reads.clear();
    prepared.clear();
  });

  test('chart round trip preserves the still and rejects a duplicate portrait',
      () {
    final restored = MovieShort.fromJson(movies.first.toJson());
    expect(homeBackdropImageUrl(restored),
        'https://image.tmdb.org/t/p/w780/still-1.jpg');
    expect(
        homeBackdropImageUrl(const MovieShort(
            id: 1,
            name: 'Title',
            poster: '/poster.jpg',
            backdropPath: '/poster.jpg')),
        isNull);
    expect(
        homeBackdropImageUrl(
            const MovieShort(
                id: 1,
                name: 'Title',
                poster: '/poster.jpg',
                backdropPath: '/poster.jpg'),
            fallback: '/still.jpg'),
        endsWith('/still.jpg'));
  });

  testWidgets(
      'a chart still renders on the first frame and only one neighbour warms ahead of swipes',
      (t) async {
    await t.pumpWidget(home(visible: false));
    await t.pump(const Duration(seconds: 1));
    expect(prepared, isEmpty);
    expect(reads, isEmpty);
    await t.pumpWidget(home());
    expectStill(t, 1);
    expect(prepared, {1, 2});
    for (var id = 2; id <= 4; id++) {
      expect(prepared, contains(id),
          reason: 'The artwork should start before the swipe');
      await swipe(t);
      expectStill(t, id);
      if (id < 4) expect(prepared, contains(id + 1));
      if (id == 2) expect(prepared, isNot(contains(4)));
    }
    expect(reads, isEmpty);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
      'legacy chart starts immediately, shares the neighbour request and cancels offstage prefetch',
      (t) async {
    final chart = [for (final m in movies) MovieShort(id: m.id, name: m.name)];
    final held = Completer<Movie>();
    Future<Movie> load(int id) async => id == 2
        ? await held.future
        : Movie(id: id, title: 'Local', backdropPath: '/still-$id.jpg');
    await t.pumpWidget(home(chart: chart, load: load));
    expect(reads, [1]);
    await t.pump(const Duration(milliseconds: 400));
    expect(reads, [1, 2]);
    await swipe(t);
    expect(reads.where((id) => id == 2), hasLength(1));
    held.complete(
        const Movie(id: 2, title: 'The Odyssey', backdropPath: '/still-2.jpg'));
    await t.pump();
    await t.pump();
    expectStill(t, 2);
    await t.pumpWidget(home(chart: chart, load: load, visible: false));
    await t.pump(const Duration(seconds: 1));
    expect(reads, [1, 2]);
    await t.pumpWidget(const SizedBox());
  });
}
