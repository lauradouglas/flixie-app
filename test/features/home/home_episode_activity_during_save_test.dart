import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_continue_watching_controller.dart';
import 'support/home_episode_fixture.dart';

void main() {
  test('another Home activity does not interrupt an in-flight catch-up range',
      () async {
    final service = HomeEpisodeServiceFixture();
    final controller = HomeContinueWatchingController(
        currentUserId: () => 'fictional-casey', service: service);
    addTearDown(controller.dispose);
    controller.sync('fictional-casey', 15621, 0);
    await Future<void>.delayed(Duration.zero);
    expect(controller.loading, false);
    final gate = Completer<void>();
    service.writeGate = gate;
    final result = controller.save(4);
    await Future<void>.delayed(Duration.zero);
    expect(service.writes, [3]);
    expect(controller.saving, true);
    controller.sync('fictional-casey', 15621, 1);
    gate.complete();
    final saved = await result;
    expect(saved?.saved, 2);
    expect(service.writes, [3, 4]);
    expect(saved?.undo.revisions.keys, [3, 4]);
    expect(controller.saving, false);
    expect(controller.loading, false);
  });
}
