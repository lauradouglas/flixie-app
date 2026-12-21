import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import '../../support/api_fixture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import 'package:flixie_app/features/movies/models/season_rating_reminder.dart';
import 'package:flixie_app/features/movies/presentation/controllers/season_rating_reminder_controller.dart';
import '../../support/season_rating_reminder_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const owner = 'fictional-season-casey';
  late SeasonRatingReminderStore store;
  setUp(
      () => store = SeasonRatingReminderStore(scope: 'http://fixture.invalid'));
  tearDown(() => store.dispose());
  Future<void> offer() =>
      store.observe(owner, reminderShow(complete: false), reminderShow(),
          isCurrent: () => true);

  test('completion needs the full declared regular season and released dates',
      () {
    expect(isSeasonComplete(reminderShow(), 1), isTrue);
    for (final show in [
      reminderShow(complete: false),
      reminderShow(count: 10),
      reminderShow(count: null),
      reminderShow(confirmedCount: false),
      reminderShow(finaleDate: null),
      reminderShow(finaleDate: '2099-01-01'),
      reminderShow(number: 0)
    ]) {
      expect(isSeasonComplete(show, show.seasons.first.seasonNumber), isFalse);
    }
    final parsed = TvSeason.fromJson({
      'id': 1,
      'seasonNumber': 1,
      'episodes': [
        {'id': 11, 'episodeNumber': 1, 'watched': true, 'airDate': '2020-01-01'}
      ]
    });
    expect(parsed.episodeCountConfirmed, isFalse,
        reason: 'A count inferred from a partial episode list is insufficient');
  });
  test(
      'only a new completion is offered; bulk catch-up selects one latest season',
      () {
    expect(newlyCompletedSeason(reminderShow(), reminderShow()), isNull);
    final before = TvShow(id: 95396, name: 'Severance', seasons: [
      reminderShow(complete: false).seasons.single,
      reminderShow(complete: false, number: 2).seasons.single
    ]);
    final after = TvShow(id: 95396, name: 'Severance', seasons: [
      reminderShow().seasons.single,
      reminderShow(number: 2).seasons.single
    ]);
    expect(newlyCompletedSeason(before, after)!.seasonNumber, 2);
  });
  test('pending survives remount, isolates account/environment and expires',
      () async {
    await offer();
    final value = await store.pending(owner);
    expect(value!.showTitle, 'Severance');
    final reopened = SeasonRatingReminderStore(scope: store.scope);
    expect((await reopened.pending(owner))!.key, value.key);
    reopened.dispose();
    expect(await store.pending('another-fictional-user'), isNull);
    final other = SeasonRatingReminderStore(scope: 'http://other.invalid');
    expect(await other.pending(owner), isNull);
    other.dispose();
    expect(
        await store.pending(owner,
            now: value.completedAt.add(const Duration(days: 15))),
        isNull);
    expect(
        await store.pending(owner,
            now: value.completedAt.subtract(const Duration(days: 1))),
        isNull);
  });
  test(
      'dismissal survives a rewatch and does not remove a newer pending season',
      () async {
    await offer();
    final first = (await store.pending(owner))!;
    await store.observe(owner, reminderShow(complete: false, number: 2),
        reminderShow(number: 2),
        isCurrent: () => true);
    await store.retire(owner, first);
    expect((await store.pending(owner))!.seasonNumber, 2);
    final second = (await store.pending(owner))!;
    await store.retire(owner, second);
    await store.observe(owner, reminderShow(complete: false, number: 2),
        reminderShow(number: 2),
        isCurrent: () => true);
    expect(await store.pending(owner), isNull);
  });
  test(
      'failed writes and account changes do not offer; confirmed Undo removes it',
      () async {
    await store.observe(owner, reminderShow(complete: false), reminderShow(),
        allowNew: false, isCurrent: () => true);
    expect(await store.pending(owner), isNull);
    await store.observe(owner, reminderShow(complete: false), reminderShow(),
        isCurrent: () => false);
    expect(await store.pending(owner), isNull);
    await offer();
    await store.invalidateEpisodes(owner, 95396, [109], isCurrent: () => true);
    expect(await store.pending(owner), isNull);
  });
  test('reminder does no server reads unless a pending completion exists',
      () async {
    final auth = ReminderAuth(), service = ReminderService();
    final controller = SeasonRatingReminderController(
        auth: auth, store: store, service: service);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    await controller.load();
    expect(service.showReads + service.ratingReads, 0);
    await offer();
    await controller.load();
    expect(controller.reminder!.seasonNumber, 1);
  });
  test(
      'a pending reminder uses one season status and ignores unrelated activity',
      () async {
    await offer();
    final auth = ReminderAuth();
    final pending = (await store.pending(owner))!;
    final calls = <Uri>[];
    useApiFixture(MockClient((request) async {
      calls.add(request.url);
      return http.Response(
          jsonEncode({
            'showId': pending.showId,
            'seasonNumber': pending.seasonNumber,
            'showTitle': 'Sharp Objects',
            'eligible': true
          }),
          200);
    }));
    final controller = SeasonRatingReminderController(auth: auth, store: store);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    await controller.load();
    expect(controller.reminder?.showTitle, 'Sharp Objects');
    auth.markChanged(ActivityArea.watchlist);
    auth.markChanged(ActivityArea.diary);
    await Future<void>.delayed(Duration.zero);
    expect(calls.single.path,
        '/shows/${pending.showId}/season-ratings/1/reminder');
    expect(calls.single.queryParameters, {'userId': owner});
    auth.markChanged(ActivityArea.showProgress);
    await Future<void>.delayed(Duration.zero);
    expect(calls, hasLength(2));
  });

  for (final kind in ['rated', 'incomplete', 'not-rateable']) {
    test('current $kind season is suppressed before it can be shown', () async {
      await offer();
      final auth = ReminderAuth(), service = ReminderService();
      if (kind == 'rated') service.rating = 9;
      if (kind == 'incomplete') service.current = reminderShow(complete: false);
      if (kind == 'not-rateable') service.canRate = false;
      final controller = SeasonRatingReminderController(
          auth: auth, store: store, service: service);
      addTearDown(controller.dispose);
      addTearDown(auth.dispose);
      await controller.load();
      expect(controller.reminder, isNull);
      expect(await store.pending(owner), isNull);
    });
  }
  test(
      'read errors hide the invitation but retain it for a later successful visit',
      () async {
    await offer();
    final auth = ReminderAuth(), service = ReminderService()..failRead = true;
    final controller = SeasonRatingReminderController(
        auth: auth, store: store, service: service);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    await controller.load();
    expect(controller.reminder, isNull);
    expect(await store.pending(owner), isNotNull);
    service.failRead = false;
    await controller.load();
    expect(controller.reminder, isNotNull);
  });
  test(
      'failed rating retains the invitation; successful retry saves only the season',
      () async {
    await offer();
    final auth = ReminderAuth(), service = ReminderService()..failSave = true;
    final controller = SeasonRatingReminderController(
        auth: auth, store: store, service: service);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    await controller.load();
    final value = controller.reminder!;
    await expectLater(controller.save(value, 8.5), throwsStateError);
    expect(controller.reminder, same(value));
    expect(controller.saving, isFalse);
    service.failSave = false;
    await controller.save(value, 8.5);
    expect(service.saves.single, (owner, 95396, 1, 8.5));
    expect(controller.reminder, isNull);
    expect(await store.pending(owner), isNull);
  });
  test(
      'late progress from the previous account cannot show or save its reminder',
      () async {
    await offer();
    final auth = ReminderAuth(),
        service = ReminderService()..showGate = Completer<TvShow>();
    final controller = SeasonRatingReminderController(
        auth: auth, store: store, service: service);
    addTearDown(controller.dispose);
    addTearDown(auth.dispose);
    final load = controller.load();
    await Future<void>.delayed(Duration.zero);
    auth.select('fictional-season-jamie');
    service.showGate!.complete(reminderShow());
    await load;
    expect(controller.reminder, isNull);
    expect(service.saves, isEmpty);
  });
}
