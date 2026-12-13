import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_language_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../../pick_for_us_test.dart' show FakePickService, scroll;

class SequenceService extends FakePickService {
  int calls = 0;
  bool empty = false;
  List<int>? genres;
  String? matching;
  List<String> languages = [];
  @override
  Future<PickForUsResponse> pick(
      {String? friendId,
      String? groupId,
      String? originalLanguage,
      List<String> originalLanguages = const [],
      String request = '',
      bool allowRewatches = false,
      Set<String> avoid = const {},
      Set<int> excludeMovieIds = const {},
      List<int> genreIds = const [],
      String genreMatch = 'all',
      bool includePossible = true,
      bool includeUnknownContent = false,
      required int? maxMinutes,
      required String mood,
      required String venue,
      required String watching,
      required bool openToRent}) async {
    calls++;
    genres = genreIds;
    matching = genreMatch;
    languages = originalLanguages;
    if (empty) {
      return const PickForUsResponse([], 'We found fewer than three matches.',
          outcome: 'no_matches');
    }
    return const PickForUsResponse([
      PickForUsResult(MovieShort(id: 1, name: 'Alien'), 117),
      PickForUsResult(MovieShort(id: 2, name: 'Obsession'), 100),
      PickForUsResult(MovieShort(id: 3, name: 'Spider-Man'), 120),
    ], null, outcome: 'matches');
  }
}

void main() {
  test('language option reaches the API and Any preserves the legacy request',
      () async {
    final bodies = <Map<String, dynamic>>[];
    useApiFixture(MockClient((request) async {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return http.Response('{"choices":[],"message":null}', 200);
    }));
    for (final language in ['ja', null]) {
      await PickForUsService().pick(
          originalLanguage: language,
          maxMinutes: null,
          mood: 'any',
          venue: 'streaming',
          watching: 'together',
          openToRent: false);
    }
    await PickForUsService().pick(
        originalLanguages: ['en', 'ja'],
        maxMinutes: null,
        mood: 'any',
        venue: 'streaming',
        watching: 'together',
        openToRent: false);
    expect(bodies[2]['originalLanguages'], ['en', 'ja']);
    expect(bodies[2].containsKey('originalLanguage'), isFalse);
    expect(bodies.first['originalLanguage'], 'ja');
    expect(bodies[1].containsKey('originalLanguage'), isFalse);
    expect(bodies[1].containsKey('originalLanguages'), isFalse);
  });

  testWidgets(
      'empty language search keeps constraints visible and explains saved-service scope',
      (tester) async {
    final service = SequenceService()..empty = true;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: PickForUsScreen(userId: 'fixture', service: service)));
    await scroll(tester, find.text('Genre'), 150);
    await tester.tap(find.text('Genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sci-fi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply 1 genre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Original language'), 150);
    await tester.tap(find.text('Original language'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'japan');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Japanese'), 100,
        scrollable: find
            .descendant(
                of: find.byType(PickLanguageSheet),
                matching: find.byType(Scrollable))
            .first);
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(find.text('Japanese · Sci-fi · Any length'), findsOneWidget);
    expect(
        find.textContaining(
            'checked catalogue with these preferences and your saved services'),
        findsOneWidget);
    expect(find.textContaining('fewer than three'), findsNothing);
    expect(service.languages, ['ja']);
    expect(service.genres, [878]);
  });

  testWidgets(
      'language choices remain searchable and scrollable with large text',
      (tester) async {
    for (final size in [
      const Size(320, 640),
      const Size(844, 390),
      const Size(1024, 900)
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: const TextScaler.linear(2)),
              child: const Scaffold(
                  body: SingleChildScrollView(child: PickLanguageSheet())))));
      await tester.enterText(find.byType(TextField), 'Japanese');
      await tester.pumpAndSettle();
      final japaneseChoice = find.descendant(
          of: find.byType(ListTile), matching: find.text('Japanese'));
      await tester.scrollUntilVisible(japaneseChoice, 100,
          scrollable: find
              .descendant(
                  of: find.byType(PickLanguageSheet),
                  matching: find.byType(Scrollable))
              .first);
      expect(japaneseChoice, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'genre blend reaches API; pass consumes batch and Undo restores film',
      (tester) async {
    final service = SequenceService();
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: PickForUsScreen(userId: 'fixture', service: service)));
    await scroll(tester, find.text('Genre'), 150);
    await tester.tap(find.text('Genre'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Try a romantic comedy'), 150);
    await tester.tap(find.text('Try a romantic comedy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply 2 genres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(service.genres, [35, 10749]);
    expect(service.matching, 'all');
    expect(find.text('Alien'), findsOneWidget);
    await scroll(tester, find.text('Not tonight'), 150);
    await tester.tap(find.text('Not tonight'));
    await tester.pumpAndSettle();
    expect(find.text('Obsession'), findsOneWidget);
    expect(service.calls, 1);
    await scroll(tester, find.text('Undo'), 150);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
    expect(service.calls, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('language search selection survives pass, Edit and reset to any',
      (tester) async {
    final service = SequenceService();
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: PickForUsScreen(userId: 'fixture', service: service)));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Original language'), 150);
    expect(find.text('Any language'), findsOneWidget);
    await tester.tap(find.text('Original language'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'japan');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Japanese'), 100,
        scrollable: find
            .descendant(
                of: find.byType(PickLanguageSheet),
                matching: find.byType(Scrollable))
            .first);
    expect(find.text('Japanese'), findsOneWidget);
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(find.text('Apply (1)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'english');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('English'), 100,
        scrollable: find
            .descendant(
                of: find.byType(PickLanguageSheet),
                matching: find.byType(Scrollable))
            .first);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply (2)'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('English or Japanese'), findsOneWidget);
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(service.languages, ['en', 'ja']);
    await scroll(tester, find.text('Not tonight'), 150);
    await tester.tap(find.text('Not tonight'));
    await tester.pumpAndSettle();
    expect(service.calls, 1);
    expect(service.languages, ['en', 'ja']);
    await scroll(tester, find.text('Edit').first, -150);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    await scroll(tester, find.text('Original language'), 150);
    await tester.tap(find.text('Original language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.tap(find.byTooltip('Close language choices'));
    await tester.pumpAndSettle();
    expect(find.text('English or Japanese'), findsOneWidget);
    await tester.tap(find.text('Original language'));
    await tester.pumpAndSettle();
    expect(find.text('Apply (2)'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep any language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find my film'));
    await tester.pumpAndSettle();
    expect(service.languages, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
