import 'package:flixie_app/features/movies/models/episode_catch_up.dart';
import 'package:flutter/material.dart';

import '../../models/episode_practice.dart';
import '../../models/walkthrough.dart';
import 'guide_player.dart';
import 'episode_summary.dart';
import 'episode_examples.dart';

class EpisodeWalkthrough extends GuidePlayer {
  const EpisodeWalkthrough(
      {super.key, required super.start, super.announcement})
      : super(guide: Walkthrough.episodeCatchUp);
  @override
  State<EpisodeWalkthrough> createState() => _EpisodeWalkthroughState();
}

class _EpisodeWalkthroughState extends GuidePlayerState<EpisodeWalkthrough> {
  late EpisodePractice _sample;
  EpisodeRange? _range;
  bool _undone = false;

  @override
  void prepareFrame(int frame) {
    _sample = EpisodePractice();
    _range = frame >= 4 ? _sample.through(5) : null;
    _undone = false;
    if (frame == 5) _sample.apply(_range!);
  }

  @override
  void previousStep() {
    _range = null;
    super.previousStep();
  }

  void _confirm() {
    _sample.apply(_range!);
    step = 5;
  }

  @override
  Widget example() => switch (step) {
        1 || 2 => EpisodeShortcutExample(
            sample: _sample,
            showEpisodes: step == 2,
            onEpisodes: () => manual(() => step = 2),
            onOpen: () => manual(() => step = 3),
            onTick: () => manual(_sample.toggleSingle),
            onSeason: (number) => manual(() => _sample.season = number),
          ),
        3 || 4 => EpisodePickerExample(
            season: _sample.season,
            range: _range,
            onInteract: takeOver,
            onSeason: (number) => manual(() {
              _sample.season = number;
              _range = null;
              step = 3;
            }),
            onPick: (number) => manual(() {
              _range = _sample.through(number);
              step = 4;
            }),
            onConfirm: () => manual(_confirm),
          ),
        _ => EpisodeResult(
            sample: _sample,
            range: _range!,
            undone: _undone,
            onUndo: () => setState(() {
              _sample.undo(_range!);
              _undone = true;
            }),
          ),
      };
}
