import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/models/pick_for_us_result.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_result_card.dart';
import 'package:flixie_app/features/pick_for_us/widgets/pick_fine_tune_sheet.dart';

void main() {
  testWidgets(
      'viewer-labelled availability and three reasons lead; synopsis stays expandable',
      (tester) async {
    final pick = PickForUsResult.fromJson({
      'id': 1,
      'title': 'Alien',
      'runtime': 117,
      'overview': 'A crew meets a dangerous lifeform.',
      'reasonDetails': [
        {'code': 'taste_keyword', 'text': 'Your taste includes space stories'},
        {'code': 'watchlist', 'text': 'On your watchlist'},
        {'code': 'runtime', 'text': 'Within your time limit'},
        {
          'code': 'selected_genres',
          'text': 'Matches your selected sci-fi genre'
        },
      ],
      'availability': {
        'viewers': [
          {
            'userId': 'fictional-you',
            'region': 'GB',
            'check': 'checked',
            'offers': [
              {'providerName': 'Netflix', 'type': 'subscription'}
            ]
          },
          {
            'userId': 'fictional-friend',
            'region': 'US',
            'check': 'unavailable',
            'offers': []
          },
        ]
      },
    });
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: SingleChildScrollView(
                child: PickResultCard(
                    pick: pick,
                    solo: false,
                    viewerLabels: const {
              'fictional-you': 'You',
              'fictional-friend': 'Jamie'
            })))));
    expect(find.text('You · UK'), findsOneWidget);
    expect(find.text('Jamie · US'), findsOneWidget);
    expect(find.text('Availability couldn’t be checked.'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
    expect(find.text('A crew meets a dangerous lifeform.').hitTestable(),
        findsNothing);
    await tester.ensureVisible(find.text('More about this pick'));
    await tester.tap(find.text('More about this pick'));
    await tester.pumpAndSettle();
    expect(find.text('A crew meets a dangerous lifeform.'), findsOneWidget);
  });
  testWidgets('fine tune edits a draft without mutating caller selections',
      (tester) async {
    final avoid = {'horror'};
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: PickFineTuneSheet(
                avoid: avoid,
                rewatches: false,
                rentals: false,
                canRent: true))));
    await tester.tap(find.text('Graphic violence'));
    await tester.pump();
    expect(avoid, {'horror'});
    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .every((tile) => tile.value == false),
        isTrue);
    expect(avoid, {'horror'});
  });
}
