import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/watch_plans/presentation/widgets/friend_plan/friend_plan_recap.dart';
import 'package:flixie_app/models/watch_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> confirmation({String? note, bool review = true}) => {
      'id': 'fixture-confirmation',
      'userId': 'fixture-viewer',
      'watched': true,
      'rating': 7,
      'recommended': true,
      'watchEntryId': 'fixture-watch',
      'reviewText': 'A haunting fairytale.',
      'watchEntry': {
        'notes': note,
        'reviews': [
          if (review)
            {
              'title': 'A haunting fairytale',
              'body': 'A haunting fairytale.',
              'containsSpoilers': true
            }
        ]
      }
    };

void main() {
  test('published review never becomes a diary note through legacy reviewText',
      () {
    final result = WatchConfirmation.fromJson(confirmation());
    expect(result.reviewBody, 'A haunting fairytale.');
    expect(result.reviewContainsSpoilers, isTrue);
    expect(result.watchComment, isNull);
    expect(
        WatchConfirmation.fromJson(confirmation(note: 'Cinema with a friend'))
            .watchComment,
        'Cinema with a friend');
    expect(
        WatchConfirmation.fromJson({
          'id': 'old',
          'userId': 'fixture-viewer',
          'watched': true,
          'reviewText': 'A legacy diary note'
        }).watchComment,
        'A legacy diary note');
  });

  for (final spec in [
    (320.0, 2.0),
    (390.0, 1.0),
    (844.0, 1.3),
    (1024.0, 1.0)
  ]) {
    testWidgets(
        'review recap is separate from notes and edit opens the review at $spec',
        (tester) async {
      tester.view.physicalSize = Size(spec.$1, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var edits = 0;
      Future<void> show(String? note) => tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(spec.$2)),
              child: Scaffold(
                  body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: FriendPlanRecap(
                        request: WatchRequest.fromJson({
                          'id': 'fixture-plan',
                          'requesterId': 'fixture-viewer',
                          'recipientId': 'fixture-friend',
                          'status': 'ACCEPTED',
                          'type': 'MOVIE_WATCH_REQUEST',
                          'movieId': 1417,
                          'watchConfirmations': [confirmation(note: note)]
                        }),
                        title: 'Pan’s Labyrinth',
                        myUserId: 'fixture-viewer',
                        onConfirmWatched: () {},
                        onNewPlan: () {},
                        onReview: () => edits++,
                      ))))));
      await show(null);
      expect(find.text('Your review'), findsOneWidget);
      expect(find.text('Your diary note'), findsNothing);
      await tester.ensureVisible(find.text('Edit review'));
      await tester.tap(find.text('Edit review'));
      expect(edits, 1);
      await show('Cinema with a friend');
      expect(find.text('Your review'), findsOneWidget);
      expect(find.text('Your diary note'), findsOneWidget);
      expect(find.text('Cinema with a friend'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
