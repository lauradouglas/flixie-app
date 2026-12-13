import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/l10n/localization.dart';

/// Bundled, illustrative artwork. These examples never read or write an account.
const firstOpenPosterAssets = [
  'assets/images/welcome/hoppers.jpg',
  'assets/images/welcome/past-lives.jpg',
  'assets/images/guest-favourites/interstellar.jpg',
  'assets/images/welcome/severance.jpg',
  'assets/images/welcome/aftersun.png',
  'assets/images/welcome/the-bear.jpg',
  'assets/images/welcome/grand-budapest-hotel.jpg',
];

class FirstOpenPickExample extends StatefulWidget {
  const FirstOpenPickExample({super.key});
  @override
  State<FirstOpenPickExample> createState() => _FirstOpenPickExampleState();
}

class _FirstOpenPickExampleState extends State<FirstOpenPickExample> {
  bool _withFriends = true, _fun = true;

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ExampleHeading('Pick for Us'),
            const SizedBox(height: 12),
            _ExampleChoices(
                labels: const ['Just me', 'With friends'],
                selected: _withFriends ? 1 : 0,
                onSelected: (index) =>
                    setState(() => _withFriends = index == 1)),
            const SizedBox(height: 16),
            Row(children: [
              _Poster(
                  title: _fun ? 'Hoppers' : 'Past Lives',
                  asset: firstOpenPosterAssets[_fun ? 0 : 1],
                  width: 108),
              const SizedBox(width: 18),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    Text(_withFriends ? 'A pick to share' : 'A pick for you',
                        style: _small(context)),
                    const SizedBox(height: 7),
                    Semantics(
                        liveRegion: true,
                        child: Text(_fun ? 'Hoppers' : 'Past Lives',
                            style: _title(context))),
                    const SizedBox(height: 7),
                    Text(_fun ? 'A little fun.' : 'A little feeling.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.primaryText)),
                    if (_withFriends) ...[
                      const SizedBox(height: 8),
                      Semantics(
                          label: 'Illustrative friend opinion',
                          child: _IconText(Icons.thumb_up_outlined,
                              'Dougasaur recommends this',
                              style: _small(context).copyWith(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFB4E7CE)
                                      : const Color(0xFF205448)))),
                    ],
                    TextButton(
                        style: TextButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: EdgeInsets.zero,
                            alignment: Alignment.centerLeft),
                        onPressed: () => setState(() => _fun = !_fun),
                        child: const Row(children: [
                          Expanded(child: Text('Try another mood')),
                          SizedBox(width: 6),
                          Icon(Icons.shuffle_rounded, size: 16),
                        ])),
                  ])),
            ]),
            const SizedBox(height: 16),
            _IconText(Icons.tune_rounded, 'Your time & services in mind.',
                style: _small(context)),
          ]);
}

class FirstOpenWatchlistExample extends StatefulWidget {
  const FirstOpenWatchlistExample({super.key});
  @override
  State<FirstOpenWatchlistExample> createState() =>
      _FirstOpenWatchlistExampleState();
}

class _FirstOpenWatchlistExampleState extends State<FirstOpenWatchlistExample> {
  bool _shows = false;

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ExampleHeading('Your watchlist'),
            const SizedBox(height: 12),
            _ExampleChoices(
                labels: const ['Films', 'TV shows'],
                selected: _shows ? 1 : 0,
                onSelected: (index) => setState(() => _shows = index == 1)),
            const SizedBox(height: 18),
            if (_shows)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _Poster(
                    title: 'Severance',
                    asset: firstOpenPosterAssets[3],
                    width: 108),
                const SizedBox(width: 20),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text('Severance', style: _title(context, size: 18)),
                      const SizedBox(height: 8),
                      const Text('Your next series,\nsaved for later.'),
                    ])),
              ])
            else
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (index, title, caption, asset) in [
                          (
                            0,
                            'Past Lives',
                            'A little feeling',
                            firstOpenPosterAssets[1]
                          ),
                          (
                            1,
                            'Interstellar',
                            'A little wonder',
                            firstOpenPosterAssets[2]
                          ),
                          (
                            2,
                            'Hoppers',
                            'A little fun',
                            firstOpenPosterAssets[0]
                          ),
                        ]) ...[
                          if (index > 0) const SizedBox(width: 10),
                          Expanded(
                              flex: index == 1 ? 113 : 100,
                              child: Transform.translate(
                                  offset: Offset(0, index == 1 ? -10 : 0),
                                  child: Column(children: [
                                    _Poster(title: title, asset: asset),
                                    const SizedBox(height: 9),
                                    Text(caption,
                                        textAlign: TextAlign.center,
                                        style: _small(context)),
                                  ]))),
                        ]
                      ])),
            const SizedBox(height: 18),
            _IconText(
                Icons.filter_list_rounded, 'Filter by your streaming services.',
                style: _small(context)
                    .copyWith(color: context.colors.primaryText)),
          ]);
}

