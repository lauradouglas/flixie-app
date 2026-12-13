import 'package:flixie_app/l10n/localization.dart';
import 'home_tablet_layout.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

/// Home's quiet journal shortcut, below discovery.
class HomeJournalShortcuts extends StatelessWidget {
  const HomeJournalShortcuts({super.key, required this.onDiary});
  final VoidCallback onDiary;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: LayoutBuilder(builder: (context, box) {
        Widget action(IconData icon, String label, VoidCallback onTap) =>
            TextButton.icon(
                onPressed: onTap,
                style: TextButton.styleFrom(
                    minimumSize: const Size(44, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: context.colors.textPrimary),
                icon: Icon(icon, color: context.colors.primaryText, size: 22),
                label: Text(label));
        final diary =
            action(Icons.menu_book_outlined, 'Your film diary', onDiary);
        return DecoratedBox(
            decoration: BoxDecoration(
                border: Border.symmetric(
                    horizontal: BorderSide(
                        color: context.colors.tabBarBorder, width: .5))),
            child: Align(alignment: Alignment.centerLeft, child: diary));
      }));
}

/// The two picker modes share one flow, with explicit entry intent.
class HomePickActions extends StatelessWidget {
  const HomePickActions(
      {super.key, required this.onPickForMe, required this.onPickTogether});
  final VoidCallback onPickForMe, onPickTogether;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: DecoratedBox(
          decoration: BoxDecoration(
              border: Border.symmetric(
                  horizontal: BorderSide(
                      color: context.colors.tabBarBorder, width: .5))),
          child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Not sure what to watch?',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    LayoutBuilder(builder: (context, box) {
                      final solo = FilledButton.icon(
                          onPressed: onPickForMe,
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)),
                          icon: const Icon(Icons.shuffle, size: 20),
                          label: const Text('Pick for me',
                              textAlign: TextAlign.center));
                      final together = OutlinedButton.icon(
                          onPressed: onPickTogether,
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700)),
                          icon: const Icon(Icons.people_outline, size: 20),
                          label: const Text('Pick together',
                              textAlign: TextAlign.center));
                      if (box.maxWidth /
                              MediaQuery.textScalerOf(context).scale(1) <
                          320) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              solo,
                              const SizedBox(height: 10),
                              together
                            ]);
                      }
                      return Row(children: [
                        Expanded(child: solo),
                        const SizedBox(width: 10),
                        Expanded(child: together)
                      ]);
                    }),
                  ]))));
}

class FindTonightsFilmSection extends StatelessWidget {
  const FindTonightsFilmSection({super.key, required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    if (HomeTabletLayout.active(context)) {
      return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Icon(Icons.shuffle,
                      color: context.colors.primaryText, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                      child: Text('Find tonight’s film',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 20),
                Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('Not sure what to watch?',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(
                            context.l10n
                                .getAPersonalisedRecommendationBasedOnYourMoodAndFavouriteGenres,
                            style: TextStyle(
                                color: context.colors.light,
                                fontSize: 14,
                                height: 1.5)),
                      ])),
                ]),
                const SizedBox(height: 20),
                FilledButton.icon(
                    onPressed: onPick,
                    style:
                        FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                    icon: const Icon(Icons.shuffle, size: 18),
                    label: const Text('Pick for me')),
              ]));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: [
                      Icon(Icons.shuffle,
                          size: 24, color: context.colors.primaryText),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text('Find something to watch',
                                style: TextStyle(
                                    color: context.colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('Pick for me, or pick together.',
                                style: TextStyle(
                                    color: context.colors.light,
                                    fontSize: 14,
                                    height: 1.5)),
                          ])),
                    ])),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
