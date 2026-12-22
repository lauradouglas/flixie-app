import 'package:flixie_app/core/api/api_client.dart';
import '../models/curated_list.dart';

class CuratedListsService {
  const CuratedListsService();
  Future<List<CuratedList>> lists({bool homepage = false, int page = 1}) async {
    final data = await ApiClient.get('/curated-lists',
        authenticated: false,
        queryParams: {
          'page': '$page',
          if (homepage) ...{'homepage': 'true', 'companion': 'true'}
        });
    final items = (data['items'] as List)
        .whereType<Map>()
        .map((row) => CuratedList.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    if (homepage && data['companionChecked'] != true) {
      // One fallback page on servers that predate Home companions.
      final now = DateTime.now();
      final promoted = items
          .where((item) => item.endsAt == null || now.isBefore(item.endsAt!))
          .take(2)
          .toList();
      if (promoted.length == 1 && promoted.single.openAt(now)) {
        try {
          final archive = await lists();
          final ended = archive
              .where(
                  (item) => item.endsAt != null && !now.isBefore(item.endsAt!))
              .firstOrNull;
          if (ended != null && ended.id != promoted.single.id) {
            promoted.add(ended);
          }
        } catch (_) {/* The promotion is still useful. */}
      }
      return promoted;
    }
    return items;
  }

  Future<Map<String, CuratedProgress>> homeProgress(
      List<CuratedList> items) async {
    if (items.isEmpty) return {};
    if (items.length == 1) {
      return {items.single.id: await progress(items.single.id)};
    }
    final data = await ApiClient.get('/users/me/flixie-lists/home-progress',
        queryParams: {'ids': items.map((item) => item.id).join(',')});
    return {
      for (final row in (data['items'] as List).whereType<Map>())
        if (row['progress'] is Map)
          row['id'] as String: CuratedProgress.fromJson(
              Map<String, dynamic>.from(row['progress'] as Map))
    };
  }

  Future<CuratedList> detail(String id) async =>
      CuratedList.fromJson(Map<String, dynamic>.from(
          await ApiClient.get('/curated-lists/$id', authenticated: false)));
  Future<CuratedProgress> progress(String id) async =>
      CuratedProgress.fromJson(Map<String, dynamic>.from(
          await ApiClient.get('/users/me/flixie-lists/$id/progress')));
  Future<void> join(String id) async {
    await ApiClient.post('/users/me/flixie-lists/$id/join', body: {});
  }

  Future<CuratedProgress> reconcile(String id) async =>
      CuratedProgress.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/users/me/flixie-lists/$id/refresh-progress',
          body: {})));
}
