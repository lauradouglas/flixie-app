import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/watch_composer_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../models/unified_watch_plan.dart';

/// Existing catalogue/people boundaries plus the versioned plan API. No second
/// app-wide cache; every mutation is bound to a server revision and actor token.
class UnifiedWatchPlanService extends WatchComposerService {
  const UnifiedWatchPlanService();
  Future<List<UnifiedWatchPlan>> plans() async {
    final plans = <String, UnifiedWatchPlan>{};
    final cursors = <String>{};
    String? cursor;
    do {
      final json = await ApiClient.get(
              '/watch-plans${cursor == null ? '' : '?cursor=${Uri.encodeQueryComponent(cursor)}'}')
          as Map;
      for (final raw in json['plans'] as List) {
        final plan =
            UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(raw as Map));
        plans[plan.id] = plan;
      }
      cursor = json['nextCursor'] as String?;
      if (cursor != null && !cursors.add(cursor)) {
        throw StateError('Couldn’t load the next page of plans. Please retry.');
      }
    } while (cursor != null);
    return plans.values.toList();
  }

  Future<UnifiedWatchPlan> plan(String id) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(
          await ApiClient.get('/watch-plans/${Uri.encodeComponent(id)}')
              as Map));
  Future<UnifiedWatchPlan> create(Map<String, dynamic> draft) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(
          await ApiClient.post('/watch-plans', body: draft) as Map));
  Future<UnifiedWatchPlan> change(
          UnifiedWatchPlan plan, Map<String, dynamic> change) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.patch(
          '/watch-plans/${Uri.encodeComponent(plan.id)}',
          body: {'revision': plan.revision, 'change': change}) as Map));
  Future<UnifiedWatchPlan> log(
          UnifiedWatchPlan plan, Map<String, dynamic> details) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/watch-plans/${Uri.encodeComponent(plan.id)}/log',
          body: {
            'revision': plan.revision,
            'movieId': plan.selectedMovieId,
            ...details
          }) as Map));
  Future<MovieWatchEntry?> ownWatch(
      UnifiedWatchPlan plan, String viewer) async {
    final entryId = plan.person(viewer)?.watchEntryId;
    final movieId = plan.selectedMovieId;
    if (entryId == null || movieId == null) return null;
    final watches = await UserService.getMovieWatchHistory(viewer, movieId);
    return watches
        .where((watch) => watch.id == entryId && watch.userId == viewer)
        .firstOrNull;
  }

  Future<UnifiedWatchPlan> soloCopy(UnifiedWatchPlan plan, String id) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/watch-plans/${Uri.encodeComponent(plan.id)}/solo',
          body: {'revision': plan.revision, 'id': id}) as Map));
}
