// Design prototype only. All reactions stay in memory; no account/API writes.
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';

enum SwipeReaction { interested, notForMe, notSure }

const swipeMockAssets = [
  'assets/editorial/posters/aftersun.jpg',
  'assets/editorial/posters/arrival.jpg',
  'assets/editorial/posters/get-out.jpg',
  'assets/editorial/posters/memento.jpg',
  'assets/editorial/posters/eternal-sunshine.jpg',
  'assets/icon/pip_emote_thumbs_up.png',
];
const _films = [
  _SwipeFilm('Aftersun', '2022 · Drama', 0,
      'Years later, a daughter revisits a summer holiday with her father.'),
  _SwipeFilm('Arrival', '2016 · Science fiction', 1,
      'A linguist searches for meaning when mysterious spacecraft arrive on Earth.'),
  _SwipeFilm('Get Out', '2017 · Thriller', 2,
      'A weekend with his girlfriend’s family takes a disturbing turn.'),
  _SwipeFilm('Memento', '2000 · Mystery', 3,
      'A man uses notes and photographs to pursue a mystery he cannot remember.'),
  _SwipeFilm('Eternal Sunshine of the Spotless Mind', '2004 · Romance', 4,
      'A couple try to erase the memories of their relationship.'),
];
void main() {
  if (!kDebugMode) throw StateError('Design prototype only.');
  runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const TasteSwipeMockup()));
}

class TasteSwipeMockup extends StatefulWidget {
  const TasteSwipeMockup(
      {super.key, this.previewDrag = 0, this.completed = false});
  final double previewDrag;
  final bool completed;
  @override
  State<TasteSwipeMockup> createState() => _TasteSwipeMockupState();
}

class _TasteSwipeMockupState extends State<TasteSwipeMockup> {
  final _answers = <SwipeReaction>[];
  int _index = 0;
  late bool _done = widget.completed;
  late double _drag = widget.previewDrag;
  bool _moving = false;
  void _choose(SwipeReaction reaction) => setState(() {
        _answers.add(reaction);
        _drag = 0;
        if (_index == _films.length - 1) {
          _done = true;
        } else {
          _index++;
        }
      });
  void _undo() => setState(() {
        if (_answers.isEmpty) return;
        _answers.removeLast();
        _index = _answers.length;
        _done = false;
        _drag = 0;
      });
  void _startOver() => setState(() {
        _answers.clear();
        _index = 0;
        _drag = 0;
        _done = false;
      });

  int get _interested =>
      _answers.where((a) => a == SwipeReaction.interested).length;
  int get _decisions =>
      _answers.where((a) => a != SwipeReaction.notSure).length;

