import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:flixie_app/core/widgets/flixie_pill.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_header.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_poster_card.dart';
import 'package:flixie_app/features/movies/presentation/widgets/movie_list_detail/movie_list_visibility_sheet.dart';
import '../../../../patrol_test/support/movie_list_detail_fixture.dart';
import '../../../support/api_fixture.dart';
import 'movie_list_page_test.dart' show mount;
import 'visibility_journey.dart';

Future<void> openVisibility(WidgetTester tester) async {
  await tester.tap(find.byTooltip('List actions'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Change visibility'));
  await tester.pumpAndSettle();
}

Finder visibilitySave() => find.widgetWithText(FilledButton, 'Save');
MovieListHeader header(WidgetTester tester) =>
    tester.widget(find.byType(MovieListHeader));

void main() {
  testWidgets('owner can cancel without changing visibility', (tester) async {
    final api = MovieListDetailFixture();
    await mount(tester, api);
    await openVisibility(tester);
    expect(tester.widget<FilledButton>(visibilitySave()).onPressed, isNull);
    final selected = find.ancestor(
        of: find.text('Friends only'), matching: find.byType(FlixiePill));
    expect(tester.widget<FlixiePill>(selected).selected, isTrue);
    await tester.tap(find.text('Public'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.writes, isEmpty);
    expect(header(tester).membership!.visibility, 'FRIENDS');
  });

  for (final choice in [
    (label: 'Private', value: 'PRIVATE'),
    (label: 'Friends only', value: 'FRIENDS'),
    (label: 'Public', value: 'PUBLIC')
  ]) {
    testWidgets(
        'owner saves ${choice.label} without changing titles or members',
        (tester) async {
      final api = MovieListDetailFixture()
        ..visibility = choice.value == 'FRIENDS' ? 'PRIVATE' : 'FRIENDS';
      await mount(tester, api);
      final original = header(tester).membership!;
      final itemReads =
          api.calls.where((call) => call.endsWith('/items')).length;
      await openVisibility(tester);
      await tester.tap(find.text(choice.label));
      await tester.pumpAndSettle();
      await tester.tap(visibilitySave());
      await tester.pumpAndSettle();
      expect(api.writes, ['PATCH /users/me/lists/fixture-list/visibility']);
      expect(api.visibilityWrites, [
        {'visibility': choice.value}
      ]);
      expect(header(tester).membership!.visibility, choice.value);
      expect(header(tester).membership!.members, same(original.members));
      expect(find.byType(MovieListPosterCard), findsNWidgets(3));
      expect(api.calls.where((call) => call.endsWith('/items')),
          hasLength(itemReads));
      expect(find.byType(MovieListVisibilitySheet), findsNothing);
      expect(api.unexpected, isEmpty);
    });
  }

  testWidgets('failed save keeps the selected draft for retry', (tester) async {
    final api = MovieListDetailFixture()..failWrite = true;
    await mount(tester, api);
    await openVisibility(tester);
    await tester.tap(find.text('Private'));
    await tester.pumpAndSettle();
    await tester.tap(visibilitySave());
    await tester.pumpAndSettle();
    expect(find.textContaining('Couldn’t update visibility.'), findsOneWidget);
    expect(header(tester).membership!.visibility, 'FRIENDS');
    api.failWrite = false;
    await tester.tap(visibilitySave());
    await tester.pumpAndSettle();
    expect(header(tester).membership!.visibility, 'PRIVATE');
    expect(api.visibilityWrites, [
      {'visibility': 'PRIVATE'}
    ]);
  });

  testWidgets(
      'busy save blocks duplicate taps and account switch closes its sheet',
      (tester) async {
    final api = MovieListDetailFixture();
    final gate = Completer<void>();
    var writes = 0;
    final auth = ListDetailAuth();
    final router = movieListFixtureRouter();
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    useApiFixture(MockClient((request) async {
      if (request.method == 'PATCH') {
        writes++;
        await gate.future;
      }
      return api.handle(request);
    }));
    await tester.pumpWidget(movieListFixtureApp(auth, router));
    await tester.pumpAndSettle();
    await openVisibility(tester);
    await tester.tap(find.text('Public'));
    await tester.pumpAndSettle();
    await tester.tap(visibilitySave());
    await tester.tap(visibilitySave());
    await tester.pumpAndSettle();
    expect(writes, 1);
    expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
            .onPressed,
        isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MovieListVisibilitySheet), findsOneWidget);
    auth.switchViewer('list-friend');
    api.owner = false;
    await tester.pumpAndSettle();
    expect(find.byType(MovieListVisibilitySheet), findsNothing);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('List visibility updated'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('collaborator cannot change visibility through route edit hints',
      (tester) async {
    final api = MovieListDetailFixture()..owner = false;
    await mount(tester, api, canEdit: true);
    await tester.tap(find.byTooltip('List actions'));
    await tester.pumpAndSettle();
    expect(find.text('Change visibility'), findsNothing);
    expect(api.writes, isEmpty);
  });

  testWidgets('returning to the overview refreshes its privacy badge',
      movieListVisibilityJourney);
}
