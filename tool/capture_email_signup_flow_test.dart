// Read-only screenshots of production signup widgets with isolated demo state.
// No identity, profile, consent, notification or production write is made.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/features/authentication/presentation/pages/signup_screen.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';
import 'package:flixie_app/features/authentication/models/signup_journey.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/models/watch_provider.dart';
import '../test/features/authentication/signup_journey_test.dart'
    show JourneyAuth, JourneyData, JourneySetup, pumpJourney;
import '../test/app/router/watch_invite_startup_test.dart' show InviteAuth;
import '../test/features/guest/guest_router_test.dart' show GuestReferrals;
import '../test/features/movies/movie_detail_action_flow_test.dart'
    show ActionAnalytics;
import 'render_signup_journeys_test.dart' show PosterClient;

const output = 'output/email-signup-flow-2026-11-15';
const host = 'https://fixture.invalid';

class _Data extends JourneyData {
  @override
  Future<List<SetupTitle>> initialSuggestions() async => const [
        SetupTitle(348, 'Alien', '$host/alien.jpg'),
        SetupTitle(157336, 'Interstellar', '$host/interstellar.jpg'),
        SetupTitle(557, 'Spider-Man', '$host/spider-man.jpg'),
      ];
  @override
  Future<List<SetupTitle>> suggestions(SetupTitle title) =>
      initialSuggestions();
  @override
  Future<SetupTitle> title(SignupJourney journey) async =>
      const SetupTitle(348, 'Alien', '$host/alien.jpg');
}

class _Setup extends JourneySetup {
  @override
  Future<List<WatchProvider>> providers(int countryId) async => [
        for (final p in [
          (8, 'Netflix', 'netflix.jpg'),
          (9, 'Amazon Prime Video', 'prime.jpg'),
          (337, 'Disney Plus', 'disney.jpg')
        ])
          WatchProvider(
              id: p.$1,
              providerName: p.$2,
              displayPriority: 1,
              logoPath: '$host/${p.$3}',
              tvShows: true,
              movies: true,
              isVisible: true,
              supportsGb: true,
              supportsUs: true),
      ];
}

