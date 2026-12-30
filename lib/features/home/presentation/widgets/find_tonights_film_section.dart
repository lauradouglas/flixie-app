import 'package:flixie_app/l10n/localization.dart';
import 'home_tablet_layout.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

class HomeDiaryAction extends StatelessWidget {
  const HomeDiaryAction({super.key, required this.onDiary});
  final VoidCallback onDiary;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(Icons.menu_book_outlined, size: 19);
    if (MediaQuery.textScalerOf(context).scale(14) > 20) {
      return IconButton(tooltip: 'Diary', onPressed: onDiary, icon: icon);
    }
    return TextButton.icon(
        onPressed: onDiary,
        icon: icon,
        style:
            TextButton.styleFrom(foregroundColor: context.colors.primaryText),
        label: const Text('Diary'));
  }
}

/// The two picker modes share one flow, with explicit entry intent.
class HomePickActions extends StatelessWidget {
  const HomePickActions(
      {super.key, required this.onPickForMe, required this.onPickTogether});
  final VoidCallback onPickForMe, onPickTogether;

  @override
  Widget build(BuildContext context) => Padding(
      padding: EdgeInsets.symmetric(
          horizontal: HomeTabletLayout.active(context) ? 0 : 20, vertical: 20),
      child: LayoutBuilder(builder: (context, box) {
        Widget action(String label, IconData icon, VoidCallback onPressed) =>
            FilledButton.icon(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                    backgroundColor: context.colors.surfaceElevated,
                    foregroundColor: context.colors.textPrimary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11)),
                    minimumSize: const Size(0, 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    textStyle: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                icon: Icon(icon, size: 20, color: context.colors.primaryText),
                label: Text(label, textAlign: TextAlign.center));
        final solo = action('Pick for me', Icons.shuffle, onPickForMe);
        final together =
            action('Pick together', Icons.people_outline, onPickTogether);
        if (box.maxWidth < MediaQuery.textScalerOf(context).scale(296)) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [solo, const SizedBox(height: 10), together]);
        }
        return Row(children: [
          Expanded(child: solo),
          const SizedBox(width: 12),
          Expanded(child: together)
        ]);
      }));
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
