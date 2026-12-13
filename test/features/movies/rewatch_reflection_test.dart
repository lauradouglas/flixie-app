import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/movies/presentation/rewatch_reflection_flow.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_history_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/features/movies/models/rewatch_reflection.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_reflection_sheet.dart';

MovieWatchEntry watch(String id, String? date,
        {double? rating = 6,
        String? notes,
        String user = 'owner',
        bool removed = false}) =>
    MovieWatchEntry(
        id: id,
        userId: user,
        movieId: 157336,
        watchedAt: date,
        rating: rating,
        notes: notes,
        removed: removed);

class ReflectionAuth extends ChangeNotifier implements AuthProvider {
  User? account = const User(
      id: 'owner',
      username: 'Fixture',
      email: '',
      iconColorId: 0,
      completedSetup: true,
      darkMode: true);
  @override
  User? get dbUser => account;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  test(
      'comparison selects the actual nearest earlier dated owner entry, including backdated logs',
      () {
    final current = watch('new', '2024-01-01');
    final older = watch('first', '2023-11-12');
    expect(
        previousWatchFor(current, [
          watch('future', '2026-01-01'),
          watch('foreign', '2023-12-01', user: 'other'),
          watch('deleted', '2023-12-01', removed: true),
          watch('unknown', null),
          older
        ])?.id,
        'first');
    expect(previousWatchFor(watch('undated', null), [older]), isNull);
    expect(previousWatchFor(current, [current]), isNull);
  });
  testWidgets(
      'reflection saves separately, retry preserves text, and previous score and note remain unchanged',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var fail = true;
    final saved = <String>[];
    final previous = watch('old', '2023-11-12', notes: 'Earlier diary note');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RewatchReflectionSheet(
                previous: previous,
                current: watch('new', '2026-11-03', rating: 8),
                onSave: (body) async {
                  if (fail) throw Exception();
                  saved.add(body);
                }))));
    expect(find.text('6 / 10'), findsOneWidget);
    expect(find.text('8 / 10'), findsOneWidget);
    expect(find.text('Earlier diary note'), findsOneWidget);
    expect(find.text('Private reflection · only you'), findsOneWidget);
    await tester.enterText(
        find.byType(TextField), 'The family story meant more.');
    await tester.tap(find.text('Save reflection'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your watch is saved.'), findsOneWidget);
    expect(find.text('The family story meant more.'), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Save reflection'));
    await tester.pumpAndSettle();
    expect(saved, ['The family story meant more.']);
    expect(find.textContaining('Reflection saved privately.'), findsOneWidget);
    expect(previous.rating, 6);
    expect(previous.notes, 'Earlier diary note');
  });
  testWidgets(
      'same rating is neutral, unrated history is honest and large text fits',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(double? rating) async {
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: const MediaQueryData(
                  size: Size(360, 800), textScaler: TextScaler.linear(1.8)),
              child: Scaffold(
                  body: RewatchReflectionSheet(
                      previous: watch('old', '2023-11-12', rating: rating),
                      current: watch('new', '2026-11-03', rating: 6),
                      onSave: (_) async {})))));
      await tester.pumpAndSettle();
    }

    await show(6);
    expect(find.text('Same rating. Same feeling?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await show(null);
    expect(find.text('Not rated'), findsOneWidget);
    expect(find.text('How did it feel this time?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skipping reflection does not write or create another watch',
      (tester) async {
    var saves = 0;
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Builder(builder: (context) {
      return TextButton(
          onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => RewatchReflectionSheet(
                  previous: watch('old', '2023-11-12'),
                  current: watch('new', '2026-11-03'),
                  onSave: (_) async {
                    saves++;
                  },
                ),
              ),
          child: const Text('Open'));
    }))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip reflection'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(find.text('Open'), findsOneWidget);
  });
  testWidgets(
      'private reflections disappear immediately when the account changes',
      (tester) async {
    final auth = ReflectionAuth();
    addTearDown(auth.dispose);
    ApiClient.useClientForTesting(MockClient((request) async => http.Response(
        jsonEncode(request.url.path.endsWith('/reflections')
            ? {
                'items': [
                  {
                    'watchEntryId': 'new',
                    'previousWatchEntryId': 'old',
                    'body': 'Private owner thought'
                  }
                ]
              }
            : [
                watch('new', '2026-11-03').toJson(),
                watch('old', '2023-11-12').toJson()
              ]),
        200,
        headers: {'content-type': 'application/json'})));
    addTearDown(() => ApiClient.useClientForTesting(null));
    await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
            home: Scaffold(
                body: Builder(
                    builder: (context) => TextButton(
                        onPressed: () => showRewatchHistory(context,
                            userId: 'owner',
                            movieId: 157336,
                            movieTitle: 'Interstellar'),
                        child: const Text('Open history')))))));
    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();
    expect(find.text('Private owner thought'), findsOneWidget);
    auth.account = null;
    auth.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.text('Private owner thought'), findsNothing);
    expect(find.textContaining('Your session changed.'), findsOneWidget);
  });
  testWidgets(
      'editing a reflection keeps its original comparison even if an intermediate watch was added',
      (tester) async {
    final history = [
      watch('new', '2026-11-03'),
      watch('middle', '2025-01-01'),
      watch('old', '2023-11-12')
    ];
    String? compared;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: RewatchHistorySheet(
                movieTitle: 'Interstellar',
                loadHistory: () async => history,
                loadReflections: () async => [
                      const RewatchReflection(
                          watchEntryId: 'new',
                          previousWatchEntryId: 'old',
                          body: 'Original comparison')
                    ],
                onReflect: (current, previous, body) async {
                  compared = previous.id;
                }))));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit reflection'));
    await tester.tap(find.text('Edit reflection'));
    await tester.pumpAndSettle();
    expect(compared, 'old');
  });
}
