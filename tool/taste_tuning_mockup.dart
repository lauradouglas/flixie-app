// Design prototype only. Choices stay in memory; no API, account or route writes.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_wordmark.dart';

enum TasteMockStage { entry, choice, complete }

enum TasteQuestionKind { enjoyment, interest }

const tasteMockAssets = [
  'assets/editorial/posters/arrival.jpg',
  'assets/images/guest-favourites/interstellar.jpg',
  'assets/editorial/posters/aftersun.jpg',
  'assets/editorial/posters/eternal-sunshine.jpg',
  'assets/editorial/posters/get-out.jpg',
  'assets/editorial/posters/handmaiden.jpg',
  'assets/icon/pip_emote_thumbs_up.png',
  'assets/icon/pip_emote_hand_heart.png',
  'assets/splash/pip/wordmark.png',
];

void main() {
  if (!kDebugMode) throw StateError('Design prototype only.');
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const TasteTuningMockup()));
}

class TasteTuningMockup extends StatefulWidget {
  const TasteTuningMockup(
      {super.key,
      this.initialStage = TasteMockStage.entry,
      this.initialQuestion = 0,
      this.showStatus = true});
  final TasteMockStage initialStage;
  final int initialQuestion;
  final bool showStatus;
  @override
  State<TasteTuningMockup> createState() => _TasteTuningMockupState();
}

class _TasteTuningMockupState extends State<TasteTuningMockup> {
  late TasteMockStage stage = widget.initialStage;
  late int question = widget.initialQuestion;
  final answers = <_TasteAnswer>[];
  int get saved =>
      widget.initialStage == TasteMockStage.complete && answers.isEmpty
          ? 5
          : answers.where((answer) => answer.value != null).length;
  final pairs = const [
    _TastePair(TasteQuestionKind.enjoyment, _Film('Arrival', '2016', 0),
        _Film('Interstellar', '2014', 1)),
    _TastePair(
        TasteQuestionKind.interest,
        _Film('Aftersun', '2022', 2,
            'Bittersweet memories of a father–daughter holiday.'),
        _Film('Get Out', '2017', 4,
            'An unsettling visit to his girlfriend’s family.')),
    _TastePair(
        TasteQuestionKind.interest,
        _Film('The Handmaiden', '2016', 5,
            'A con artist enters a wealthy heiress’s world.'),
        _Film('Eternal Sunshine of the Spotless Mind', '2004', 3,
            'A couple try to erase the memories of their relationship.')),
    _TastePair(TasteQuestionKind.enjoyment, _Film('Arrival', '2016', 0),
        _Film('Aftersun', '2022', 2)),
    _TastePair(
        TasteQuestionKind.interest,
        _Film('Interstellar', '2014', 1,
            'A father leaves Earth in search of a future.'),
        _Film('Get Out', '2017', 4,
            'An unsettling visit to his girlfriend’s family.')),
  ];

  @override
  void initState() {
    super.initState();
    // Prefix choices make standalone later-question mockups coherent.
    for (var i = 0; i < widget.initialQuestion; i++) {
      answers.add(_TasteAnswer(pairs[i], 'both'));
    }
  }

  int count(TasteQuestionKind kind) {
    if (widget.initialStage == TasteMockStage.complete && answers.isEmpty) {
      return kind == TasteQuestionKind.enjoyment ? 2 : 3;
    }
    return answers
        .where((answer) => answer.value != null && answer.pair.kind == kind)
        .length;
  }

  String get learningSummary {
    final preferences = count(TasteQuestionKind.enjoyment);
    final interests = count(TasteQuestionKind.interest);
    return '$preferences film ${preferences == 1 ? 'preference' : 'preferences'} · $interests new ${interests == 1 ? 'interest' : 'interests'}';
  }

