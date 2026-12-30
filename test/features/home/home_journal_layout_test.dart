import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/curated_lists/models/curated_list.dart';
import 'package:flixie_app/features/curated_lists/presentation/widgets/curated_list_home_preview.dart';
import 'package:flixie_app/features/curated_lists/presentation/widgets/curated_list_views.dart';
import 'package:flixie_app/features/home/presentation/widgets/find_tonights_film_section.dart';
import 'package:flixie_app/features/home/presentation/widgets/home_for_you_carousel.dart';
import 'package:flixie_app/models/movie_short.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(402, 874),
    const Size(874, 402),
    const Size(834, 1194),
  ]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('Journal preserves artwork and usable actions $size/$scale',
          (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final actions = <String>[];
        await t.pumpWidget(MaterialApp(
            theme: AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: Column(children: [
              Padding(
                  padding: const EdgeInsets.all(16),
                  child: HomeForYouCard(
                      movie: const MovieShort(
                          id: 1,
                          name: 'The Hunger Games: Sunrise on the Reaping',
                          recommendationReasons: [
                            'Because you enjoy character-led adventures',
                            'A second supplied recommendation reason'
                          ]),
                      // Deliberately non-portrait art proves contain fitting.
                      posterImage:
                          const AssetImage('assets/splash/pip/wordmark.png'),
                      onSave: () => actions.add('save'),
                      onSeen: () => actions.add('seen'),
                      onNotInterested: () => actions.add('hide'),
                      onOpen: () => actions.add('open'))),
              HomePickActions(
                  onPickForMe: () => actions.add('pick'),
                  onPickTogether: () => actions.add('together')),
              HomeDiaryAction(onDiary: () => actions.add('diary')),
              Padding(
                  padding: const EdgeInsets.all(16),
                  child: CuratedListHomePreview(
                      list: const CuratedList(
                          id: 'journal-test',
                          title: 'Did someone say Christmas?',
                          filmCount: 31,
                          completionTarget: 5,
                          films: [
                            CuratedFilm(id: 1, title: 'Elf'),
                            CuratedFilm(id: 2, title: 'Home Alone'),
                            CuratedFilm(id: 3, title: 'The Holiday'),
                            CuratedFilm(id: 4, title: 'Klaus'),
                          ]),
                      onTap: () => actions.add('challenge'))),
            ])))));
        await t.pumpAndSettle();
        final feature = find.byType(HomeForYouCard);
        final poster =
            find.descendant(of: feature, matching: find.byType(AspectRatio));
        expect(t.getSize(poster).aspectRatio, closeTo(2 / 3, .001));
        final image = find.descendant(of: poster, matching: find.byType(Image));
        expect(t.widget<Image>(image).fit, BoxFit.contain);
        final title = find.text('The Hunger Games: Sunrise on the Reaping');
        expect(t.widget<Text>(title).maxLines, isNull);
        if (scale == 1 && size.width >= 393 && size.width <= 402) {
          expect(t.getRect(title).left - t.getRect(poster).right,
              greaterThanOrEqualTo(16));
          expect(t.getSize(title).width, greaterThanOrEqualTo(160));
        }
        final films = find.byType(CuratedPoster);
        expect(films, findsNWidgets(4));
        for (final element in films.evaluate()) {
          expect(t.getSize(find.byWidget(element.widget)).aspectRatio,
              closeTo(2 / 3, .001));
        }
        expect(find.text('Watch & rate 5 films'), findsOneWidget);
        for (final (key, action) in [
          ('home-pick-save-1', 'save'),
          ('home-pick-seen-1', 'seen'),
          ('home-pick-hide-1', 'hide'),
          ('home-pick-details-1', 'open'),
        ]) {
          final control = find.byKey(ValueKey(key));
          await t.ensureVisible(control);
          await t.pumpAndSettle();
          expect(t.getSize(control).height, greaterThanOrEqualTo(44));
          await t.tap(control);
          expect(actions.last, action);
        }
        for (final (label, action) in [
          ('Pick for me', 'pick'),
          ('Pick together', 'together'),
          ('Diary', 'diary'),
          ('View list', 'challenge'),
        ]) {
          final control = label == 'Diary' && scale == 2
              ? find.byTooltip('Diary')
              : find.text(label);
          await t.ensureVisible(control);
          await t.pumpAndSettle();
          await t.tap(control);
          expect(actions.last, action);
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
