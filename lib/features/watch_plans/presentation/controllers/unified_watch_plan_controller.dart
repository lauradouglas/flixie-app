import 'package:flutter/foundation.dart';
import '../../data/unified_watch_plan_service.dart';
import '../../models/unified_watch_plan.dart';

class UnifiedWatchPlanController extends ChangeNotifier {
  UnifiedWatchPlanController(
      {required this.viewer, required this.service, this.id});
  final String viewer;
  final String? id;
  final UnifiedWatchPlanService service;
  List<UnifiedWatchPlan> plans = const [];
  UnifiedWatchPlan? plan;
  String? error;
  bool loading = true, busy = false, _disposed = false;
  int _generation = 0;
  bool get active => !_disposed;
  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> load() async {
    final generation = ++_generation;
    loading = true;
    error = null;
    _notify();
    try {
      if (id != null) {
        final value = await service.plan(id!);
        if (!active || generation != _generation) return;
        plan = value;
      } else {
        final values = await service.plans();
        if (!active || generation != _generation) return;
        plans = List.unmodifiable(values);
      }
    } catch (e) {
      if (active && generation == _generation) {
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
