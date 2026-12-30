import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/watch_composer_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import '../models/unified_watch_plan.dart';

typedef WatchPlanPage = ({List<UnifiedWatchPlan> plans, String? nextCursor});

/// Existing catalogue/people boundaries plus the versioned plan API. No second
/// app-wide cache; every mutation is bound to a server revision and actor token.
class UnifiedWatchPlanService extends WatchComposerService {
  const UnifiedWatchPlanService();
  // Reminders and group previews need every active plan, including invitations
  // and undated plans. Completed plans are requested only from the Past tab.
  Future<List<UnifiedWatchPlan>> plans() async {
    final rows = <String, UnifiedWatchPlan>{};
    final seen = <String>{};
    String? cursor;
    do {
      final page = await _page('active', cursor);
      for (final plan in page.plans) {
        rows[plan.id] = plan;
      }
      cursor = page.nextCursor;
      if (cursor != null && !seen.add(cursor)) {
        throw StateError('Couldn’t load the next page of plans. Please retry.');
      }
    } while (cursor != null);
    return rows.values.toList(growable: false);
  }

  Future<WatchPlanPage> historyPage({String? cursor}) =>
      _page('history', cursor);

  Future<WatchPlanPage> _page(String scope, String? cursor) async {
    final query = Uri(queryParameters: {
      'scope': scope,
      if (cursor != null) 'cursor': cursor
    });
    final json = await ApiClient.get('/watch-plans?${query.query}') as Map;
    if (json['scope'] != null && json['scope'] != scope) {
      throw const FormatException('Unexpected Watch Plans page.');
    }
    return (
      plans: [
        for (final raw in json['plans'] as List)
          UnifiedWatchPlan.fromJson({
            // Compact lists have no voting details. The detail screen reads
            // the full plan before a vote or edit.
            'votes': const <String, List<int>>{},
            ...Map<String, dynamic>.from(raw as Map),
          })
      ],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  Future<UnifiedWatchPlan> plan(String id) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(
          await ApiClient.get('/watch-plans/${Uri.encodeComponent(id)}')
              as Map));
  Future<UnifiedWatchPlan> create(Map<String, dynamic> draft) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/watch-plans',
          body: draft,
          logRequestBody: false) as Map));
  Future<UnifiedWatchPlan> change(
          UnifiedWatchPlan plan, Map<String, dynamic> change) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.patch(
          '/watch-plans/${Uri.encodeComponent(plan.id)}',
          body: {'revision': plan.revision, 'change': change}) as Map));
  Future<UnifiedWatchPlan> log(
          UnifiedWatchPlan plan, Map<String, dynamic> details) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/watch-plans/${Uri.encodeComponent(plan.id)}/log',
          logRequestBody: false,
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

  Future<({String token, UnifiedWatchPlan plan})> inviteLink(
      UnifiedWatchPlan plan) async {
    final raw = await ApiClient.post(
        '/watch-plans/${Uri.encodeComponent(plan.id)}/link',
        body: {'revision': plan.revision},
        logRequestBody: false) as Map;
    return (
      token: raw['token'] as String,
      plan: UnifiedWatchPlan.fromJson(
          Map<String, dynamic>.from(raw['plan'] as Map))
    );
  }

  Future<UnifiedWatchPlan> soloCopy(UnifiedWatchPlan plan, String id) async =>
      UnifiedWatchPlan.fromJson(Map<String, dynamic>.from(await ApiClient.post(
          '/watch-plans/${Uri.encodeComponent(plan.id)}/solo',
          body: {'revision': plan.revision, 'id': id}) as Map));
}
