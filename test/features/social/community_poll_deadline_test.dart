import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/social/presentation/widgets/discussion/community_poll_deadline.dart';

void main() {
  final now = DateTime.utc(2026, 10, 11, 20);
  test('deadlines have accurate minute countdowns and close at the boundary',
      () {
    final poll = {
      'closesAt': now.add(const Duration(minutes: 20)).toIso8601String()
    };
    expect(pollDeadlineLabel(poll, now: now), 'Closing in 20 mins');
    expect(pollVotingClosed(poll, now: now), false);
    expect(pollVotingClosed(poll, now: now.add(const Duration(minutes: 20))),
        true);
    expect(pollDeadlineLabel(poll, now: now.add(const Duration(minutes: 20))),
        'Voting closed');
    expect(pollDeadlineLabel({}, now: now), 'No deadline');
    expect(pollDeadlineLabel({'closedAt': now.toIso8601String()}, now: now),
        'Voting closed');
    expect(
        pollDeadlineLabel({
          'closesAt': now.add(const Duration(seconds: 20)).toIso8601String()
        }, now: now),
        'Closing in 1 min');
  });
  testWidgets(
      'only a visible open poll ticks, and controls close at its deadline',
      (t) async {
    var current = now;
    var builds = 0;
    final poll = {
      'closesAt': now.add(const Duration(seconds: 5)).toIso8601String()
    };
    Widget shell(Map<String, dynamic> value, {bool enabled = true}) =>
        MaterialApp(
            home: TickerMode(
                enabled: enabled,
                child: CommunityPollDeadline(
                    poll: value,
                    now: () => current,
                    builder: (closed, label) {
                      builds++;
                      return Column(
                          children: [label, if (!closed) const Text('Vote')]);
                    })));
    for (final value in [
      <String, dynamic>{},
      {...poll, 'closedAt': now.toIso8601String()},
      poll
    ]) {
      await t.pumpWidget(shell(value, enabled: value != poll));
      await t.pumpAndSettle();
      final initial = builds;
      await t.pump(const Duration(minutes: 1));
      expect(builds, initial);
    }
    await t.pumpWidget(shell(poll));
    expect(find.text('Vote'), findsOneWidget);
    current = current.add(const Duration(seconds: 5));
    await t.pump(const Duration(seconds: 5));
    expect(find.text('Voting closed'), findsOneWidget);
    expect(find.text('Vote'), findsNothing);
    final finalBuilds = builds;
    await t.pump(const Duration(minutes: 1));
    expect(builds, finalBuilds);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('countdown refreshes while a poll remains on screen', (t) async {
    var current = now;
    final closing = current.add(const Duration(minutes: 20));
    await t.pumpWidget(MaterialApp(
        home: CommunityPollDeadline(
            poll: {'closesAt': closing.toIso8601String()},
            now: () => current)));
    expect(find.text('Closing in 20 mins'), findsOneWidget);
    current = current.add(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
    expect(find.text('Closing in 19 mins'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
