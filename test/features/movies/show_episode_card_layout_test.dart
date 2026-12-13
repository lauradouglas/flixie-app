import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _overview =
    'The crew explores a distant world and follows a signal beyond the edge of '
    'their settlement. While two friends search for a safe way home, the rest of '
    'the team discovers why the earlier expedition never returned. Everyone must '
    'decide who they can trust before the next storm arrives. The final clue '
    'changes their plans and brings the whole crew together for one last attempt.';

const _episode = TvEpisode(
  id: 1,
  seasonNumber: 1,
  episodeNumber: 1,
  name: 'Alien: Earth — local layout fixture',
  overview: _overview,
  runtime: 55,
);

void main() {
  for (final config in [
    (size: const Size(320, 568), scale: 1.0, dark: true),
    (size: const Size(390, 844), scale: 1.0, dark: false),
    (size: const Size(430, 932), scale: 1.0, dark: true),
    (size: const Size(320, 568), scale: 2.0, dark: true),
    (size: const Size(844, 390), scale: 1.4, dark: false),
    (size: const Size(1024, 768), scale: 2.0, dark: false),
  ]) {
    testWidgets(
        'description uses full width below the larger action at ${config.size}, text ${config.scale}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = config.size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var toggles = 0, opens = 0;
      await tester.pumpWidget(MaterialApp(
        theme: config.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(config.scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ShowEpisodeCard(
              episode: _episode,
              isUpdating: false,
              onOpen: () => opens++,
              onToggleWatched: () => toggles++,
            ),
          ),
        ),
      ));
      final card = tester.getRect(find.byType(ShowEpisodeCard));
      final description = tester.getRect(find.text(_overview));
      final action = tester.getRect(find.byType(Checkbox));
      expect(description.left, closeTo(card.left, 0.1));
      expect(description.right, closeTo(card.right, 0.1),
          reason: 'The synopsis must extend underneath the action column');
      expect(description.top, greaterThanOrEqualTo(action.bottom));
      expect(action.width, greaterThanOrEqualTo(50));
      expect(action.height, greaterThanOrEqualTo(50));
      final paragraph =
          tester.renderObject<RenderParagraph>(find.text(_overview));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(paragraph.maxLines, isNull);
      if (config.size.width <= 430) {
        expect(paragraph.size.height, greaterThan(3 * 14 * 1.5 * config.scale));
      }
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(toggles, 1);
      expect(opens, 0, reason: 'Watching must not open episode details');
      final scroll =
          Scrollable.of(tester.element(find.text(_overview))).position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pump();
      final lastLine = paragraph
          .getBoxesForSelection(const TextSelection(
            baseOffset: _overview.length - 13,
            extentOffset: _overview.length,
          ))
          .last;
      final endOfDescription =
          paragraph.localToGlobal(lastLine.toRect().center);
      expect(endOfDescription.dy, inInclusiveRange(0, config.size.height));
      await tester.tapAt(endOfDescription);
      await tester.pump();
      expect(opens, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
