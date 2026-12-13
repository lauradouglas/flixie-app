import 'package:flixie_app/features/settings/data/episode_spoiler_preference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('episode details start visible when no hide choice was saved', () async {
    SharedPreferences.setMockInitialValues({});
    final preference = EpisodeSpoilerPreference();
    addTearDown(preference.dispose);
    expect(preference.hide, isFalse);
    await preference.load();
    expect(preference.hide, isFalse);
    expect(preference.loaded, isTrue);
    expect(
        (await SharedPreferences.getInstance())
            .containsKey(EpisodeSpoilerPreference.storageKey),
        isFalse);
  });

  for (final hidden in [true, false]) {
    test('an explicit saved hide choice of $hidden is preserved', () async {
      SharedPreferences.setMockInitialValues(
          {EpisodeSpoilerPreference.storageKey: hidden});
      final preference = EpisodeSpoilerPreference();
      addTearDown(preference.dispose);
      await preference.load();
      expect(preference.hide, hidden);
    });
  }

  test('hiding and showing details persists across preference instances',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preference = EpisodeSpoilerPreference();
    final restored = EpisodeSpoilerPreference();
    addTearDown(preference.dispose);
    addTearDown(restored.dispose);
    await preference.setHidden(true);
    await restored.load();
    expect(restored.hide, isTrue);
    await restored.setHidden(false);
    final shown = EpisodeSpoilerPreference();
    addTearDown(shown.dispose);
    await shown.load();
    expect(shown.hide, isFalse);
  });
}
