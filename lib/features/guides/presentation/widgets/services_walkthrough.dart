import 'package:flutter/material.dart';
import 'film_examples.dart';
import 'guide_player.dart';
import 'guide_target.dart';

class ServicesWalkthrough extends GuidePlayer {
  const ServicesWalkthrough(
      {super.key,
      required super.guide,
      required super.start,
      super.announcement});

  @override
  State<ServicesWalkthrough> createState() => _ServicesWalkthroughState();
}

class _ServicesWalkthroughState extends GuidePlayerState<ServicesWalkthrough> {
  static const offers = {
    'Netflix': SampleFilm.arrival,
    'Disney+': SampleFilm.alien
  };
  final _selected = <String>{};
  bool _rentals = false;
  @override
  void prepareFrame(int frame) {
    _selected.clear();
    if (frame >= 3) _selected.add('Netflix');
    _rentals = false;
  }

  @override
  void previousStep() {
    if (step == 3) _selected.clear();
    super.previousStep();
  }

  void _choose(String service) => manual(() {
        if (!_selected.add(service)) _selected.remove(service);
        step = _selected.isEmpty ? 2 : 3;
      });

  @override
  Widget example() {
    final (heading, description) = switch (step) {
      1 => (
          'Start with your Watchlist',
          'Tap Services to narrow down your saved films. This example uses fictional availability.'
        ),
      2 => (
          'Where are you watching?',
          'Try Netflix or Disney+. These choices apply to this search only.'
        ),
      3 => (
          'Included or extra?',
          'Choose as many services as you like. Leave rentals off to see only included titles.'
        ),
      4 => (
          'Pick from the matches',
          'Tap Pick one to choose from this shortlist. These example offers may differ in your country.'
        ),
      _ => (
          'Tonight’s pick',
          'On your Watchlist, check the viewing options for your country. Your saved subscriptions stay the same.'
        ),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuideInstruction(heading, description),
      if (step == 1) ...[
        Text('Watchlist', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 8,
            children: [
              const Text('Time'),
              const Text('Genre'),
              GuideTarget(
                  child: OutlinedButton.icon(
                      onPressed: advance,
                      icon: const Icon(Icons.tv_rounded),
                      label: const Text('Services'))),
            ]),
        const SizedBox(height: 16),
        const ExampleShelf(SampleFilm.values, ranked: false),
      ],
      if (step == 2 || step == 3) ...[
        for (final name in offers.keys) _serviceOption(name),
        const SizedBox(height: 10),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include paid rentals'),
            value: _rentals,
            onChanged: (value) => manual(() => _rentals = value)),
        const SizedBox(height: 16),
        if (step == 3)
          GuideTarget(
              child: FilledButton(
                  onPressed: advance,
                  child: const Text('Use for this search',
                      textAlign: TextAlign.center))),
      ],
      if (step == 4) ...[
        GuideTarget(
            child: FilledButton.icon(
                onPressed: advance,
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Pick one'))),
        for (final name in _selected) ...[
          const SizedBox(height: 12),
          _offer(name)
        ],
        if (_rentals) ...[
          const SizedBox(height: 12),
          const ExampleFilmCard(
              film: SampleFilm.getOut, detail: 'Paid rental · Example')
        ],
      ],
      if (step == 5) _offer(_selected.first),
    ]);
  }

  Widget _serviceOption(String name) {
    final choice = CheckboxListTile(
        title: Text(name),
        value: _selected.contains(name),
        onChanged: (_) => _choose(name),
        controlAffinity: ListTileControlAffinity.leading);
    return step == 2 && name == 'Netflix' ? GuideTarget(child: choice) : choice;
  }

  Widget _offer(String name) => ExampleFilmCard(
      film: offers[name]!,
      icon: Icons.live_tv_rounded,
      detail: 'Included with $name · Example');
}
