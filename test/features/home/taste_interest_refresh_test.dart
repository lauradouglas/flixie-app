import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/home/presentation/controllers/home_controller.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import 'package:flixie_app/features/taste/models/taste_interest_changes.dart';
import 'home_controller_test.dart'
    show SessionAuth, Data, Plans, alien, odyssey;

void main() {
  test(
      'a saved tuning session refreshes only its viewer’s recommendations and rejects old results',
      () async {
    HomeController.clearSessionSnapshotForTesting();
    final auth = SessionAuth(), service = Data(), cache = WatchRequestCache();
    final home =
        HomeController(auth: auth, watchPlans: Plans(cache), service: service);
    addTearDown(() {
      home.dispose();
      cache.dispose();
      auth.dispose();
    });
    home.start();
    for (var i = 0; i < 12; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    service.calls.clear();
    service.recommendationRequest = (id, refresh) async => [alien];
    TasteInterestChanges.instance.saved('other');
    await Future<void>.delayed(Duration.zero);
    expect(service.calls, isEmpty);
    TasteInterestChanges.instance.saved('first');
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(service.calls, ['recommendations:first:true']);
    expect(home.recommendations.value.data, [alien]);
    expect(home.trending.value.data, isNot(contains(odyssey)));
  });
}
