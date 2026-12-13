import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/core/widgets/flixie_page.dart';
import '../../../patrol_test/support/watch_plan_fixture.dart';
import '../../support/api_fixture.dart';
import '../social/watch_requests/watch_requests_controller_test.dart'
    show PlansAuth;
import '../social/watch_requests/watch_requests_page_test.dart' show mount;

void main() {
  for (final shared in [false, true]) {
    for (final (size, scale) in [
      (const Size(390, 844), 1.0),
      (const Size(320, 740), 2.0),
      (const Size(844, 390), 1.0),
      (const Size(834, 1194), 1.0),
    ]) {
      testWidgets(
          'focused plan backdrop reaches behind the header: shared $shared / $size / $scale',
          (t) async {
        SharedPreferences.setMockInitialValues({});
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final api = WatchPlanFixture(status: 'ACCEPTED');
        if (shared) {
          api.plan['participants'] = [
            {
              'user': {'id': 'robin', 'username': 'Robin'},
              'response': 'ACCEPTED'
            },
          ];
          api.plan['watchConfirmations'] = [
            {
              'id': 'mine',
              'userId': 'store-viewer',
              'watched': true,
              'rating': 9
            },
          ];
        }
        useApiFixture(api.client);
        await mount(t, PlansAuth(), focused: true);
        final page =
            t.widget<FlixiePageScaffold>(find.byType(FlixiePageScaffold));
        expect(page.extendBodyBehindAppBar, isTrue);
        final bar = t.widget<FlixieTitleAppBar>(find.byType(FlixieTitleAppBar));
        expect(bar.backgroundColor, Colors.transparent);
        final backdrop =
            find.byKey(const ValueKey('watch-plan-backdrop-header'));
        expect(t.getTopLeft(backdrop).dy,
            closeTo(t.getTopLeft(find.byType(Scaffold).first).dy, .1));
        expect(api.writes, isEmpty);
        expect(t.takeException(), isNull);
      });
    }
  }
}