void main() {
  testWidgets('capture email signup and its optional first-task branches',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final family in ['Manrope', '.SF Pro Display', 'Roboto', 'Ahem']) {
      await (FontLoader(family)
            ..addFont(
                rootBundle.load('assets/fonts/Manrope-VariableFont_wght.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    final images = <String, Uint8List>{
      'alien.jpg':
          File('output/contextual-signup/assets/alien.jpg').readAsBytesSync(),
      'interstellar.jpg':
          File('assets/images/guest-favourites/interstellar.jpg')
              .readAsBytesSync(),
      'spider-man.jpg':
          File('output/diary-mockups/spider-man.jpg').readAsBytesSync(),
      for (final name in [
        'netflix.jpg',
        'prime.jpg',
        'disney.jpg',
        'avatar.png',
        'cat.png',
        'corgi.png'
      ])
        name:
            File('output/signup-screen-review/assets/$name').readAsBytesSync(),
    };
    debugNetworkImageHttpClientProvider = () => PosterClient(images);
    await tester.runAsync(() async {
      for (final name in ['avatar.png', 'cat.png', 'corgi.png']) {
        final codec = await ui.instantiateImageCodec(images[name]!);
        final frame = await codec.getNextFrame();
        final provider = CachedNetworkImageProvider('$host/$name');
        PaintingBinding.instance.imageCache.putIfAbsent(
            await provider.obtainKey(ImageConfiguration.empty),
            () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: frame.image))));
        codec.dispose();
      }
    });
    ApiClient.setToken('isolated-screenshot-fixture');
    ApiClient.useClientForTesting(MockClient((request) async {
      if (request.url.path.endsWith('/exists'))
        return http.Response('false', 200);
      if (request.url.path.endsWith('/avatars')) {
        return http.Response(
            jsonEncode({
              'avatars': [
                for (final a in [
                  (1, 'alien', 'Alien', 'avatar.png'),
                  (2, 'cat', 'Cat', 'cat.png'),
                  (3, 'corgi', 'Corgi', 'corgi.png')
                ])
                  {
                    'id': a.$1,
                    'key': a.$2,
                    'displayName': a.$3,
                    'storagePath': 'fixture-only',
                    'imageUrl': '$host/${a.$4}'
                  }
              ]
            }),
            200);
      }
      return http.Response(jsonEncode({'friendships': []}), 200);
    }));
    addTearDown(() {
      debugNetworkImageHttpClientProvider = null;
      ApiClient.useClientForTesting(null);
      ApiClient.setToken(null);
      GuestAccess.clear();
    });
    Directory(output).createSync(recursive: true);
    final manifest = <Map<String, dynamic>>[];
    Future<void> shot(GlobalKey key, String name, String label) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await Future.wait(tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => precacheImage(image.image, key.currentContext!)));
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final pixels = await (key.currentContext!.findRenderObject()
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 2);
        final data = await pixels.toByteData(format: ui.ImageByteFormat.png);
        await File('$output/$name.png')
            .writeAsBytes(data!.buffer.asUint8List());
        pixels.dispose();
      });
      manifest.add({'file': '$name.png', 'label': label});
    }

    Future<void> pages(GlobalKey key, String name, String label) async {
      await tester.pumpAndSettle();
      final positions = tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .map((s) => s.position)
          .where((p) => p.axis == Axis.vertical && p.maxScrollExtent > 40)
          .toList()
        ..sort((a, b) => b.maxScrollExtent.compareTo(a.maxScrollExtent));
      if (positions.isEmpty) return shot(key, name, label);
      final p = positions.first;
      p.jumpTo(0);
      var part = 1;
      await shot(key, '$name-$part', '$label (top)');
      while (p.extentAfter > 20 && part < 5) {
        p.jumpTo(
            (p.pixels + p.viewportDimension * .82).clamp(0, p.maxScrollExtent));
        await shot(key, '$name-${++part}', '$label (continued)');
      }
      p.jumpTo(0);
      await tester.pumpAndSettle();
    }

    Future<void> tap(String text) async {
      final f = find.text(text).first;
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    GuestAccess.clear();
    final key = GlobalKey();
    final formAuth = InviteAuth();
    final analytics = ActionAnalytics();
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: formAuth),
          ChangeNotifierProvider<AnalyticsController>.value(value: analytics),
        ],
        child: RepaintBoundary(
            key: key,
            child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.darkTheme,
                home: SignupScreen(referralStore: GuestReferrals())))));
    await pages(key, '01-account', 'Create your account — one scrollable page');
    await tap('Referred by a friend?');
    await tester.ensureVisible(find.text('Referral code or username').first);
    await shot(key, '02-referral', 'Optional referral field on the same form');
    await tester.pumpWidget(const SizedBox.shrink());
    formAuth.dispose();
    analytics.dispose();

    for (final branch in ['watchlist', 'favourites', 'log', 'avatar']) {
      GuestAccess.clear();
      final boundary = GlobalKey();
      final auth = JourneyAuth();
      auth.account = auth.account!.copyWith(countryId: 1);
      final router = await pumpJourney(tester, 'home', _Data(), auth,
          boundary: boundary, setup: _Setup());
      await tester.pumpAndSettle();
      if (branch == 'watchlist') {
        await pages(boundary, '03-choose-start', 'What brings you to Flixie?');
        await tap('Find something for my watchlist');
        await pages(boundary, '04-watchlist', 'Optional watchlist starter');
        await tester.tap(find.byTooltip('Save Alien'));
        await tester.pumpAndSettle();
        await tap('Continue');
        await pages(
            boundary, '05-services', 'Optional country, services and alerts');
        await tap('United Kingdom');
        await shot(boundary, '06-country', 'Country selection sheet');
        await tester.tap(find.widgetWithText(ListTile, 'United Kingdom'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(CheckboxListTile, 'Netflix'));
        await tester.pumpAndSettle();
        await tap('Save and go back');
        await tap('Skip for now');
        await pages(boundary, '07-start-updated',
            'Setup chooser after a saved watchlist');
      } else if (branch == 'favourites') {
        await tap('Add my favourites');
        await pages(boundary, '08-favourites', 'Optional favourites starter');
      } else if (branch == 'log') {
        await tap('Log something I’ve watched');
        await pages(boundary, '09-log-picker', 'Choose a film for your diary');
        await tester.tap(find.byTooltip('Log Alien'));
        await tester.pumpAndSettle();
        await pages(
            boundary, '10-log-editor', 'Optional first-watch diary editor');
        await tap('Save watch');
        await pages(boundary, '11-log-saved', 'Your watch is saved');
      } else {
        await tap('Choose an avatar');
        await pages(boundary, '12-avatar', 'Optional avatar and border sheet');
        await tap('Borders');
        await pages(boundary, '13-borders', 'Optional avatar border choices');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      router.dispose();
      auth.dispose();
    }
    File('$output/manifest.json').writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(manifest));
    debugDefaultTargetPlatformOverride = null;
    debugNetworkImageHttpClientProvider = null;
  });
}
