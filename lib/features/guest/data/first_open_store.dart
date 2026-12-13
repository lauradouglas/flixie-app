import 'package:shared_preferences/shared_preferences.dart';

/// Normal guest entry is recorded only after the welcome actually renders.
/// Restored members and explicit destinations can intentionally skip it.
class FirstOpenStore {
  static const welcomeSeenKey = 'guest_welcome_seen_v1';

  Future<bool> shouldShowWelcome() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(welcomeSeenKey) != true;
  }

  Future<void> markWelcomeSeen() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(welcomeSeenKey, true);
  }
}
