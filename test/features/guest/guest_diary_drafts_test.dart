import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guest/models/guest_diary_draft.dart';
import 'package:flixie_app/features/guest/presentation/widgets/guest_diary_drafts.dart';

void main() {
  testWidgets('empty diary starts film discovery', (tester) async {
    var searches = 0;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SingleChildScrollView(
                child: GuestDiaryDrafts(
                    drafts: const [],
                    onOpen: (_) {},
                    onFindFilm: () => searches++)))));
    expect(find.text('Every film has a story.'), findsOneWidget);
    expect(find.text('Your drafts'), findsNothing);
    await tester.tap(find.text('Find a film to log'));
    expect(searches, 1);
  });

  testWidgets(
      'draft cards continue the exact entry and fit small large-text screens',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const draft = GuestDiaryDraft(
        id: 'alien',
        movieId: 348,
        title: 'Alien',
        rating: 9,
        date: '2026-10-25',
        note: 'That final scene.');
    GuestDiaryDraft? opened;
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: Scaffold(
            body: SingleChildScrollView(
                child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: GuestDiaryDrafts(
                        drafts: const [draft],
                        onOpen: (value) => opened = value,
                        onFindFilm: () {}))))));
    expect(find.text('25 October 2026'), findsOneWidget);
    expect(find.text('9/10'), findsOneWidget);
    await tester.ensureVisible(find.text('Continue entry'));
    await tester.tap(find.text('Continue entry'));
    expect(opened, same(draft));
    expect(tester.takeException(), isNull);
  });
}
