import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/l10n/localization.dart';
import 'first_open_examples.dart';

enum FirstOpenSlide {
  picker('What shall', 'we watch?', 'Pick for Us'),
  watchlist('Your next watches.', 'All together.', 'Watchlist and services'),
  history('Your picks.', 'Getting smarter.', 'Your picks get smarter'),
  people('Find your', 'film people.', 'Friends and communities');

  const FirstOpenSlide(this.opening, this.emphasis, this.label);
  final String opening, emphasis, label;
  String get title => '$opening\n$emphasis';

  String description(BuildContext context) => switch (this) {
        picker =>
          'Find a film for your mood, time and services. Your taste, with a little help from your friends.',
        watchlist =>
          'Save films and TV shows, filter by your services and keep track of your episodes.',
        history => context.l10n.firstOpenTasteDescription,
        people =>
          'Make watch plans, share opinions and join communities. Your account keeps it together.',
      };

  String? supportingDescription(BuildContext context) =>
      this == history ? context.l10n.firstOpenTastePeopleDescription : null;
}

class FirstOpenSlideContent extends StatefulWidget {
  const FirstOpenSlideContent({super.key, required this.slide});
  final FirstOpenSlide slide;

  @override
  State<FirstOpenSlideContent> createState() => _FirstOpenSlideContentState();
}

class _FirstOpenSlideContentState extends State<FirstOpenSlideContent>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final slide = widget.slide;
    final bodyStyle = Theme.of(context)
        .textTheme
        .bodyMedium
        ?.copyWith(color: context.colors.light);
    final taste = slide == FirstOpenSlide.history;
    final art = ConstrainedBox(
        constraints: BoxConstraints(minHeight: taste ? 0 : 300),
        child: Center(
            child: switch (slide) {
          FirstOpenSlide.picker => const FirstOpenPickExample(),
          FirstOpenSlide.watchlist => const FirstOpenWatchlistExample(),
          FirstOpenSlide.history => const FirstOpenTasteExample(),
          FirstOpenSlide.people => const FirstOpenPeopleExample(),
        }));
    final copy =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          header: true,
          child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${slide.opening}\n'),
                TextSpan(
                    text: slide.emphasis,
                    style: TextStyle(color: context.colors.primaryText)),
              ]),
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontSize: 32,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7))),
      const SizedBox(height: 14),
      Text(slide.description(context), style: bodyStyle),
      if (slide.supportingDescription(context)
          case final supportingDescription?) ...[
        const SizedBox(height: 8),
        Text(supportingDescription, style: bodyStyle),
      ],
    ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (slide == FirstOpenSlide.picker) ...[
        Text(context.l10n.firstOpenWelcome, style: bodyStyle),
        const SizedBox(height: 12),
      ],
      if (taste) ...[
        copy,
        const SizedBox(height: 14),
        art
      ] else ...[
        art,
        const SizedBox(height: 22),
        copy
      ],
    ]);
  }
}
