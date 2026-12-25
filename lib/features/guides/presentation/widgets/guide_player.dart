import 'dart:async';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/widgets/flixie_sheet_layout.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';
import 'guide_intro.dart';

/// Owns playback and navigation. Each lesson supplies only its local example.
abstract class GuidePlayer extends StatefulWidget {
  const GuidePlayer(
      {super.key, required this.guide, required this.start, this.announcement});
  final Walkthrough guide;
  final GuideStart start;
  final String? announcement;
}

abstract class GuidePlayerState<T extends GuidePlayer> extends State<T>
    with WidgetsBindingObserver {
  static const _duration = Walkthrough.trailerSeconds;
  // 0 is the written guide. Frames 1–4 demonstrate the steps, 5 is the result.
  int step = 0;
  int get elapsedSeconds => _seconds;

  /// Reconstruct the example at the requested time, including a backwards seek.
  void prepareFrame(int frame);
  Widget example();
  void previousStep() {
    step--;
  }

  void advance() => manual(() => step++);
  void restart(GuideStart mode) => setState(() => _start(mode));

  bool _trailer = false;
  bool _seeking = false;
  Timer? _timer;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.start != GuideStart.guide) _start(widget.start);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) _pause();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _timer != null) setState(_pause);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pause();
    super.dispose();
  }

  void _pause() {
    _timer?.cancel();
    _timer = null;
    _seeking = false;
  }

  void takeOver() => setState(_takeOver);

  void _takeOver() {
    _pause();
    _trailer = false;
  }

  void _start(GuideStart mode) {
    _pause();
    _seconds = 0;
    _trailer = mode == GuideStart.trailer;
    step = mode == GuideStart.guide ? 0 : 1;
    if (step == 1) prepareFrame(step);
    if (_trailer) _play();
  }

  void _play() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_seeking) setState(() => _seek(_seconds + 1));
    });
  }

  void _seek(int second) {
    _seconds = second.clamp(0, _duration);
    final next = switch (_seconds) {
      < 3 => 1,
      < 7 => 2,
      < 10 => 3,
      _ => _seeking || _seconds < _duration ? 4 : 5,
    };
    if (next == 5) _pause();
    step = next;
    prepareFrame(step);
  }

  /// Interacting with a trailer continues practice from that exact frame.
  void manual(VoidCallback action) => setState(() {
        _takeOver();
        action();
      });

  void _back() {
    if (_trailer || step == 5) {
      restart(GuideStart.guide);
    } else {
      setState(previousStep);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = step == 0;
    final done = step == 5;
    final mode = _trailer ? 'Trailer' : 'Practice';
    final size = MediaQuery.sizeOf(context);
    final compact =
        size.width - 40 < MediaQuery.textScalerOf(context).scale(270);
    final progress = compact ? '${step}/4' : '${step} of 4';
    return FlixieSheetLayout(
      bodyKey: ValueKey(step),
      fillHeight: _trailer && !done,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            if (guide)
              Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Image.asset('assets/icon/flixie_f_transparent.png',
                      width: 24, height: 24, excludeFromSemantics: true))
            else
              IconButton(
                  tooltip: _trailer || done ? 'Back to guide' : 'Previous step',
                  onPressed: _back,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(
                    guide
                        ? (widget.announcement == null
                            ? 'How-to guides'
                            : 'What’s new')
                        : done
                            ? '$mode complete'
                            : '$mode · $progress',
                    style: Theme.of(context).textTheme.titleMedium)),
            const CloseButton(),
          ]),
          if (!guide && !done && !_trailer)
            Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: LinearProgressIndicator(
                  value: step / 4,
                  color: context.colors.primaryText,
                  backgroundColor: context.colors.tabBarBorder,
                  borderRadius: BorderRadius.circular(4),
                )),
        ]),
      ),
      body: guide
          ? GuideIntro(guide: widget.guide, title: widget.announcement)
          : !done
              ? example()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                      example(),
                      const SizedBox(height: 18),
                      FilledButton(
                          onPressed: () => restart(GuideStart.practice),
                          child: const Text('Try it yourself')),
                      TextButton.icon(
                          onPressed: () => restart(GuideStart.trailer),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Replay trailer')),
                    ]),
      footer: guide
          ? GuideActions(onStart: restart)
          : _controls(context, compact: compact || size.height < 450),
    );
  }

  Widget _controls(BuildContext context, {required bool compact}) {
    final theme = Theme.of(context).textTheme;
    final playing = _trailer && step != 5;
    const notice = 'Example only · Nothing is saved to your account';
    final elapsed = '0:${_seconds.toString().padLeft(2, '0')}';
    final takeoverButton = TextButton(
        onPressed: takeOver,
        child: const Text('Let me try', textAlign: TextAlign.center));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (playing)
        Row(children: [
          IconButton(
              tooltip: _timer == null ? 'Resume' : 'Pause',
              onPressed: () => setState(_timer == null ? _play : _pause),
              icon: Icon(_timer == null
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded)),
          Expanded(
              child: Semantics(
            label: 'Trailer position',
            child: Slider(
              value: _seconds.toDouble(),
              max: _duration.toDouble(),
              divisions: _duration,
              activeColor: context.colors.primaryText,
              semanticFormatterCallback: (v) =>
                  '${v.round()} of $_duration seconds',
              onChangeStart: (_) => _seeking = true,
              onChanged: (v) => setState(() => _seek(v.round())),
              onChangeEnd: (v) => setState(() {
                _seeking = false;
                _seek(v.round());
              }),
            ),
          )),
          Text(compact ? elapsed : '$elapsed / 0:$_duration',
              style: theme.bodySmall),
        ]),
      Row(children: [
        Expanded(
            child: Text(playing && compact ? 'Demo' : notice,
                semanticsLabel: notice,
                textAlign: playing ? TextAlign.start : TextAlign.center,
                style: theme.bodySmall?.copyWith(color: context.colors.light))),
        if (playing) ...[
          const SizedBox(width: 8),
          if (compact)
            Flexible(flex: 2, child: takeoverButton)
          else
            takeoverButton,
        ],
      ]),
    ]);
  }
}
