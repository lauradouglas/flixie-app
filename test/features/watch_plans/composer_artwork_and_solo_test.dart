import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watch_plans/models/unified_watch_plan.dart';
import 'package:flixie_app/features/watch_plans/presentation/sheets/unified_plan_sheets.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/watch_plan_components.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../support/unified_plan_fixture.dart';
import 'unified_watch_plans_test.dart' show open, viewer;

class _ArtworkService extends UnifiedPlanFixtureService {
  @override
  Future<List<MovieShort>> searchMovies(String query) async => [
        const MovieShort(
            id: 1339713, name: 'Obsession', poster: '/obsession.jpg')
      ];
}

void main() {
  for (final solo in [true, false]) {
    testWidgets(
        '${solo ? 'solo' : 'shared'} place choices match the people selected',
        (t) async {
      await open(
          t,
          Scaffold(
              body: PlanWhereSheet(
                  initial: const PlanPlace(),
                  viewer: 'viewer',
                  people: [
                viewer,
                if (!solo)
                  const WatchRequestUser(id: 'jamie', username: 'Jamie')
              ])));
      expect(find.text('At the cinema'), findsOneWidget);
      expect(find.text('Decide later'), findsOneWidget);
      expect(find.text('Watching separately'),
          solo ? findsNothing : findsOneWidget);
      expect(find.text(solo ? 'At home' : 'Together at home'), findsOneWidget);
      await t.tap(find.text(solo ? 'At home' : 'Together at home'));
      await t.pumpAndSettle();
      expect(find.text('Who’s hosting?'), solo ? findsNothing : findsOneWidget);
      expect(find.textContaining('Guests don’t all'),
          solo ? findsNothing : findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  for (final size in [const Size(320, 568), const Size(1024, 768)]) {
    testWidgets('single film poster becomes a full-proportion stack at $size',
        (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await open(
          t,
          Scaffold(
              body: UnifiedPlanComposer(
                  viewer: viewer,
                  initialMovie: const MovieShort(
                      id: 348, name: 'Alien', poster: '/alien.jpg'),
                  service: _ArtworkService(),
                  onSaved: (_) {})));
      expect(
          t
              .widget<WatchPlanPosterStack>(find.byType(WatchPlanPosterStack))
              .posters,
          hasLength(1));
      final poster = t.widget<WatchPlanPoster>(find.byType(WatchPlanPoster));
      expect(poster.path, '/alien.jpg');
      expect(poster.fit, BoxFit.contain);
      expect(t.getSize(find.byType(WatchPlanPoster)), const Size(32, 48));
      await t.ensureVisible(find.text('Add film option'));
      await t.tap(find.text('Add film option'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'Obsession');
      await t.pumpAndSettle();
      await t.tap(find.text('Obsession').last);
      await t.pumpAndSettle();
      final stack =
          t.widget<WatchPlanPosterStack>(find.byType(WatchPlanPosterStack));
      expect(
          stack.posters.map((p) => p.path), ['/alien.jpg', '/obsession.jpg']);
      expect(stack.posters.every((p) => p.fit == BoxFit.contain), true);
      expect(find.text('2 film options'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
