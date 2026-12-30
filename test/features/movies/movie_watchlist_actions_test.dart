import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_watchlist_actions.dart';
import 'package:flixie_app/features/saved_for_us/presentation/controllers/saved_for_us_controller.dart';
import 'package:flixie_app/features/watchlist/data/watch_soon_service.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watch_soon_controller.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Priority extends WatchSoonService {
  final writes = <(int, bool)>[];

  @override
  Future<List<WatchlistMovieDetails>> load() async => [];

  @override
  Future<void> set(int movieId, bool enabled) async {
    writes.add((movieId, enabled));
  }
}

void main() {
  for (final (width, scale, inline) in [
    (402.0, 1.0, true),
    (320.0, 2.0, false),
    (820.0, 1.5, true),
  ]) {
    testWidgets('saved film actions at width $width and scale $scale',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _Priority();
      var saveAttempts = 0;
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider(
              create: (_) => SavedForUsController()..sync('viewer')),
          ChangeNotifierProvider(
              create: (_) =>
                  WatchSoonController(service: service)..syncUser('viewer', 0)),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MovieWatchlistActions(
                  movie: const WatchlistMovieDetails(id: 348, title: 'Alien'),
                  saved: true,
                  enabled: true,
                  ensureSaved: () async {
                    saveAttempts++;
                    return false;
                  },
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      final share = find.text('Save this for us');
      final label = tester.widget<RichText>(
          find.descendant(of: share, matching: find.byType(RichText)));
      expect(label.text.style?.fontSize, 14);
      void checkLayout(String priority) {
        final a = tester.getCenter(share);
        final b = tester.getCenter(find.text(priority));
        if (inline) {
          expect(a.dy, closeTo(b.dy, 1));
          expect(a.dx, lessThan(b.dx));
        } else {
          expect(a.dy, lessThan(b.dy));
          expect(a.dx, closeTo(b.dx, 16));
        }
        expect(tester.takeException(), isNull);
      }

      checkLayout('Watch soon');
      await tester.tap(find.text('Watch soon'));
      await tester.pumpAndSettle();
      checkLayout('Watching soon');
      expect(service.writes, [(348, true)]);
      await tester.tap(share);
      await tester.pumpAndSettle();
      expect(saveAttempts, 1);
      expect(service.writes, [(348, true)]);
    });
  }
}