  void choose(String? value) => setState(() {
        answers.add(_TasteAnswer(pairs[question], value));
        if (question == 4) {
          stage = TasteMockStage.complete;
        } else {
          question++;
        }
      });
  void undo() => setState(() {
        if (answers.isNotEmpty) {
          answers.removeLast();
          question = (question - 1).clamp(0, 4);
        }
      });
  void start() => setState(() {
        stage = TasteMockStage.choice;
        question = 0;
        answers.clear();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(children: [
            if (widget.showStatus) const _Status(),
            Expanded(
                child: switch (stage) {
              TasteMockStage.entry => _entry(context),
              TasteMockStage.choice => _choice(context),
              TasteMockStage.complete => _complete(context),
            }),
          ]),
        ))),
      );

  Widget _entry(BuildContext context) => Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 16, 8),
            child: Row(children: [
              const FlixieWordmark(fontSize: 32),
              const Spacer(),
              IconButton(
                  onPressed: () {},
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_none_rounded)),
            ])),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text('A little inspiration',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 12),
                      Wrap(spacing: 22, runSpacing: 10, children: [
                        _tab(context, 'For you', true),
                        _tab(context, 'Trending', false),
                        _tab(context, 'Your watchlist', false),
                      ]),
                      const SizedBox(height: 16),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                child: _homeFilm(context,
                                    const _Film('Arrival', '2016', 0))),
                            const SizedBox(width: 16),
                            Expanded(
                                child: _homeFilm(context,
                                    const _Film('Aftersun', '2022', 2))),
                          ]),
                      const SizedBox(height: 20),
                      DecoratedBox(
                          decoration: BoxDecoration(
                              color: context.colors.surface,
                              borderRadius: BorderRadius.circular(14)),
                          child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                Text('More your kind\nof thing',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .headlineSmall),
                                                const SizedBox(height: 10),
                                                Text(
                                                    'Films you love. New stories to discover.',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodyMedium),
                                              ])),
                                          const SizedBox(width: 12),
                                          Image.asset(tasteMockAssets[7],
                                              width: 80,
                                              height: 108,
                                              fit: BoxFit.contain),
                                        ]),
                                    const SizedBox(height: 20),
                                    _primary(context, 'Tune your picks', start,
                                        key: const ValueKey('start-tuning'),
                                        icon: Icons.arrow_forward_rounded),
                                    const SizedBox(height: 10),
                                    Center(
                                        child: Text(
                                            '5 quick choices · Always optional',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                    color:
                                                        context.colors.light))),
                                  ]))),
                      const SizedBox(height: 20),
                    ]))),
        const _Navigation(),
      ]);

  Widget _tab(BuildContext context, String label, bool active) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active
                    ? context.colors.textPrimary
                    : context.colors.light)),
        const SizedBox(height: 9),
        Container(
            height: 3,
            width: active ? 28 : 0,
            color: context.colors.primaryTint),
      ]);

  Widget _homeFilm(BuildContext context, _Film film) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _Poster(film: film),
        const SizedBox(height: 10),
        Text(film.title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 3),
        Text(film.year,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: context.colors.light)),
      ]);

  Widget _header(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Row(children: [
        IconButton(
            onPressed: () => setState(() => stage = TasteMockStage.entry),
            tooltip: 'Back to For you',
            icon: const Icon(Icons.chevron_left_rounded, size: 30)),
        const SizedBox(width: 6),
        Expanded(
            child: Text('Tune your picks',
                style: Theme.of(context).textTheme.titleMedium)),
        TextButton(
            onPressed: () => setState(() => stage =
                stage == TasteMockStage.complete
                    ? TasteMockStage.entry
                    : TasteMockStage.complete),
            child: Text(stage == TasteMockStage.complete ? 'Close' : 'Finish')),
      ]));

  Widget _choice(BuildContext context) {
    final pair = pairs[question];
    final interest = pair.kind == TasteQuestionKind.interest;
    return Column(children: [
      _header(context),
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 2, 22, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('${question + 1} of 5',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: context.colors.light)),
                      const Spacer(),
                      TextButton(
                          onPressed: answers.isEmpty ? null : undo,
                          style: TextButton.styleFrom(
                              disabledForegroundColor:
                                  context.colors.medium.withValues(alpha: .5)),
                          child: const Text('Undo')),
                    ]),
                    Row(children: [
                      for (var i = 0; i < 5; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                            child: Container(
                                height: 4,
                                decoration: BoxDecoration(
                                    color: i <= question
                                        ? context.colors.primaryTint
                                        : context.colors.tabBarBorder,
                                    borderRadius: BorderRadius.circular(2)))),
                      ]
                    ]),
                    SizedBox(height: interest ? 24 : 30),
                    Text(
                        interest
                            ? 'Which would you\nrather watch?'
                            : 'Which did you\nprefer?',
                        style: Theme.of(context)
                            .textTheme
                            .headlineLarge
                            ?.copyWith(
                                fontSize: 30,
                                height: 1.2,
                                fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    Text(
                        interest
                            ? 'Choose the story you’re more drawn to.'
                            : 'Choose the film you enjoyed more.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.colors.light)),
                    SizedBox(height: interest ? 20 : 24),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: _filmChoice(
                                  context, pair.left, 'left-choice',
                                  interest: interest)),
                          const SizedBox(width: 16),
                          Expanded(
                              child: _filmChoice(
                                  context, pair.right, 'right-choice',
                                  interest: interest)),
                        ]),
                    const SizedBox(height: 24),
                    LayoutBuilder(builder: (context, box) {
                      final both = OutlinedButton(
                          onPressed: () => choose('both'),
                          child:
                              Text(interest ? 'Both look good' : 'Liked both'));
                      final neither = OutlinedButton(
                          onPressed: () => choose('neither'),
                          child: Text(interest ? 'Neither' : 'Liked neither'));
                      if (MediaQuery.textScalerOf(context).scale(14) > 20 ||
                          box.maxWidth < 300) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              both,
                              const SizedBox(height: 8),
                              neither
                            ]);
                      }
                      return Row(children: [
                        Expanded(child: both),
                        const SizedBox(width: 12),
                        Expanded(child: neither)
                      ]);
                    }),
                    const SizedBox(height: 8),
                    Center(
                        child: TextButton(
                            onPressed: () => choose(null),
                            key: const ValueKey('skip-pair'),
                            child: const Text('Skip this pair'))),
                    const SizedBox(height: 24),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 15, color: context.colors.light),
                      const SizedBox(width: 7),
                      Flexible(
                          child: Text('Just for your recommendations',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(color: context.colors.light))),
                    ]),
                  ]))),
    ]);
  }

  Widget _filmChoice(BuildContext context, _Film film, String key,
          {bool interest = false}) =>
      Semantics(
          button: true,
          label:
              interest ? 'Interested in ${film.title}' : 'Prefer ${film.title}',
          child: InkWell(
              key: ValueKey(key),
              onTap: () => choose(film.title),
              borderRadius: BorderRadius.circular(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Poster(film: film),
                    const SizedBox(height: 12),
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Text(film.title,
                                  style:
                                      Theme.of(context).textTheme.titleMedium)),
                          const SizedBox(width: 6),
                          Icon(Icons.radio_button_unchecked_rounded,
                              size: 21, color: context.colors.primaryText),
                        ]),
                    const SizedBox(height: 4),
                    Text(film.year,
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(color: context.colors.light)),
                    if (interest) ...[
                      const SizedBox(height: 8),
                      Text(film.hook,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: context.colors.light)),
                    ],
                  ])));

  List<_Film> get pickedFilms {
    if (widget.initialStage == TasteMockStage.complete && answers.isEmpty) {
      return [pairs[0].left, pairs[1].left, pairs[1].right];
    }
    final selected = <String, _Film>{};
    for (final answer in answers) {
      for (final film in [answer.pair.left, answer.pair.right]) {
        if (answer.value == film.title || answer.value == 'both') {
          selected[film.title] = film;
        }
      }
    }
    return selected.values.take(3).toList();
  }

  Widget _complete(BuildContext context) => Column(children: [
        _header(context),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Image.asset(tasteMockAssets[6],
                          height: 135, width: 135, fit: BoxFit.contain),
                      const SizedBox(height: 24),
                      Text(saved == 0 ? 'No rush.' : 'A little more you.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineLarge
                              ?.copyWith(
                                  fontSize: 30,
                                  height: 1.2,
                                  fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Text(
                          saved == 0
                              ? 'You can come back whenever you like.'
                              : '$saved choices added to your taste.\nThey’ll help shape your next picks.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: context.colors.light)),
                      if (pickedFilms.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(learningSummary,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: context.colors.light)),
                        const SizedBox(height: 24),
                        Text('Films you’re drawn to',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 16),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final film in pickedFilms) ...[
                                if (film != pickedFilms.first)
                                  const SizedBox(width: 12),
                                Expanded(child: _homeFilm(context, film)),
                              ],
                            ]),
                      ],
                      const SizedBox(height: 28),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lock_outline_rounded,
                                size: 15, color: context.colors.light),
                            const SizedBox(width: 7),
                            Flexible(
                                child: Text('Your choices are private',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                            color: context.colors.light))),
                          ]),
                    ]))),
        Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _primary(context, 'See my picks',
                      () => setState(() => stage = TasteMockStage.entry),
                      icon: Icons.arrow_forward_rounded),
                  const SizedBox(height: 6),
                  TextButton(
                      onPressed: start, child: const Text('Keep tuning')),
                ])),
      ]);

  Widget _primary(BuildContext context, String label, VoidCallback action,
          {Key? key, IconData? icon}) =>
      SizedBox(
          width: double.infinity,
          child: FilledButton(
              onPressed: action,
              key: key,
              style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(label, textAlign: TextAlign.center)),
                if (icon != null) ...[
                  const SizedBox(width: 10),
                  Icon(icon, size: 20),
                ]
              ])));
}

