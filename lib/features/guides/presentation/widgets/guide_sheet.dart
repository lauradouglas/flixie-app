import 'dart:math' as math;
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flutter/material.dart';

import '../../models/walkthrough.dart';
import 'episode_walkthrough.dart';
import 'favourite_walkthrough.dart';
import 'services_walkthrough.dart';
import 'watch_walkthrough.dart';

/// Plain guide visits never consume an update or change signup progress.
Future<void> showGuide(BuildContext context, Walkthrough lesson,
    {GuideStart start = GuideStart.guide,
    String? announcement,
    String? owner}) {
  final guide = switch (lesson) {
    Walkthrough.episodeCatchUp =>
      EpisodeWalkthrough(start: start, announcement: announcement),
    Walkthrough.rateAndLog ||
    Walkthrough.rewatch =>
      WatchWalkthrough(guide: lesson, start: start, announcement: announcement),
    Walkthrough.addFavourite ||
    Walkthrough.rankFavourites =>
      FavouriteWalkthrough(
          guide: lesson, start: start, announcement: announcement),
    Walkthrough.services => ServicesWalkthrough(
        guide: lesson, start: start, announcement: announcement),
  };
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(
        maxWidth: 540,
        maxHeight: math.min(810, MediaQuery.sizeOf(context).height * .93)),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) =>
        owner == null ? guide : AccountPromptGuard(owner: owner, child: guide),
  );
}
