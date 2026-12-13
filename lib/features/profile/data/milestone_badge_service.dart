import 'package:flixie_app/core/api/api_client.dart';
import '../models/milestone_badge.dart';
import 'milestone_badge_cache.dart';

class MilestoneBadgeService {
  const MilestoneBadgeService();
  List<MilestoneBadge> _parse(dynamic json) => (json['badges'] as List)
      .map((item) => MilestoneBadge.fromJson(item as Map<String, dynamic>))
      .toList();
  Future<List<MilestoneBadge>> load(String userId) {
    final cache = MilestoneBadgeCache.instance;
    final revision = cache.revision;
    return cache.load(
        userId,
        () async => _parse(await ApiClient.get(
            '/users/${Uri.encodeComponent(userId)}/milestone-badges',
            requestScope: 'milestone-badges:$revision')));
  }

  Future<void> warm(String userId) async {
    try {
      await load(userId);
    } catch (_) {
      // Optional startup work; the profile can retry independently.
    }
  }

  Future<List<MilestoneBadge>> save(String userId, List<String> ids) async {
    final cache = MilestoneBadgeCache.instance;
    final revision = cache.revision;
    final badges = _parse(await ApiClient.put(
        '/users/${Uri.encodeComponent(userId)}/milestone-badges',
        body: {'badgeIds': ids}));
    cache.update(userId, badges, revision);
    return badges;
  }
}
