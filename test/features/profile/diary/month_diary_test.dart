import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/models/diary_episode.dart';
import 'package:flixie_app/features/profile/presentation/diary/month_diary.dart';
import 'package:flixie_app/features/profile/presentation/diary/diary_selection.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_cover.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'diary_test.dart' show watch;

void main() {
  test(
      'only an active visible first favourite or creator cover supplies the header',
      () {
    final films = [
      for (int rank in [3, 1, 2])
        FavoriteMovie(
            id: 'f$rank',
            userId: 'viewer',
            movieId: rank,
            rank: rank,
            removed: rank == 1,
            movie: {'backdropUrl': '/wide$rank.jpg'})
    ];
    expect(profileCover(films), endsWith('/wide2.jpg'));
    expect(profileCover(films, creator: 'https://example.org/creator.jpg'),
        endsWith('creator.jpg'));
    expect(profileCover(films, visible: false), isNull);
    expect(
        profileCover([
          const FavoriteMovie(
              id: 'f',
              userId: 'viewer',
              movieId: 348,
              movie: {'posterPath': '/poster.jpg'})
        ]),
        isNull);
  });
  for (final width in [320.0, 390.0, 940.0]) {
    testWidgets(
        'month jump, episode counts, date selection and search at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey<MonthDiaryState>();
      String? edited;
      DateTime? logged;
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
              body: ListView(children: [
            MonthDiary(
                key: key,
                selection: DiarySelection([
                  watch('march', '2025-03-16T12:00:00'),
                  watch('may', '2026-05-10T12:00:00', movie: 99)
                ]),
                episodes: [
                  DiaryEpisode(
                      showId: 25,
                      title: 'Severance',
                      label: 'S1 E2',
                      date: DateTime(2025, 3, 16))
                ],
                today: DateTime(2026, 5, 11),
                onEdit: (v) => edited = v.id,
                onLog: (day) => logged = day,
                onWeek: () {})
          ]))));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pumpAndSettle();
        await tester.tap(f.first);
        await tester.pumpAndSettle();
      }

      await tap(find.text('May 2026'));
      await tap(find.byTooltip('Previous year'));
      await tap(find.text('Mar'));
      expect(find.text('March 2025'), findsOneWidget);
      expect(find.textContaining('1 film · 1 episode'), findsOneWidget);
      if (width < 800) await tap(find.text('Calendar'));
      await tap(find.byKey(
          ValueKey('calendar-${DateTime(2025, 3, 16).toIso8601String()}')));
      expect(find.text('S1 E2'), findsOneWidget);
      key.currentState!.log();
      expect(logged, DateTime(2025, 3, 16));
      await tap(find.text('Alien'));
      expect(edited, 'march');
      key.currentState!.toggleSearch();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Interstellar');
      await tester.pumpAndSettle();
      expect(find.text('Alien'), findsNothing);
      expect(find.text('Interstellar'), findsNWidgets(2));
      await tester.enterText(find.byType(TextField), 'lovely');
      await tester.pumpAndSettle();
      expect(find.text('Alien'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