/// A local illustration of learning taste, not a rating or recommendation API.
class FirstOpenTasteExample extends StatefulWidget {
  const FirstOpenTasteExample({super.key});

  @override
  State<FirstOpenTasteExample> createState() => _FirstOpenTasteExampleState();
}

class _FirstOpenTasteExampleState extends State<FirstOpenTasteExample> {
  bool _rated = false, _recommended = false, _favourite = false;

  ButtonStyle _buttonStyle(bool selected) => OutlinedButton.styleFrom(
      minimumSize: const Size(44, 44),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      foregroundColor: selected ? Colors.white : const Color(0xFF4B315F),
      backgroundColor: selected ? const Color(0xFF60417E) : Colors.transparent,
      side: BorderSide(
          color: selected ? const Color(0xFF60417E) : const Color(0xFF83718E)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)));

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            LayoutBuilder(builder: (context, constraints) {
              final rotate = constraints.maxWidth >= 300 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 19;
              return Padding(
                  padding: EdgeInsets.symmetric(horizontal: rotate ? 4 : 0),
                  child: Transform.rotate(
                      angle: rotate ? -math.pi / 90 : 0,
                      child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: const Color(0xFFEEE5D3),
                              borderRadius: BorderRadius.circular(14)),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(children: [
                                  _Poster(
                                      title: 'Aftersun',
                                      asset: firstOpenPosterAssets[4],
                                      width: 56),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text('Aftersun',
                                            style: _title(context, size: 18)
                                                .copyWith(
                                                    color: const Color(
                                                        0xFF302834))),
                                        Text('Diary example',
                                            style: _small(context).copyWith(
                                                color:
                                                    const Color(0xFF5D5264))),
                                      ])),
                                ]),
                                const SizedBox(height: 10),
                                Wrap(spacing: 6, runSpacing: 6, children: [
                                  Semantics(
                                      toggled: _rated,
                                      child: Tooltip(
                                          message:
                                              'Preview rating Aftersun 8 out of 10',
                                          child: OutlinedButton.icon(
                                              key: const ValueKey(
                                                  'first-open-example-rating'),
                                              style: _buttonStyle(_rated),
                                              onPressed: () => setState(
                                                  () => _rated = !_rated),
                                              icon: Icon(
                                                  _rated
                                                      ? Icons.star_rounded
                                                      : Icons
                                                          .star_outline_rounded,
                                                  size: 16),
                                              label:
                                                  const Text('Rate 8 / 10')))),
                                  Semantics(
                                      toggled: _recommended,
                                      child: Tooltip(
                                          message:
                                              'Preview recommending Aftersun',
                                          child: OutlinedButton.icon(
                                              key: const ValueKey(
                                                  'first-open-example-recommendation'),
                                              style: _buttonStyle(_recommended),
                                              onPressed: () => setState(() =>
                                                  _recommended = !_recommended),
                                              icon: Icon(
                                                  _recommended
                                                      ? Icons.check_rounded
                                                      : Icons.thumb_up_outlined,
                                                  size: 16),
                                              label: const Text('Recommend')))),
                                  IconButton.outlined(
                                      key: const ValueKey(
                                          'first-open-example-favourite'),
                                      tooltip: context.l10n
                                          .firstOpenTasteFavouritePreview(
                                              'Aftersun'),
                                      isSelected: _favourite,
                                      style: _buttonStyle(_favourite),
                                      onPressed: () => setState(
                                          () => _favourite = !_favourite),
                                      icon: const Icon(
                                          Icons.favorite_border_rounded,
                                          size: 18),
                                      selectedIcon: const Icon(
                                          Icons.favorite_rounded,
                                          size: 18)),
                                ]),
                              ]))));
            }),
            const SizedBox(height: 16),
            Semantics(
                liveRegion: true,
                child: _IconText(
                    Icons.arrow_downward_rounded,
                    _recommended
                        ? 'Recommending a film helps shape your taste.'
                        : _favourite
                            ? context.l10n.firstOpenTasteFavouritesHelp
                            : _rated
                                ? 'Your ratings help Flixie learn your taste.'
                                : context.l10n.firstOpenTasteTryActions,
                    style: _small(context)
                        .copyWith(color: context.colors.primaryText))),
            const SizedBox(height: 16),
            Row(children: [
              _Poster(
                  title: 'Past Lives',
                  asset: firstOpenPosterAssets[1],
                  width: 64),
              const SizedBox(width: 12),
              Expanded(
                  child: Semantics(
                      liveRegion: true,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                _rated || _recommended || _favourite
                                    ? 'A more personal pick'
                                    : 'A film to discover',
                                style: _small(context)),
                            const SizedBox(height: 6),
                            Text('Past Lives',
                                style: _title(context, size: 21)),
                            const SizedBox(height: 6),
                            Text(
                                _recommended
                                    ? 'For your love of thoughtful dramas.'
                                    : _favourite
                                        ? 'For your love of intimate dramas.'
                                        : _rated
                                            ? 'A drama pick for your taste.'
                                            : 'Something for a thoughtful night.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                        color: context.colors.primaryText)),
                          ]))),
            ]),
          ]);
}

