import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/models/person.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/features/movies/presentation/person_filmography_selection.dart';
import 'package:flixie_app/features/movies/presentation/controllers/person_detail_controller.dart';
import 'package:flixie_app/features/movies/presentation/widgets/person_detail/person_previously_watched.dart';
import '../../../patrol_test/support/person_detail_fixture.dart';
import '../../support/api_fixture.dart';

class HistoryAuth extends PersonFixtureAuth {
  User current = personFixtureViewer('person-viewer').copyWith(watchedShows: [
    {'showId': 1, 'removed': false},
  ]);
  @override
  User get dbUser => current;
  @override
  void switchViewer(String id) {
    current = User.fromJson({
      'id': id,
      'username': id,
      'email': '',
      'watchedMovies': [],
      'watchedShows': []
    });
    notifyListeners();
  }
}

void main() {
  final credits = mergePersonCredits(
      PersonCredits.fromJson(personFixtureCredits(count: 4)));
  test(
      'recognition matches cast only, keeps media IDs separate and excludes removed history',
      () {
    final movieOnly = PersonLibraryStatus(watched: [1, 3]);
    expect(
        selectPreviouslyWatchedCast(credits, movieOnly)
            .map((c) => '${c.type}:${c.id}'),
        ['movie:1', 'movie:3']);
    final showOnly = PersonLibraryStatus(watchedShows: [1]);
    expect(selectPreviouslyWatchedCast(credits, showOnly).single.type, 'tv');
    final library = PersonLibraryStatus.fromUser(User.fromJson({
      'id': 'one',
      'watchedMovies': [
        {'movieId': 1, 'removed': true},
        {'movieId': 3}
      ],
      'watchedShows': [
        {'showId': 1, 'removed': true},
        {'showId': 2, 'watched': false}
      ],
    }));
    expect(selectPreviouslyWatchedCast(credits, library).map((c) => c.title),
        ['Obsession']);
    const crew = PersonFilmCredit(
        id: 99,
        title: 'Crew only',
        type: 'movie',
        posterPath: null,
        releaseDate: null,
        voteAverage: 0,
        voteCount: 0,
        popularity: 1000,
        roles: [],
        isCast: false,
        jobs: ['Director']);
    expect(
        selectPreviouslyWatchedCast([crew], PersonLibraryStatus(watched: [99])),
        isEmpty);
  });

  test(
      'controller hides recognition without loaded history and clears it on logout',
      () {
    final controller = PersonDetailController(
        personId: '42', viewer: personFixtureViewer('one'));
    addTearDown(controller.dispose);
    controller.selectViewer(User.fromJson({'id': 'two'}));
    expect(controller.previouslyWatched, isEmpty);
    controller.selectViewer(null);
    expect(controller.previouslyWatched, isEmpty);
  });

  testWidgets(
      'real person page opens matching film/show and drops personal matches on account change',
      (tester) async {
    final fixture = PersonDetailFixture()..photos = false;
    useApiFixture(fixture.client);
    final auth = HistoryAuth();
    final router = personFixtureRouter();
    await tester.pumpWidget(personFixtureApp(auth, router));
    await tester.pumpAndSettle();
    final section = find.byType(PersonPreviouslyWatched);
    expect(section, findsOneWidget);
    Future<void> open(String title, String route) async {
      final target = find.descendant(of: section, matching: find.text(title));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(find.text(route), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }

    await open('Alien', 'movies 1 person_credits');
    await open('Alien: Earth', 'shows 1 person_credits');
    auth.switchViewer('person-other');
    await tester.pumpAndSettle();
    expect(section, findsNothing);
    expect(fixture.calls.where((c) => c.startsWith('GET')).length, 3);
    expect(fixture.unexpected, isEmpty);
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    router.dispose();
  });

  testWidgets(
      'See all preserves navigation and hides old account history while open',
      (tester) async {
    final fixture = PersonDetailFixture()..photos = false;
    useApiFixture(fixture.client);
    final auth = HistoryAuth();
    auth.current = auth.current.copyWith(
        watchedMovies: User.fromJson({
      'watchedMovies': [
        for (var id = 1; id <= 4; id++)
          {'movieId': id, 'userId': 'person-viewer'},
      ]
    }).watchedMovies);
    final router = personFixtureRouter();
    await tester.pumpWidget(personFixtureApp(auth, router));
    await tester.pumpAndSettle();
    final more = find.text('See all (5)');
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('Spider-Man'), findsWidgets);
    auth.switchViewer('person-other');
    await tester.pumpAndSettle();
    expect(find.text('Account changed'), findsOneWidget);
    expect(find.text('Spider-Man').hitTestable(), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonPreviouslyWatched), findsNothing);
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    router.dispose();
  });

  testWidgets(
      'recognition sheet fits a short list, closes, and opens a title after dismissing',
      (tester) async {
    final fixture = PersonDetailFixture()..photos = false;
    useApiFixture(fixture.client);
    final auth = HistoryAuth();
    auth.current = auth.current.copyWith(
        watchedMovies: User.fromJson({
      'watchedMovies': [
        for (var id = 1; id <= 4; id++) {'movieId': id}
      ]
    }).watchedMovies);
    final router = personFixtureRouter();
    await tester.pumpWidget(personFixtureApp(auth, router));
    await tester.pumpAndSettle();
    Future<void> show() async {
      await tester.ensureVisible(find.text('See all (5)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('See all (5)'));
      await tester.pumpAndSettle();
    }

    await show();
    expect(find.text('Oh, that’s where!'), findsOneWidget);
    expect(find.text('You’ve watched Casey Fixture 42 in 4 films and 1 show.'),
        findsOneWidget);
    await tester.tap(find.byTooltip('Close watched titles'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonRecognitionSheet), findsNothing);
    await show();
    final title = find.descendant(
        of: find.byType(PersonRecognitionSheet), matching: find.text('Alien'));
    await tester.ensureVisible(title);
    await tester.pumpAndSettle();
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.byType(PersonRecognitionSheet), findsNothing);
    expect(find.text('movies 1 person_credits'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    auth.dispose();
    router.dispose();
  });

  testWidgets('four-title sheet is content-sized rather than fixed-height',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        useRootNavigator: true,
                        useSafeArea: true,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (_) => PersonRecognitionSheet(
                            credits: credits.where((c) => c.isMovie).toList(),
                            personName: 'Casey Fixture',
                            onClose: () {},
                            onOpen: (_, __) {})),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
        tester.getSize(find.byType(BottomSheet)).height, lessThan(932 * .75));
    expect(
        find.text('You’ve watched Casey Fixture in 4 films.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('recognition sheet scrolls to last title at $size and 2x text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var opened = '';
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          useRootNavigator: true,
                          useSafeArea: true,
                          isScrollControlled: true,
                          builder: (_) => PersonRecognitionSheet(
                              personName:
                                  'A long actor name for a narrow viewport',
                              credits: credits,
                              onClose: () {},
                              onOpen: (id, type) {
                                opened = '$type:$id';
                              })),
                      child: const Text('Open'))))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final target = find.descendant(
          of: find.byType(PersonRecognitionSheet),
          matching: find.text('Alien: Earth'));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(opened, 'tv:1');
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(320, 568),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    testWidgets('recognition wraps on $size at 2x text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: PersonPreviouslyWatched(
                          credits: selectPreviouslyWatchedCast(
                              credits,
                              PersonLibraryStatus(
                                  watched: [1, 3], watchedShows: [1])),
                          onOpen: (_, __) {}))))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Alien: Earth'), findsOneWidget);
    });
  }
}
