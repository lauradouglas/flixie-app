import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import '../../models/walkthrough.dart';
import 'film_examples.dart';
import 'guide_player.dart';
import 'guide_target.dart';

class WatchWalkthrough extends GuidePlayer {
  const WatchWalkthrough(
      {super.key,
      required super.guide,
      required super.start,
      super.announcement});

  @override
  State<WatchWalkthrough> createState() => _WatchWalkthroughState();
}

class _WatchWalkthroughState extends GuidePlayerState<WatchWalkthrough> {
  bool get rewatch => widget.guide == Walkthrough.rewatch;
  String date = 'Today';
  int? rating;

  @override
  void prepareFrame(int frame) {
    date = 'Today';
    rating = frame >= 4 ? 9 : null;
  }

  void _chooseDate(String choice) => manual(() {
        date = choice;
        step = 3;
      });
  void _rate(int? choice) => manual(() {
        rating = choice;
        step = 4;
      });

  @override
  Widget example() {
    final label = rewatch ? 'Log again' : 'Rate & log';
    final score = rating == null ? 'Unrated' : '$rating/10';
    final (heading, description) = switch (step) {
      1 when rewatch => (
          'Seen it before?',
          'Tap Log again for a new viewing. To fix an old one, open the watch history on the film instead.'
        ),
      1 => (
          'Start with the film',
          'Open Alien and tap Rate & log. You can save the watch without writing a review.'
        ),
      2 => (
          'When did you watch it?',
          'Try today or another day. Choose Date unsure if you can’t remember when.'
        ),
      3 => (
          'What did you think?',
          'Try a score out of ten or skip the rating. ${rewatch ? 'The first watch keeps its own score.' : 'You can add a score later.'}'
        ),
      4 => (
          'Check your entry',
          'Tap Save watch. This example stays separate from your real watch history.'
        ),
      _ when rewatch => (
          'Two watches, two entries',
          'Your earlier rating is still there. Open the watch history on the film to see both entries.'
        ),
      _ => (
          'First watch logged',
          'Open the watch history on a film to see or edit your entry.'
        ),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuideInstruction(heading, description),
      ExampleFilmCard(
        detail: switch (step) {
          1 || 2 => rewatch ? 'Watched once · 7/10' : '1979 · Science fiction',
          3 => date,
          4 => '$date · $score',
          _ => rewatch ? 'Watched twice' : 'Watched once',
        },
        child: switch (step) {
          1 => GuideTarget(
              child: FilledButton.icon(
                  onPressed: advance,
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(label))),
          2 =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              GuideTarget(
                  child: OutlinedButton.icon(
                      onPressed: () => _chooseDate('Today'),
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: const Text('Today'))),
              OutlinedButton(
                  onPressed: () => _chooseDate('Yesterday'),
                  child: const Text('Yesterday')),
              TextButton(
                  onPressed: () => _chooseDate('Date unsure'),
                  child: const Text('Date unsure')),
            ]),
          3 => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your rating',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              LayoutBuilder(builder: (context, box) {
                final target = MediaQuery.textScalerOf(context)
                    .scale(26)
                    .clamp(48.0, double.infinity);
                final columns =
                    ((box.maxWidth + 8) / (target + 8)).floor().clamp(1, 5);
                final width = (box.maxWidth - (columns - 1) * 8) / columns;
                return Wrap(spacing: 8, runSpacing: 8, children: [
                  for (int i = 1; i <= 10; i++)
                    SizedBox(width: width, child: _scoreButton(i)),
                ]);
              }),
              TextButton(
                  onPressed: () => _rate(null),
                  child: const Text('Skip rating')),
            ]),
          4 => GuideTarget(
              child: FilledButton(
                  onPressed: advance, child: const Text('Save watch'))),
          _ => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$date · $score',
                  style: Theme.of(context).textTheme.titleMedium),
              if (rewatch) ...[
                const Divider(height: 24),
                const Text('12 June · 7/10')
              ],
            ]),
        },
      )
    ]);
  }

  Widget _scoreButton(int i) {
    final button = TextButton(
        style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: context.colors.surface,
            padding: const EdgeInsets.symmetric(vertical: 8)),
        onPressed: () => _rate(i),
        child: Text('$i', semanticsLabel: '$i out of 10'));
    return i == 9 ? GuideTarget(child: button) : button;
  }
}
