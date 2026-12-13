import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/pick_for_us/pick_for_us_screen.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_avatar_view.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import '../test/support/pick_fixture.dart';

void main() {
  patrolTest(
      'solo pick shows real action wording and clears queued context on unfriend',
      ($) async {
    final service = FixturePickService()
      ..pendingPick = Completer<PickForUsResponse>();
    service.pendingPick!.complete(PickForUsResponse.fromJson({
      'choices': [
        {
          'id': 348,
          'title': 'Alien',
          'runtime': 117,
          'reasonDetails': [
            {'code': 'taste_genre', 'text': 'Matches your taste for sci-fi'}
          ],
          'socialBoost': .2,
          'friendEndorsements': [
            {
              'userId': 'fictional-casey',
              'username': 'Casey',
              'action': 'recommendation',
              'profileBadges': ['FOUNDER']
            }
          ]
        },
        {
          'id': 157336,
          'title': 'Interstellar',
          'runtime': 169,
          'friendEndorsements': [
            {
              'userId': 'fictional-casey',
              'username': 'Casey',
              'action': 'favourite',
              'profileBadges': ['FOUNDER']
            }
          ]
        },
      ]
    }));
    await $.pumpWidgetAndSettle(MaterialApp(
        theme: AppTheme.darkTheme,
        home: PickForUsScreen(userId: 'fictional-viewer', service: service)));
    await $('Feel good').tap();
    await $('Continue').tap();
    await $('Find my film').tap();
    await $('Alien').waitUntilVisible();
    await $.tester.scrollUntilVisible(find.text('Casey recommends this'), 180,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Matches your taste for sci-fi'), findsOneWidget);
    expect(
        $.tester
            .widget<ProfileAvatarView>(find.byType(ProfileAvatarView))
            .profileBadges,
        ['FOUNDER']);
    EndorsementChanges.instance.friendshipChanged('fictional-viewer');
    await $.pumpAndSettle();
    expect(find.text('Casey recommends this'), findsNothing);
    expect(find.text('Interstellar'), findsNothing);
    expect($.tester.takeException(), isNull);
  });
}
