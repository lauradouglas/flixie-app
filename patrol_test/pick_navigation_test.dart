import 'dart:io';
import 'package:patrol/patrol.dart';
import 'support/pick_navigation_journey.dart';

void main() => patrolTest(
    'Watchlist tab and contextual picker entries preserve navigation',
    ($) => pickNavigationJourney($, tapNavigation: (label) async {
          if (Platform.isIOS) {
            await $.platform.ios.tap(IOSSelector(label: label));
          } else {
            await $.platform.android
                .tap(AndroidSelector(contentDescription: label));
          }
        }, backgroundAndResume: () async {
          await $.platform.mobile.pressHome();
          await $.platform.mobile.openApp();
        }));
