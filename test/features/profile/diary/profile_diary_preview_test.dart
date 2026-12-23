import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/profile/data/profile_data_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/features/profile/presentation/controllers/profile_diary_controller.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_selection.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_diary_preview.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../../support/api_fixture.dart';
import '../profile_controller_test.dart' show ProfileAuth;
import '../profile_screen_test.dart' show ProfileScreenFixture, openProfileTab;
import 'diary_test.dart' show watch;

class _DelayedData extends ProfileDataService {
  final pending = Completer<DiaryRead>();
  int fullLoads = 0;
  @override
  Future<DiaryRead> diaryWeekPreview(String userId, DateTime monday) =>
      pending.future;
  @override
  Future<List<MovieWatchEntry>> movieWatches(String userId) async {
    fullLoads++;
    return [watch('from-calendar', null)];
  }
}

void main() {
  testWidgets(
      'Profile previews two entries, opens the full calendar and returns to bounded refreshes',
      (tester) async {
    final monday = diaryMonday(DateTime.now());
    final f = ProfileScreenFixture(diaryWatches: [
      for (var i = 0; i < 3; i++)
        {
          'id': 'watch-$i',
          'userId': 'viewer',
          'movieId': i + 1,
          'watchedAt':
              monday.add(Duration(hours: i + 1)).toUtc().toIso8601String(),
          'rewatch': i == 0,
          'movie': {
            'id': i + 1,
            'title': ['Alien', 'Spider-Man', 'Obsession'][i]
          }
        }
    ]);
    addTearDown(f.dispose);
    await http.runWithClient(() async {
      await tester.pumpWidget(f.app(1));
      await tester.pumpAndSettle();
      expect(f.diaryQueries.single, {
        'preview': 'week',
        'start': monday.toUtc().toIso8601String(),
        'end': DateTime(monday.year, monday.month, monday.day + 7)
            .toUtc()
            .toIso8601String(),
      });
      final preview = find.byType(ProfileDiaryPreview);
      expect(find.descendant(of: preview, matching: find.text('Rewatch')),
          findsOneWidget);
      expect(find.text('Alien'), findsOneWidget);
      expect(find.text('Spider-Man'), findsOneWidget);
      expect(find.text('Obsession'), findsNothing);
      await tester.ensureVisible(find.text('Open diary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open diary'));
      await tester.pumpAndSettle();
      expect(f.diaryQueries.map((q) => q['preview']), ['week', null]);
      expect(find.text('Obsession'), findsOneWidget);
      await openProfileTab(tester, 'Taste');
      expect(f.diaryQueries.length, 2);
      await f.auth.refreshUserData();
      await tester.pumpAndSettle();
      expect(f.diaryQueries.map((q) => q['preview']), ['week', null, 'week']);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => f.client);
  });

  test(
      'opening the diary supersedes a pending preview, including a late empty response',
      () async {
    final auth = ProfileAuth();
    final service = _DelayedData();
    final controller =
        ProfileDiaryController(auth: auth, service: service, previewOnly: true);
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    final preview = controller.load();
    controller.previewOnly = false;
    expect(controller.loaded, isFalse);
    await Future.wait([controller.load(), controller.load()]);
    expect(service.fullLoads, 1);
    service.pending.complete(
        (entries: <MovieWatchEntry>[], rewatches: <String>{}, complete: false));
    await preview;
    expect(controller.loaded, isTrue);
    expect(controller.selection.undated.single.id, 'from-calendar');
  });

  test('a pending preview cannot restore an old account after logout',
      () async {
    final auth = ProfileAuth();
    final service = _DelayedData();
    final controller =
        ProfileDiaryController(auth: auth, service: service, previewOnly: true);
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    final preview = controller.load();
    auth.select(null);
    service.pending.complete((
      entries: [watch('old', '2026-10-20')],
      rewatches: {'old'},
      complete: false
    ));
    await preview;
    expect(controller.loaded, isFalse);
    expect(controller.selection.days, isEmpty);
    expect(controller.selection.rewatches, isEmpty);
  });

  test('local Monday boundaries and rewatch IDs survive preview transport',
      () async {
    final monday = DateTime(2026, 3, 23);
    useApiFixture(MockClient((request) async {
      expect(request.url.queryParameters, {
        'preview': 'week',
        'start': monday.toUtc().toIso8601String(),
        'end': DateTime(2026, 3, 30).toUtc().toIso8601String()
      });
      return http.Response(
          jsonEncode([
            for (final id in ['kept', 'deleted', 'foreign'])
              {
                'id': id,
                'userId': id == 'foreign' ? 'other' : 'viewer',
                'movieId': 348,
                'removed': id == 'deleted',
                'rewatch': true,
                'watchedAt': monday.toUtc().toIso8601String()
              }
          ]),
          200);
    }));
    final page = await UserService.getDiaryWeekPreview('viewer', monday);
    expect(page.entries.single.id, 'kept');
    expect(page.rewatches, {'kept'});
  });

  test(
      'legacy preview fallback also supplies the calendar without fetching twice',
      () async {
    final auth = ProfileAuth();
    final controller = ProfileDiaryController(auth: auth, previewOnly: true);
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    final queries = <String?>[];
    useApiFixture(MockClient((request) async {
      queries.add(request.url.queryParameters['preview']);
      if (request.url.hasQuery) return http.Response('{}', 400);
      return http.Response(
          jsonEncode([
            {
              'id': 'legacy',
              'userId': 'viewer',
              'movieId': 348,
              'watchedAt': null
            }
          ]),
          200);
    }));
    await controller.load();
    controller.previewOnly = false;
    expect(controller.loaded, isTrue);
    expect(controller.selection.undated.single.id, 'legacy');
    expect(queries, ['week', null]);
  });

  for (final code in [400, 403, 500]) {
    test('HTTP $code only falls back for an unsupported preview', () async {
      final requests = <Uri>[];
      useApiFixture(MockClient((request) async {
        requests.add(request.url);
        if (request.url.hasQuery) return http.Response('{}', code);
        return http.Response(
            jsonEncode([
              {
                'id': 'legacy',
                'userId': 'viewer',
                'movieId': 348,
                'watchedAt': '2026-10-21'
              }
            ]),
            200);
      }));
      final pending =
          UserService.getDiaryWeekPreview('viewer', DateTime(2026, 10, 19));
      if (code == 400) {
        expect((await pending).entries.single.id, 'legacy');
        expect(requests.last.hasQuery, isFalse);
      } else {
        await expectLater(pending, throwsA(isA<ApiException>()));
      }
      expect(requests.length, code == 400 ? 2 : 1);
    });
  }

  test('calendar orders instants once, breaking equal time ties by entry ID',
      () {
    final data = DiarySelection([
      watch('last', '2026-10-12T09:00:00-04:00'),
      watch('b', '2026-10-12T14:00:00+02:00'),
      watch('a', '2026-10-12T12:00:00Z'),
    ]);
    expect(data.days.values.expand((rows) => rows).map((e) => e.id),
        ['a', 'b', 'last']);
    expect(data.rewatches, {'b', 'last'});
  });
}
