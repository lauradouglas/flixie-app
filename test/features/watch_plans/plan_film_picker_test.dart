import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/authentication/presentation/pages/auth_ui.dart';
import 'package:flixie_app/features/watch_plans/presentation/sheets/unified_plan_sheets.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/shared/plan_summary_rows.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/unified_plan_composer.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_request.dart';
import '../../support/unified_plan_fixture.dart';
import '../../support/watchlist_auth.dart';

class _FilmService extends UnifiedPlanFixtureService {
  @override
  Future<List<MovieShort>> searchMovies(String query) async =>
      [const MovieShort(id: 557, name: 'Spider-Man')];
}

Future<_FilmService> _openComposer(WidgetTester t, double scale) async {
  final auth = TestAuth();
  final service = _FilmService();
  addTearDown(auth.dispose);
  await t.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showPlanSheet<void>(
                          context,
                          'viewer',
                          UnifiedPlanComposer(
                              viewer: const WatchRequestUser(
                                  id: 'viewer', username: 'Maya'),
                              initialMovie:
                                  const MovieShort(id: 348, name: 'Alien'),
                              service: service,
                              onSaved: (_) {})),
                      child: const Text('Make plan')))))));
  await t.tap(find.text('Make plan'));
  await t.pumpAndSettle();
  final filmRow = find.widgetWithText(PlanSummaryRow, 'Alien');
  await t.ensureVisible(filmRow);
  await t.tap(filmRow);
  await t.pumpAndSettle();
  return service;
}

void main() {
  for (final (size, scale, keyboard) in [
    (const Size(320, 568), 2.0, 260.0),
    (const Size(430, 932), 1.0, 336.0),
    (const Size(844, 390), 2.0, 180.0),
    (const Size(1024, 768), 1.5, 300.0),
  ]) {
    testWidgets('film row opens an opaque picker and saves selection at $size',
        (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetViewInsets);
      final service = await _openComposer(t, scale);
      final picker = find.byType(MovieSearchSheet);
      final sheet = t.widget<BottomSheet>(
          find.ancestor(of: picker, matching: find.byType(BottomSheet)).first);
      expect(sheet.backgroundColor, t.element(picker).colors.surface,
          reason: 'the dimmed composer must not show through the film picker');
      expect(find.byTooltip('Close').hitTestable(), findsOneWidget);
      t.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await t.pumpAndSettle();
      final field =
          find.descendant(of: picker, matching: find.byType(TextField));
      await t.ensureVisible(field);
      await t.enterText(field, 'Spider');
      await t.pumpAndSettle();
      final result = find.text('Spider-Man');
      await t.ensureVisible(result);
      await t.pumpAndSettle();
      expect(t.getBottomRight(result).dy,
          lessThanOrEqualTo(size.height - keyboard));
      expect(t.takeException(), isNull);
      await t.tap(result);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(picker, findsNothing);
      expect(find.text('2 film options'), findsOneWidget);
      await t.ensureVisible(find.text('Save my plan'));
      await t.tap(find.text('Save my plan'));
      await t.pumpAndSettle();
      expect(service.creates.single['movies'], [348, 557]);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('closing the film picker preserves the watch plan draft',
      (t) async {
    final service = await _openComposer(t, 1);
    await t.tap(find.byTooltip('Close').hitTestable());
    await t.pumpAndSettle();
    expect(find.byType(MovieSearchSheet), findsNothing);
    expect(find.text('Make a watch plan'), findsOneWidget);
    expect(find.widgetWithText(PlanSummaryRow, 'Alien'), findsOneWidget);
    expect(service.creates, isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