class FirstOpenPeopleExample extends StatelessWidget {
  const FirstOpenPeopleExample({super.key});

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const _ExampleLabel('Example watch plan & community'),
            const SizedBox(height: 17),
            Row(children: [
              _Poster(
                  title: 'The Grand Budapest Hotel',
                  asset: firstOpenPosterAssets[6],
                  width: 87),
              const SizedBox(width: 17),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    Text('Film night?', style: _title(context)),
                    const SizedBox(height: 10),
                    _IconText(Icons.calendar_today_outlined, 'Friday · 19:30',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? const Color(0xFFB4E7CE)
                                    : const Color(0xFF205448),
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    ExcludeSemantics(
                        child: Wrap(children: [
                      for (final asset in const [
                        'assets/icon/community_pips/pip-flixie-hoodie.png',
                        'assets/icon/community_pips/pip-detective.png',
                      ])
                        Image.asset(asset,
                            width: 53, height: 53, fit: BoxFit.contain),
                    ])),
                  ])),
            ]),
            const SizedBox(height: 17),
            Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: const Color(0xFFDDCFFF),
                    borderRadius: BorderRadius.circular(14)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _IconText(Icons.forum_outlined, 'Comfort watches',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  color: const Color(0xFF352645),
                                  fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text('“What’s your rainy-day rewatch?”',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: const Color(0xFF352645))),
                      const SizedBox(height: 8),
                      Text('A conversation for your kind of film people.',
                          style: _small(context)
                              .copyWith(color: const Color(0xFF655076))),
                    ])),
          ]);
}

class _ExampleHeading extends StatelessWidget {
  const _ExampleHeading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(title, style: _title(context, size: 18)),
            const _ExampleLabel('Example'),
          ]);
}

class _ExampleLabel extends StatelessWidget {
  const _ExampleLabel(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Text.rich(
      TextSpan(children: [
        WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
                padding: const EdgeInsets.only(right: 5),
                child: Icon(Icons.auto_awesome_outlined,
                    size: 13, color: context.colors.light))),
        TextSpan(text: label),
      ]),
      style: _small(context));
}

class _ExampleChoices extends StatelessWidget {
  const _ExampleChoices(
      {required this.labels, required this.selected, required this.onSelected});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  @override
  Widget build(BuildContext context) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (index, label) in labels.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
              child: FlixiePill.artworkChoice(
                  label: Text(label, textAlign: TextAlign.center),
                  selected: index == selected,
                  onSelected: (_) => onSelected(index),
                  theme: const ChipThemeData(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 12)))),
        ],
      ]);
}

class _Poster extends StatelessWidget {
  const _Poster({required this.title, required this.asset, this.width});
  final String title, asset;
  final double? width;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      child: AspectRatio(
          aspectRatio: 2 / 3,
          child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(asset,
                  fit: BoxFit.contain, semanticLabel: '$title poster'))));
}

class _IconText extends StatelessWidget {
  const _IconText(this.icon, this.text, {this.style});
  final IconData icon;
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 16, color: style?.color),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: style)),
      ]);
}

TextStyle _small(BuildContext context) => Theme.of(context)
    .textTheme
    .bodySmall!
    .copyWith(fontSize: 12, height: 1.5, color: context.colors.light);
TextStyle _title(BuildContext context, {double size = 22}) =>
    Theme.of(context).textTheme.titleLarge!.copyWith(
        fontSize: size,
        height: 1.2,
        fontWeight: FontWeight.w800,
        letterSpacing: -.4);