class _Film {
  const _Film(this.title, this.year, this.asset, [this.hook = '']);
  final String title, year, hook;
  final int asset;
}

class _TastePair {
  const _TastePair(this.kind, this.left, this.right);
  final TasteQuestionKind kind;
  final _Film left, right;
}

class _TasteAnswer {
  const _TasteAnswer(this.pair, this.value);
  final _TastePair pair;
  final String? value;
}

class _Poster extends StatelessWidget {
  const _Poster({required this.film});
  final _Film film;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
          aspectRatio: 2 / 3,
          child: ColoredBox(
              color: context.colors.surface,
              child: Image.asset(tasteMockAssets[film.asset],
                  fit: BoxFit.contain))));
}

class _Status extends StatelessWidget {
  const _Status();
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 14, 22, 6),
      child: Row(children: [
        Text('9:41', style: Theme.of(context).textTheme.titleMedium),
        const Spacer(),
        const Icon(Icons.signal_cellular_alt_rounded, size: 17),
        const SizedBox(width: 5),
        const Icon(Icons.wifi_rounded, size: 17),
        const SizedBox(width: 7),
        const Icon(Icons.battery_5_bar_rounded, size: 20),
      ]));
}

class _Navigation extends StatelessWidget {
  const _Navigation();
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.fromLTRB(22, 10, 22, 18),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
          color: context.colors.surfaceElevated,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: context.colors.tabBarBorder)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        for (final icon in [
          Icons.home_outlined,
          Icons.search_rounded,
          Icons.bookmark_border_rounded,
          Icons.people_outline_rounded,
          Icons.person_outline_rounded
        ])
          IconButton(
              onPressed: () {},
              icon: Icon(icon, size: 28),
              tooltip: switch (icon) {
                Icons.home_outlined => 'Home',
                Icons.search_rounded => 'Search',
                Icons.bookmark_border_rounded => 'Watchlist',
                Icons.people_outline_rounded => 'Friends',
                _ => 'Profile',
              }),
      ]));
}