  bool _inlineActions(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 700 ||
      MediaQuery.textScalerOf(context).scale(14) > 21;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(children: [
            const _Status(),
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(children: [
                  IconButton(
                      tooltip: _done ? 'Keep tuning' : 'Finish tuning',
                      onPressed: _done
                          ? _startOver
                          : () => setState(() => _done = true),
                      icon: const Icon(Icons.chevron_left_rounded, size: 30)),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text('Tune your picks',
                          style: Theme.of(context).textTheme.titleMedium)),
                  if (!_done)
                    TextButton(
                        onPressed: () => setState(() => _done = true),
                        child: const Text('Finish')),
                ])),
            Expanded(
                child: _done
                    ? _finish(context)
                    : _discover(context,
                        inlineActions: _inlineActions(context))),
            if (!_done && !_inlineActions(context)) _actions(context),
          ]),
        ))),
      );

  Widget _discover(BuildContext context, {bool inlineActions = false}) {
    final film = _films[_index];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('${_index + 1} of ${_films.length}',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.colors.light)),
          const Spacer(),
          TextButton(
              key: const ValueKey('undo-swipe'),
              onPressed: _answers.isEmpty ? null : _undo,
              style: TextButton.styleFrom(
                  disabledForegroundColor:
                      context.colors.medium.withValues(alpha: .5)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.undo_rounded, size: 17),
                SizedBox(width: 5),
                Text('Undo')
              ])),
        ]),
        const SizedBox(height: 3),
        Text('Would you watch this?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: 26, height: 1.2, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text('Swipe right if it catches your eye.',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.light)),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, box) {
          final heightCap = MediaQuery.orientationOf(context) ==
                  Orientation.landscape
              ? (MediaQuery.sizeOf(context).height - 140).clamp(180.0, 360.0) *
                  2 /
                  3
              : 226.0;
          final posterWidth = math.min(heightCap, box.maxWidth - 42);
          final positive = _drag > 0;
          final stampColor =
              positive ? context.colors.secondary : context.colors.danger;
          return SizedBox(
            height: posterWidth * 1.5 + 12,
            width: double.infinity,
            child: Stack(
                alignment: Alignment.topCenter,
                clipBehavior: Clip.none,
                children: [
                  if (_index + 1 < _films.length)
                    Transform.translate(
                        offset: const Offset(-6, 8),
                        child: Transform.rotate(
                            angle: -.035,
                            child: SizedBox(
                                width: posterWidth,
                                child: _Poster(
                                    film: _films[_index + 1], quiet: true)))),
                  GestureDetector(
                      key: const ValueKey('swipe-film'),
                      onHorizontalDragStart: (_) =>
                          setState(() => _moving = true),
                      onHorizontalDragUpdate: (event) =>
                          setState(() => _drag += event.delta.dx),
                      onHorizontalDragCancel: () => setState(() {
                            _moving = false;
                            _drag = 0;
                          }),
                      onHorizontalDragEnd: (_) {
                        _moving = false;
                        if (_drag.abs() >= posterWidth * .27) {
                          _choose(_drag > 0
                              ? SwipeReaction.interested
                              : SwipeReaction.notForMe);
                        } else {
                          setState(() => _drag = 0);
                        }
                      },
                      child: AnimatedContainer(
                        duration:
                            _moving || MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 170),
                        curve: Curves.easeOutCubic,
                        transformAlignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..translateByDouble(_drag, 0, 0, 1)
                          ..rotateZ(_drag / 750),
                        width: posterWidth,
                        child: Stack(children: [
                          _Poster(film: film),
                          if (_drag.abs() > 14)
                            Positioned(
                                top: 21,
                                left: 14,
                                right: 14,
                                child: Center(
                                    child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: context.colors.background
                                          .withValues(alpha: .94),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: stampColor, width: 2)),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      child: Text(
                                          positive
                                              ? 'Interested'
                                              : 'Not for me',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                  color: stampColor,
                                                  fontSize: 22,
                                                  fontWeight:
                                                      FontWeight.w800))),
                                ))),
                        ]),
                      )),
                ]),
          );
        }),
        const SizedBox(height: 9),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(film.title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 3),
                Text(film.metadata,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: context.colors.light)),
              ])),
          IconButton(
              key: const ValueKey('film-info'),
              tooltip: 'About ${film.title}',
              onPressed: () => _info(context, film),
              icon: Icon(Icons.info_outline_rounded,
                  size: 22, color: context.colors.primaryText)),
        ]),
        const SizedBox(height: 10),
        Text(film.hook,
            key: const ValueKey('film-hook'),
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: context.colors.light)),
        if (inlineActions) ...[
          const SizedBox(height: 20),
          _actions(context, embedded: true),
        ],
      ]),
    );
  }

  Widget _actions(BuildContext context, {bool embedded = false}) => Padding(
      padding: EdgeInsets.fromLTRB(embedded ? 0 : 22, 5, embedded ? 0 : 22, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final no = OutlinedButton.icon(
              key: const ValueKey('not-for-me'),
              onPressed: () => _choose(SwipeReaction.notForMe),
              icon: const Icon(Icons.close_rounded, size: 21),
              label: const Text('Not for me'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: context.colors.danger,
                  side: BorderSide(
                      color: context.colors.danger.withValues(alpha: .65)),
                  minimumSize: const Size(44, 52),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 12)));
          final yes = FilledButton.icon(
              key: const ValueKey('interested'),
              onPressed: () => _choose(SwipeReaction.interested),
              icon: const Icon(Icons.check_rounded, size: 21),
              label: const Text('Interested'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 52),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 12)));
          if (MediaQuery.textScalerOf(context).scale(14) > 21) {
            return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [yes, const SizedBox(height: 8), no]);
          }
          return Row(children: [
            Expanded(child: no),
            const SizedBox(width: 14),
            Expanded(child: yes)
          ]);
        }),
        TextButton(
            key: const ValueKey('not-sure'),
            onPressed: () => _choose(SwipeReaction.notSure),
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            child: const Text('Not sure · Skip')),
        const SizedBox(height: 3),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.lock_outline_rounded,
              size: 14, color: context.colors.light),
          const SizedBox(width: 6),
          Flexible(
              child: Text('Just for your recommendations',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: context.colors.light))),
        ]),
      ]));

  Future<void> _info(BuildContext context, _SwipeFilm film) =>
      showModalBottomSheet<void>(
          context: context,
          useRootNavigator: true,
          useSafeArea: true,
          isScrollControlled: true,
          backgroundColor: context.colors.surface,
          builder: (sheetContext) => SizedBox(
                height: MediaQuery.sizeOf(sheetContext).height * .72,
                child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text('About this film',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            IconButton(
                                tooltip: 'Close film details',
                                onPressed: () => Navigator.pop(sheetContext),
                                icon: const Icon(Icons.close_rounded))
                          ]),
                          const SizedBox(height: 12),
                          Center(
                              child: SizedBox(
                                  width: 140, child: _Poster(film: film))),
                          const SizedBox(height: 18),
                          Text(film.title,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          Text(film.metadata,
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 14),
                          Text(film.hook),
                        ])),
              ));

  Widget _finish(BuildContext context) {
    final illustrative = widget.completed && _answers.isEmpty;
    final total = illustrative ? 5 : _decisions;
    final interests = illustrative ? 3 : _interested;
    return Column(children: [
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 34, 28, 20),
              child: Column(children: [
                Image.asset(swipeMockAssets[5],
                    width: 135, height: 135, fit: BoxFit.contain),
                const SizedBox(height: 25),
                Text(total == 0 ? 'No rush.' : 'A little more you.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineLarge
                        ?.copyWith(fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(
                    total == 0
                        ? 'You can come back whenever you like.'
                        : '$total reactions to help shape your next picks.',
                    textAlign: TextAlign.center),
                if (interests > 0) ...[
                  const SizedBox(height: 28),
                  Text('Caught your eye',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (var i = 0; i < _films.length; i++)
                      if (illustrative
                          ? i < 3
                          : i < _answers.length &&
                              _answers[i] == SwipeReaction.interested) ...[
                        if (i > 0 &&
                            (illustrative ||
                                _answers
                                    .take(i)
                                    .contains(SwipeReaction.interested)))
                          const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              _Poster(film: _films[i]),
                              const SizedBox(height: 8),
                              Text(_films[i].title,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                            ])),
                      ],
                  ]),
                ],
              ]))),
      Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilledButton(
                onPressed: () => setState(() {
                      _done = false;
                      _index = 0;
                      _drag = 0;
                      _answers.clear();
                    }),
                style: FilledButton.styleFrom(minimumSize: const Size(44, 52)),
                child: const Text('Keep tuning')),
            if (_answers.isNotEmpty)
              TextButton(
                  onPressed: _undo, child: const Text('Undo last reaction')),
          ])),
    ]);
  }
}

class _SwipeFilm {
  const _SwipeFilm(this.title, this.metadata, this.asset, this.hook);
  final String title, metadata, hook;
  final int asset;
}

class _Poster extends StatelessWidget {
  const _Poster({required this.film, this.quiet = false});
  final _SwipeFilm film;
  final bool quiet;
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColorFiltered(
          colorFilter: ColorFilter.mode(
              quiet ? Colors.black.withValues(alpha: .3) : Colors.transparent,
              BlendMode.srcATop),
          child: AspectRatio(
              aspectRatio: 2 / 3,
              child: Image.asset(swipeMockAssets[film.asset],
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
