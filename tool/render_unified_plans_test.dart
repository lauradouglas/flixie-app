import '../test/features/watch_plans/quick_invite_test.dart'
    show readyMovieDetail;
import 'package:flixie_app/features/watch_plans/presentation/sheets/plan_link_sheet.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/watch_plans/presentation/pages/unified_watch_plans_page.dart';
import 'package:flixie_app/features/movies/presentation/widgets/watch_request_sheet.dart';
import '../test/support/watchlist_auth.dart';
import '../test/support/unified_plan_fixture.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('Manrope')
          ..addFont(
              rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  for (final light in [false, true]) {
    testWidgets('Production plan widgets on a fictional account ($light)',
        (t) async {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      const url = 'http://127.0.0.1:8773/assets/images/why-flixie-alien.jpg';
      await t.runAsync(() async {
        final codec = await ui.instantiateImageCodec(
            await File('assets/images/why-flixie-alien.jpg').readAsBytes());
        final frame = await codec.getNextFrame();
        const provider = CachedNetworkImageProvider(url);
        // The movie hero requests a density-aware resize of the same local artwork.
        final hero = ResizeImage(provider, width: (390 * .32).ceil());
        PaintingBinding.instance.imageCache.putIfAbsent(
            await hero.obtainKey(ImageConfiguration.empty),
            () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: frame.image.clone()))));
        PaintingBinding.instance.imageCache.putIfAbsent(
            await provider.obtainKey(ImageConfiguration.empty),
            () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: frame.image))));
      });
      final auth = TestAuth();
      addTearDown(auth.dispose);
      Future<void> capture(String name, [Widget? page]) async {
        if (page != null) {
          await t.pumpWidget(RepaintBoundary(
              key: key,
              child: ChangeNotifierProvider<AuthProvider>.value(
                  value: auth,
                  child: MaterialApp(
                      key: UniqueKey(),
                      debugShowCheckedModeBanner: false,
                      theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
                      home: page))));
        }
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.runAsync(() async {
          final image = await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          const prefix =
              String.fromEnvironment('CAPTURE', defaultValue: 'after');
          final file = File(
              'output/watch-plans-review/$prefix-${light ? "light" : "dark"}-$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('title', readyMovieDetail([]));
      final cta = find.text('Watch with someone');
      await Scrollable.ensureVisible(t.element(cta), alignment: .68);
      await capture('movie');
      await t.tap(cta);
      await t.pumpAndSettle();
      await capture('quick');
      await t.tap(find.text('Jamie'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continue with Jamie'));
      await capture('quick-compose');
      final invite = UnifiedPlanFixtureService(
          initial: unifiedPlanJson(solo: true, dateOnly: true)
            ..['openInvite'] = true);
      (invite.json['films'] as List).first['posterPath'] = url;
      await capture(
          'preview', Scaffold(body: PlanLinkSheet(plan: invite.value)));
      for (final state in [
        'ticket',
        'partial',
        'withdrawn',
        'poll',
        'pending',
        'declined',
        'invited',
        'recap'
      ]) {
        final json = unifiedPlanJson(timed: true)
          ..['schedule'] = {'at': '2027-01-16T19:30:00Z', 'dateOnly': false};
        (json['films'] as List).first['posterPath'] = url;
        final people = json['people'] as List;
        if (state == 'partial') {
          people.add({
            'id': 'robin',
            'response': 'declined',
            'logged': false,
            'missed': false,
            'user': {
              'id': 'robin',
              'username': 'Robin',
              'profileBadges': ['OG_USER']
            }
          });
          people.add({
            'id': 'ellis',
            'response': 'pending',
            'logged': false,
            'missed': false,
            'user': {
              'id': 'ellis',
              'username': 'Ellis',
              'profileBadges': ['EARLY_ADOPTER']
            }
          });
        } else if (state == 'poll') {
          json['selectedMovieId'] = null;
          json['movies'] = [348, 329865];
          json['votes'] = {
            'jamie': [348, 329865]
          };
          (json['films'] as List).first['runtime'] = 117;
          const path = 'http://127.0.0.1:8773/arrival.jpg';
          await t.runAsync(() async {
            final codec = await ui.instantiateImageCodec(await File(
                    '../../flixie-corp/flixie/public/picks/posters/arrival.jpg')
                .readAsBytes());
            final frame = await codec.getNextFrame();
            const provider = CachedNetworkImageProvider(path);
            PaintingBinding.instance.imageCache.putIfAbsent(
                await provider.obtainKey(ImageConfiguration.empty),
                () => OneFrameImageStreamCompleter(
                    Future.value(ImageInfo(image: frame.image))));
          });
          (json['films'] as List).add({
            'id': 329865,
            'title': 'Arrival',
            'posterPath': path,
            'runtime': 116
          });
        } else if (state == 'recap') {
          for (final person in people) {
            person['logged'] = true;
            person['rated'] = true;
            person['watchedAt'] = '2026-12-20T21:00:00Z';
            person['recapRating'] = person['id'] == 'viewer' ? 8 : 9;
          }
        } else if (state != 'ticket') {
          final guest = state == 'invited' || state == 'withdrawn';
          if (guest) json['ownerId'] = 'jamie';
          people[guest ? 0 : 1]['response'] =
              state == 'declined' || state == 'withdrawn'
                  ? 'declined'
                  : 'pending';
          json['confirmed'] = false;
          json['confirmedFor'] = [];
          json['proposal'] = {
            'id': 'proposal',
            'schedule': json['schedule'],
            'where': json['where'],
            'approvals': [json['ownerId']]
          };
        }
        await capture(
            state,
            UnifiedWatchPlansPage(
                id: 'example-plan',
                service: UnifiedPlanFixtureService(initial: json)));
        if (state == 'ticket') {
          await t.ensureVisible(find.text('Already seen'));
          await t.tap(find.text('Already seen'));
          await t.pumpAndSettle();
          await capture('seen');
        }
        if (state == 'poll') {
          await t.tap(find.text('Vote on films'));
          await capture('vote');
        }
      }
      await capture(
          'start',
          Scaffold(
              body: SafeArea(
                  child: MovieWatchRequestSheet(
                      movieId: null,
                      movieTitle: null,
                      requesterId: 'viewer',
                      friends: const [],
                      service: UnifiedPlanFixtureService(),
                      onSuccess: () {},
                      onError: () {}))));
      await capture(
          'audience',
          Scaffold(
              body: SafeArea(
                  child: MovieWatchRequestSheet(
                      movieId: 348,
                      movieTitle: 'Alien',
                      moviePoster: url,
                      requesterId: 'viewer',
                      friends: const [],
                      service: UnifiedPlanFixtureService(),
                      onSuccess: () {},
                      onError: () {}))));
      if (find.text('Jamie').evaluate().isNotEmpty) {
        await t.tap(find.text('Jamie'));
        await t.pumpAndSettle();
        await capture('selected');
        await t.tap(find.text('Continue with Jamie'));
        await capture('composer');
      }
    });
  }
}
