import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../../data/unified_watch_plan_service.dart';
import '../../models/unified_watch_plan.dart';

class UnifiedWatchPlanController extends ChangeNotifier {
  UnifiedWatchPlanController(
      {required this.viewer, required this.service, this.id, this.loadActive});
  final String viewer;
  final String? id;
  final UnifiedWatchPlanService service;
  final Future<List<UnifiedWatchPlan>> Function({bool force})? loadActive;
  List<UnifiedWatchPlan> plans = const [];
  bool past = false;
  String? nextCursor;
  final _seen = <String>{};
  bool get canLoadMore => past && nextCursor != null;

  Future<void> showPast(bool value) async {
    if (value == past) return;
    past = value;
    plans = const [];
    nextCursor = null;
    await load(force: false);
  }

  Future<void> loadMore() async {
    if (!loading && canLoadMore) await _load(nextCursor);
  }

  UnifiedWatchPlan? plan;
  String? error;
  bool loading = true, busy = false, _disposed = false;
  int _generation = 0;
  bool get active => !_disposed;
  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> load({bool force = true}) => _load(null, force: force);

  Future<void> _load(String? cursor, {bool force = true}) async {
    final generation = ++_generation;
    loading = true;
    error = null;
    _notify();
    try {
      if (id != null) {
        final value = await service.plan(id!);
        if (!active || generation != _generation) return;
        plan = value;
      } else if (past) {
        final page = await service.historyPage(cursor: cursor);
        if (!active || generation != _generation) return;
        if (cursor == null) _seen.clear();
        final next = page.nextCursor;
        if (next != null && !_seen.add(next)) {
          throw StateError(
              'Couldn’t load the next page of plans. Please retry.');
        }
        final rows = {
          if (cursor != null)
            for (final p in plans) p.id: p,
          for (final p in page.plans) p.id: p,
        };
        plans = List.unmodifiable(rows.values);
        nextCursor = next;
      } else {
        final values =
            await (loadActive?.call(force: force) ?? service.plans());
        if (!active || generation != _generation) return;
        plans = List.unmodifiable(values);
      }
    } catch (e) {
      if (active && generation == _generation) {
        if (e is ApiException && [401, 403, 404].contains(e.statusCode)) {
          plans = const [];
          nextCursor = null;
          plan = null;
        }
        error = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (active && generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  Future<UnifiedWatchPlan?> run(Future<UnifiedWatchPlan> Function() write,
      {bool rethrowErrors = false}) async {
    if (!active || busy) return null;
    busy = true;
    error = null;
    _generation++;
    _notify();
    try {
      final value = await write();
      if (!active) return null;
      plan = value;
      return value;
    } catch (e) {
      if (active) {
        error = e.toString().replaceFirst('Exception: ', '');
      }
      if (rethrowErrors) rethrow;
      return null;
    } finally {
      if (active) {
        busy = false;
        _notify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    plans = const [];
    plan = null;
    super.dispose();
  }
}
