import 'package:shared_preferences/shared_preferences.dart';

import 'analytics_consent.dart';

class SharedPreferencesAnalyticsConsentStore implements AnalyticsConsentStore {
  static const key = 'analytics_consent_v3';

  @override
  Future<AnalyticsConsent> read() async {
    final preferences = await SharedPreferences.getInstance();
    // v3 adds public catalogue details to PostHog. Honour the most recent
    // refusal, but never transfer an earlier opt-in to this wider scope.
    final previous = preferences.getString('analytics_consent_v2') ??
        preferences.getString('analytics_consent_v1');
    final value = preferences.getString(key) ??
        (previous == 'declined' ? 'declined' : null);
    return switch (value) {
      'accepted' => AnalyticsConsent.accepted,
      'declined' => AnalyticsConsent.declined,
      _ => AnalyticsConsent.unknown,
    };
  }

  @override
  Future<void> write(AnalyticsConsent consent) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, consent.name);
  }
}
