import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/watch_plans/models/watch_plan_preview.dart';
import 'support/shared_viewing_fixture.dart';

void main() {
  final now = DateTime(2026, 11, 13);
  test('a logged shared watch retains everyone and the actual viewing date',
      () {
    final request = sharedViewingFixture(scheduledFor: DateTime(2099));
    final p = directPlanPreview(request, 'viewer', now)!;
    expect(p.company, 'Jamie, Robin');
    expect(p.people.map((p) => p.id), ['viewer', 'jamie', 'robin']);
    expect(p.people.map((p) => p.profileBadges), [
      ['OG_USER'],
      ['EARLY_ADOPTER'],
      ['FOUNDER']
    ]);
    expect(p.actualWatch!.watchedAt, DateTime.utc(2026, 11, 12, 12));
    expect(p.scheduledFor, isNull);
    expect(p.upcoming(now), isFalse);
    expect(request.scheduledFor, DateTime(2099).toUtc());
    expect(p.route, '/watch-requests/shared-alien');
  });
  test('the first log uses confirmedAt ordering, never its submission date',
      () {
    final p = directPlanPreview(
        sharedViewingFixture(confirmations: [
          {
            'id': 'later',
            'userId': 'jamie',
            'watched': true,
            'confirmedAt': '2026-11-14T10:00:00Z',
            'watchEntry': {'watchedAt': '2026-11-11T12:00:00Z'}
          },
          {
            'id': 'first',
            'userId': 'viewer',
            'watched': true,
            'confirmedAt': '2026-11-13T10:00:00Z',
            'watchEntry': {'watchedAt': '2026-11-12T12:00:00Z'}
          },
          {
            'id': 'missed',
            'userId': 'robin',
            'watched': false,
            'confirmedAt': '2026-11-10T10:00:00Z'
          },
        ]),
        'viewer',
        now)!;
    expect(p.actualWatch!.userId, 'viewer');
    expect(p.actualWatch!.watchedAt, DateTime.utc(2026, 11, 12, 12));
  });
  for (final date in [null, 'invalid']) {
    test('an unknown first viewing date ($date) stays unknown', () {
      final p = directPlanPreview(
          sharedViewingFixture(confirmations: [
            {
              'id': 'later',
              'userId': 'jamie',
              'watched': true,
              'createdAt': '2026-11-14T10:00:00Z',
              'watchEntry': {'watchedAt': '2026-11-11T12:00:00Z'}
            },
            {
              'id': 'first',
              'userId': 'viewer',
              'watched': true,
              'createdAt': '2026-11-13T10:00:00Z',
              'watchEntry': {'watchedAt': date}
            },
          ], scheduledFor: DateTime(2099)),
          'viewer',
          now)!;
      expect(p.actualWatch!.userId, 'viewer');
      expect(p.actualWatch!.watchedAt, isNull);
      expect(p.scheduledFor, isNull);
    });
  }
  test('flexible and future planning remain when there is no watched log', () {
    final flexible =
        directPlanPreview(sharedViewingFixture(logged: false), 'viewer', now)!;
    expect(flexible.actualWatch, isNull);
    expect(flexible.scheduledFor, isNull);
    final future = directPlanPreview(
        sharedViewingFixture(logged: false, scheduledFor: DateTime(2099)),
        'viewer',
        now)!;
    expect(future.actualWatch, isNull);
    expect(future.upcoming(now), isTrue);
  });
  test('a missed response alone never becomes a viewing', () {
    final p = directPlanPreview(
        sharedViewingFixture(confirmations: [
          {
            'id': 'missed',
            'userId': 'jamie',
            'watched': false,
            'confirmedAt': '2026-11-13T10:00:00Z'
          },
        ]),
        'viewer',
        now)!;
    expect(p.actualWatch, isNull);
  });
  test('editing an earlier log keeps its original place in the shared history',
      () {
    final p = directPlanPreview(
        sharedViewingFixture(confirmations: [
          {
            'id': 'first-edited',
            'userId': 'viewer',
            'watched': true,
            'createdAt': '2026-11-10T10:00:00Z',
            'confirmedAt': '2026-11-14T10:00:00Z',
            'watchEntry': {'watchedAt': null}
          },
          {
            'id': 'later',
            'userId': 'jamie',
            'watched': true,
            'createdAt': '2026-11-12T10:00:00Z',
            'confirmedAt': '2026-11-12T10:00:00Z',
            'watchEntry': {'watchedAt': '2026-11-11T12:00:00Z'}
          },
        ]),
        'viewer',
        now)!;
    expect(p.actualWatch!.userId, 'viewer');
    expect(p.actualWatch!.watchedAt, isNull);
  });
}
