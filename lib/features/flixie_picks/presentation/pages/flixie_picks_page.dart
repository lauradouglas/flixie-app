import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import '../widgets/flixie_pick_card.dart';
import '../widgets/flixie_picks_builder.dart';

class FlixiePicksPage extends StatelessWidget {
  const FlixiePicksPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.colors.background,
      appBar: AppBar(
          title: const Text('Flixie Picks'),
          leading: BackButton(
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'))),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: FlixiePicksBuilder(
                      pagination: true,
                      builder: (context, posts) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                    'Film lists, double bills and a few reasons to press play. Something good for your next film night.',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium),
                                const SizedBox(height: 24),
                                for (var i = 0; i < posts.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 24),
                                  FlixiePickCard(pick: posts[i]),
                                ],
                                if (posts.isEmpty)
                                  const Text(
                                      'New film picks will appear here.'),
                              ]))))));
}
