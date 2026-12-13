import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import '../../../../patrol_test/support/watch_composer_journeys.dart';

void main() {
  for (final size in [
    const Size(320, 640),
    const Size(430, 932),
    const Size(844, 390),
    const Size(1024, 1366)
  ]) {
    for (final group in [false, true]) {
      patrolWidgetTest(
          'composer ${group ? 'group' : 'friend'} reflows at $size with 2x text',
          ($) async {
        $.tester.view.physicalSize = size;
        $.tester.view.devicePixelRatio = 1;
        addTearDown($.tester.view.resetPhysicalSize);
        addTearDown($.tester.view.resetDevicePixelRatio);
        final api = NativePlanFixture();
        await openComposer($, api, group: group, scale: 2);
        expect($.tester.takeException(), isNull);
        if (!group) await chooseFriend($, 'Robin');
        await composerTap($, 'Date to decide');
        await composerTap($, 'A date');
        await composerTap($, 'Done');
        final send = group ? 'Send 3 invitations' : 'Send 1 invitation';
        await composerTap($, send);
        expect(api.creates.single['movies'], [348]);
        expect((api.creates.single['schedule'] as Map)['dateOnly'], true);
        expect(find.byType(BottomSheet), findsNothing);
        expect($.tester.takeException(), isNull);
      });
    }
  }
}
