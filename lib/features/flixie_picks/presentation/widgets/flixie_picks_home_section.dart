import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'flixie_pick_card.dart';
import 'flixie_picks_builder.dart';

class FlixiePicksHomeSection extends StatelessWidget {
  const FlixiePicksHomeSection({super.key, this.horizontalPadding = 16});
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) => Padding(
      padding:
          EdgeInsets.fromLTRB(horizontalPadding, 24, horizontalPadding, 24),
      child: FlixiePicksBuilder(
          preview: true,
          builder: (context, posts) {
            if (posts.isEmpty) return const SizedBox.shrink();
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text('Flixie Picks',
                            style: Theme.of(context).textTheme.titleLarge),
                        TextButton(
                            onPressed: () => context.push('/picks'),
                            child: const Text('All picks')),
                      ]),
                  const SizedBox(height: 8),
                  FlixiePickCard(pick: posts.first),
                ]);
          }));
}
