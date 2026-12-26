import 'dart:async';
import 'dart:convert';

import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_image_gallery.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_photos_section.dart';
import 'package:flixie_app/models/movie.dart';
import 'package:flixie_app/models/movie_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../movie_detail_loading_test.dart'
    show DelayedMovies, GuestAuth, app;
import '../../support/api_fixture.dart';

class GalleryMovies extends DelayedMovies {
  @override
  Future<MovieImages> getMovieImages(int id) =>
      MovieService().getMovieImages(id);
}

class GalleryFixture {
  final reads = <String>[];
  final movies = GalleryMovies();
  final auth = GuestAuth();
  bool legacy = false;
  bool fail = false;
  bool reorder = false;
  bool partial = false;
  Completer<void>? hold;

  GalleryFixture() {
    addTearDown(auth.dispose);
    movies.providers.complete([]);
    useApiFixture(MockClient((request) async {
      // The optional Picks section has its own endpoint, separate from photos.
      if (request.method == 'GET' && request.url.path == '/picks/links/movies') {
        return http.Response('{"items":[]}', 200,
            headers: {'content-type': 'application/json'});
      }
      final view = request.url.queryParameters['view'];
      reads.add('${request.url.path}?$view');
      if (view == 'gallery') {
        await hold?.future;
        if (fail) return http.Response('{}', 400);
      }
      final preview = view == 'detail' && !legacy;
      final count = preview || partial ? 12 : 25;
      return http.Response(
          jsonEncode({
            if (!legacy) 'galleryCount': 25,
            'backdrops': [
              for (var i = 0; i < count; i++)
                {
                  'imageUrl':
                      '/still-${reorder && !preview ? count - i - 1 : i}.jpg',
                  'aspectRatio': 1.78,
                },
            ],
            'posters': [],
          }),
          200,
          headers: {'content-type': 'application/json'});
    }));
  }

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(app(auth, movies, '348'));
    movies.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await tester.pump();
    await tester.pump();
    expect(reads, isEmpty);
    await tester.ensureVisible(find.text('Overview').first);
    await tester.pump();
    await tester.pump();
    await tester.ensureVisible(find.text('See all (25)'));
    await tester.pump();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'See all and a near-end scroll share one full read and preserve every photo',
      (tester) async {
    final fixture = GalleryFixture()..hold = Completer<void>();
    await fixture.show(tester);
    expect(fixture.reads, ['/movies/348/images?detail']);
    final rail = find.descendant(
        of: find.byType(MoviePhotosSection), matching: find.byType(ListView));
    expect(
        tester
            .widget<MoviePhotosSection>(find.byType(MoviePhotosSection))
            .images
            .gallery,
        hasLength(12));
    await tester.drag(rail, const Offset(-2300, 0));
    await tester.pump();
    expect(fixture.reads,
        ['/movies/348/images?detail', '/movies/348/images?gallery']);
    await tester.tap(find.text('See all (25)'));
    await tester.pump();
    expect(find.byType(MovieImageGridScreen), findsNothing);
    fixture.hold!.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final grid =
        tester.widget<MovieImageGridScreen>(find.byType(MovieImageGridScreen));
    expect(grid.images.last.path, '/still-24.jpg');
    expect(grid.images, hasLength(25));
    expect(fixture.reads, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'opening a thumbnail keeps the selected photo across a catalogue reorder',
      (tester) async {
    final fixture = GalleryFixture()..reorder = true;
    await fixture.show(tester);
    await tester.tap(find.bySemanticsLabel('Open photo 1 of 25'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final viewer = tester
        .widget<MovieImageGalleryViewer>(find.byType(MovieImageGalleryViewer));
    expect(viewer.initialIndex, 24);
    expect(viewer.images[viewer.initialIndex].path, '/still-0.jpg');
    expect(fixture.reads, hasLength(2));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'a failed expansion keeps the preview and retries without reloading the film',
      (tester) async {
    final fixture = GalleryFixture()..fail = true;
    await fixture.show(tester);
    await tester.tap(find.text('See all (25)'));
    await tester.pump();
    await tester.pump();
    expect(find.text('See all (25)'), findsOneWidget);
    expect(find.byType(MovieImageGridScreen), findsNothing);
    fixture.fail = false;
    await tester.tap(find.text('Couldn’t load all photos. Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(MovieImageGridScreen), findsOneWidget);
    expect(fixture.reads, [
      '/movies/348/images?detail',
      '/movies/348/images?gallery',
      '/movies/348/images?gallery'
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  test('refresh only reloads photos after Overview was reached', () async {
    final fixture = GalleryFixture();
    final data =
        MovieDetailController(auth: fixture.auth, service: fixture.movies);
    addTearDown(data.dispose);
    final initial = data.load('348');
    fixture.movies.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await initial;
    await data.load('348');
    expect(fixture.reads, isEmpty);
    await Future.wait([data.ensureOverview(), data.ensureOverview()]);
    expect(fixture.reads, ['/movies/348/images?detail']);
    await data.load('348');
    await data.ensureOverview();
    expect(fixture.reads, List.filled(2, '/movies/348/images?detail'));
  });

  test('incomplete galleries stay retryable and cannot replace the preview',
      () async {
    final fixture = GalleryFixture()..partial = true;
    final data =
        MovieDetailController(auth: fixture.auth, service: fixture.movies);
    addTearDown(data.dispose);
    final load = data.load('348');
    fixture.movies.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await load;
    await data.ensureOverview();
    final preview = data.movieImages;
    expect(await data.ensureFullGallery(), isNull);
    expect(data.movieImages, same(preview));
    expect(data.sectionStates['gallery'], 'error');
    fixture.partial = false;
    expect((await data.ensureFullGallery())!.gallery, hasLength(25));
    expect(data.sectionStates['gallery'], isNull);
  });

  testWidgets(
      'a complete small gallery fits a narrow viewport with larger text',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var reads = 0;
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
                body: MoviePhotosSection(
              movie: const Movie(id: 348, title: 'Alien'),
              images: MovieImages.fromJson({
                'galleryCount': 1,
                'posters': [
                  {'imageUrl': '/alien.jpg', 'aspectRatio': 0.667}
                ],
              }),
              loading: false,
              galleryState: null,
              loadGallery: () async {
                reads++;
                return null;
              },
            )))));
    expect(find.text('See all (1)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.bySemanticsLabel('Open photo 1 of 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MovieImageGalleryViewer), findsOneWidget);
    expect(reads, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('older servers already supply the full gallery', (tester) async {
    final fixture = GalleryFixture()..legacy = true;
    await fixture.show(tester);
    await tester.tap(find.text('See all (25)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('25 images'), findsOneWidget);
    expect(fixture.reads, ['/movies/348/images?detail']);
    await tester.pumpWidget(const SizedBox());
  });

  test('an old film cannot replace the next preview or open a stale gallery',
      () async {
    final fixture = GalleryFixture()..hold = Completer<void>();
    final data =
        MovieDetailController(auth: fixture.auth, service: fixture.movies);
    addTearDown(data.dispose);
    final first = data.load('348');
    fixture.movies.core[348]!.complete(const Movie(id: 348, title: 'Alien'));
    await first;
    await data.ensureOverview();
    final pending = data.ensureFullGallery();
    final next = data.load('550');
    fixture.movies.core[550]!
        .complete(const Movie(id: 550, title: 'Fight Club'));
    await next;
    await data.ensureOverview();
    fixture.hold!.complete();
    expect(await pending, isNull);
    expect(data.movie?.id, 550);
    expect(data.movieImages.gallery, hasLength(12));
    expect((await data.ensureFullGallery())!.gallery, hasLength(25));
    expect((await data.ensureFullGallery())!.gallery, hasLength(25));
    expect(fixture.reads.where((r) => r == '/movies/550/images?gallery'),
        hasLength(1));
  });
}
