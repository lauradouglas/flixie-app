import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';
import 'film_examples.dart';
import 'guide_player.dart';
import 'guide_target.dart';

class FavouriteWalkthrough extends GuidePlayer {
  const FavouriteWalkthrough(
      {super.key,
      required super.guide,
      required super.start,
      super.announcement});

  @override
  State<FavouriteWalkthrough> createState() => _FavouriteWalkthroughState();
}

class _FavouriteWalkthroughState
    extends GuidePlayerState<FavouriteWalkthrough> {
  bool get ranking => widget.guide == Walkthrough.rankFavourites;
  static const original = [
    SampleFilm.arrival,
    SampleFilm.getOut,
    SampleFilm.alien
  ];
  late List<SampleFilm> order;
  @override
  void prepareFrame(int frame) {
    order = [...original];
    if (!ranking) return;
    // Demonstrate both up-arrow taps before saving the new order.
    if (frame >= 4) {
      order.insert(0, order.removeLast());
    } else if (frame == 3 && elapsedSeconds == 9) {
      order.insert(1, order.removeLast());
    }
  }

  void move(int from, int to) {
    if (from == to) return;
    manual(() {
      order.insert(to, order.removeAt(from));
      step = 4;
    });
  }

  @override
  Widget example() {
    final (heading, description) = ranking
        ? switch (step) {
            1 => (
                'Start on your profile',
                'In this example you’re on Profile. Choose Taste to find your favourites.'
              ),
            2 => (
                'Find the pencil',
                'Tap the pencil beside Favourite films. You can rank your shows separately.'
              ),
            3 => (
                'Move a favourite',
                'Drag Alien to the top or use the up arrow. You can keep moving titles until you’re happy.'
              ),
            4 => (
                'Check your order',
                'Keep adjusting the order or tap Save ranking to see it on your profile.'
              ),
            _ => (
                'Your new number one',
                '${order.first.title} now leads your favourite films. You can change the order again at any time.'
              ),
          }
        : switch (step) {
            1 => (
                'Give it a heart',
                'Tap the heart on Alien to add it to your favourite films.'
              ),
            2 => (
                'Added to favourites',
                'Tap Profile to see where it went. You can also use Rank straight after adding a favourite.'
              ),
            3 => (
                'Find your picks',
                'Open Taste on your profile to see your favourite films and shows.'
              ),
            4 => (
                'See the whole list',
                'Tap All beside Favourite films to see your picks together.'
              ),
            _ => (
                'Alien is in your favourites',
                'You can keep up to ten films and ten shows. Use the pencil beside a category to change their order.'
              ),
          };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      GuideInstruction(heading, description),
      if (!ranking && step == 1)
        ExampleFilmCard(
            detail: '1979 · Science fiction',
            child: GuideTarget(
                child: OutlinedButton.icon(
                    icon: const Icon(Icons.favorite_border_rounded),
                    label: const Text('Favourite'),
                    onPressed: advance))),
      if (!ranking && step == 2) ...[
        const ExampleFilmCard(
            detail: 'Added to favourites', icon: Icons.favorite_rounded),
        const SizedBox(height: 16),
        GuideTarget(
            child: OutlinedButton.icon(
                onPressed: advance,
                icon: const Icon(Icons.person_outline_rounded),
                label: const Text('Profile'))),
      ],
      if (step == (ranking ? 1 : 3)) ...[
        Text('Profile', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GuideTarget(
                  child: TextButton(
                      onPressed: advance, child: const Text('Taste'))),
              const Text('Diary'),
              const Text('Activity'),
              const Text('Stats'),
            ]),
      ],
      if (step == (ranking ? 2 : 4) || step == 5) ...[
        Row(children: [
          Expanded(
              child: Text('Favourite films',
                  style: Theme.of(context).textTheme.titleMedium)),
          if (step != 5)
            GuideTarget(
                child: ranking
                    ? IconButton(
                        tooltip: 'Edit favourite films',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: advance)
                    : TextButton(
                        onPressed: advance, child: const Text('All (3)'))),
        ]),
        const SizedBox(height: 12),
        ExampleShelf(order),
      ],
      if (ranking && (step == 3 || step == 4)) ...[
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderStart: (_) => takeOver(),
          itemCount: order.length,
          onReorderItem: move,
          itemBuilder: (context, index) => _rankRow(context, index),
        ),
        const SizedBox(height: 16),
        if (step == 4)
          GuideTarget(
              child: FilledButton(
                  onPressed: advance, child: const Text('Save ranking'))),
      ],
    ]);
  }

  Widget _rankRow(BuildContext context, int index) {
    final film = order[index];
    final up = IconButton(
        tooltip: 'Move ${film.title} up',
        onPressed: index > 0 ? () => move(index, index - 1) : null,
        icon: const Icon(Icons.arrow_upward_rounded));
    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      if (step == 3 && film == SampleFilm.alien && index > 0)
        GuideTarget(child: up)
      else
        up,
      IconButton(
          tooltip: 'Move ${film.title} down',
          onPressed:
              index < order.length - 1 ? () => move(index, index + 1) : null,
          icon: const Icon(Icons.arrow_downward_rounded)),
    ]);
    return Padding(
        key: ValueKey(film),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: LayoutBuilder(builder: (context, bounds) {
          final stack =
              bounds.maxWidth < MediaQuery.textScalerOf(context).scale(340);
          return Row(children: [
            Text('${index + 1}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: context.colors.primaryText)),
            const SizedBox(width: 10),
            film.poster(40),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(film.title,
                      style: Theme.of(context).textTheme.titleSmall),
                  if (stack) controls,
                ])),
            if (!stack) controls,
            ReorderableDragStartListener(
                index: index,
                child: Semantics(
                    label: 'Drag to reorder ${film.title}',
                    child: const SizedBox.square(
                        dimension: 48,
                        child: Icon(Icons.drag_handle_rounded)))),
          ]);
        }));
  }
}
