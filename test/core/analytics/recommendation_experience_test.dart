import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/core/analytics/recommendation_attribution.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/core/analytics/analytics_consent.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/features/taste/presentation/controllers/taste_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'acquisition_attribution_test.dart' show Backend, Consent;
import '../../features/taste/presentation/controllers/taste_controller_test.dart'
    show TasteFixture;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
      'friend flag follows display eligibility and survives the detail journey',
      () {
    for (final (action, hide, expected) in [
      ('rating', true, false),
      ('rating', false, true),
      ('recommendation', true, true),
      ('favourite', true, true),
      ('watched', false, false),
    ]) {
      final movie = MovieShort.fromJson({
        'id': 348,
        'title': 'Alien',
        'friendEndorsements': [
          {
            'userId': 'fictional-casey',
            'username': 'Casey',
            'action': action,
            'rating': 9
          }
        ]
      });
      final context = RecommendationAttribution.forPersonalisedMovie(movie,
          position: 1, hideFriendRatings: hide);
      expect(context.friendContextShown, expected);
      final restored = RecommendationAttribution.fromRoute(
          contentId: 348, contentType: 'movie', query: context.routeParameters);
      expect(restored.analyticsParameters, context.analyticsParameters);
      expect(restored.analyticsParameters['recommendation_experience_version'],
          'friend_context_v1');
      expect(restored.analyticsParameters['friend_context_shown'],
          expected ? 1 : 0);
      expect(restored.analyticsParameters.values, isNot(contains('Casey')));
      expect(restored.analyticsParameters.values,
          isNot(contains('fictional-casey')));
    }
    final old = RecommendationAttribution.fromRoute(
        contentId: 348,
        contentType: 'movie',
        query: {'recSource': 'just_for_you', 'recFriendContext': '1'});
    expect(old.friendContextShown, isNull);
    expect(old.analyticsParameters, isNot(contains('friend_context_shown')));
    final invalid = RecommendationAttribution.fromRoute(
        contentId: 348,
        contentType: 'movie',
        query: {
          'recExperience': 'friend_context_v1',
          'recFriendContext': 'Casey'
        });
    expect(invalid.friendContextShown, isNull);
  });

  test('taste setup emits rating and opinion only after successful persistence',
      () async {
    final backend = Backend();
    final analytics = AnalyticsController(
        backend: backend, consentStore: Consent(AnalyticsConsent.accepted));
    await analytics.initialize();
    final service = TasteFixture();
    final controller = TasteController(
        userId: 'fictional-viewer',
        isCurrent: () => true,
        service: service,
        onSaved: () {},
        analytics: analytics);
    await controller.load();
    await controller.move('rating');
    await controller.choose(controller.titles.first);
    service.fail = true;
    await expectLater(controller.rate(8, 'recommend'), throwsStateError);
    expect(backend.events, isEmpty);
    service.fail = false;
    await controller.rate(8, 'recommend');
    await Future<void>.delayed(Duration.zero);
    expect(controller.step, 'summary');
    expect(backend.events.map((e) => e.name),
        ['rating_added', 'recommendation_given']);
    expect(
        backend.events.last.properties!['recommendation_choice'], 'recommend');
    expect(backend.events.last.properties, isNot(contains('content_id')));
    controller.dispose();
    analytics.dispose();
  });
}
