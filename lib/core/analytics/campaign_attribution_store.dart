import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'acquisition_attribution.dart';

/// Stores only approved campaign labels after analytics consent, for 30 days.
class CampaignAttributionStore {
  static const key = 'analytics_campaign_v1';
  Future<Map<String, Object>?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final time = DateTime.parse(data['captured_at'] as String);
      final age = DateTime.now().toUtc().difference(time);
      if (age.isNegative || age > const Duration(days: 30)) {
        await prefs.remove(key);
        return null;
      }
      return AcquisitionAttribution.campaign(Uri(path: '/', queryParameters: {
        for (final name in [
          'utm_source',
          'utm_medium',
          'utm_campaign',
          'utm_content'
        ])
          if (data[name] is String) name: data[name] as String,
      }));
    } catch (_) {
      await prefs.remove(key);
      return null;
    }
  }

  Future<void> write(Map<String, Object>? campaign) async {
    final prefs = await SharedPreferences.getInstance();
    if (campaign == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(
          key,
          jsonEncode({
            ...campaign,
            'captured_at': DateTime.now().toUtc().toIso8601String(),
          }));
    }
  }
}
