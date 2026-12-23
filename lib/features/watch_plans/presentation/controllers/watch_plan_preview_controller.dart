import 'package:flutter/foundation.dart';
import 'package:flixie_app/features/social/data/watch_request_cache.dart';
import '../../models/watch_plan_preview.dart';

/// A read-only projection of the shared, account-bound compact plan cache.
class WatchPlanPreviewController extends ChangeNotifier {
  WatchPlanPreviewController(this.cache, this.viewer,
      {DateTime Function()? now,
      this.includeFinished = false,
      this.includeUnified = true})
      : now = now ?? DateTime.now {
    cache.addListener(_changed);
  }
  final WatchRequestCache cache;
  final String viewer;
  final DateTime Function() now;
  final bool includeFinished, includeUnified;
  bool _disposed = false;
  Future<void>? _pending;
  bool loading = true, failed = false;
  bool get owns => !_disposed && cache.userId == viewer;
  bool get complete =>
      owns &&
      !loading &&
      !failed &&
      cache.hasDirectSnapshot &&
      (!includeUnified || cache.hasUnifiedSnapshot) &&
      cache.hasHomeSnapshot;

  List<WatchPlanPreview> get plans {
    if (!owns) return const [];
    final time = now();
    return sortPlanPreviews(
        [
          if (includeUnified)
            for (final plan in cache.unified) unifiedPlanPreview(plan, viewer),
          for (final plan in cache.direct)
            directPlanPreview(plan, viewer, time),
          for (final entry in cache.home)
            if (entry.group.id?.isNotEmpty == true)
              groupPlanPreview(entry.request, entry.group.id!, entry.group.name,
                  viewer, time),
        ]
            .whereType<WatchPlanPreview>()
            .where((p) => includeFinished || !p.finishedForViewer),
        time);
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({bool force = false}) {
    if (!owns) return Future.value();
    if (_pending != null) return _pending!;
    return _pending = _load(force).whenComplete(() => _pending = null);
  }

  Future<void> _load(bool force) async {
    loading = true;
    failed = false;
    _changed();
    Future<void> read(Future<Object> Function() fetch) async {
      try {
        await fetch();
      } catch (_) {
        if (owns) failed = true;
      }
    }

    await Future.wait([
      read(() => cache.refreshDirect(force: force)),
      read(() => cache.refreshHome(force: force)),
      if (includeUnified) read(() => cache.refreshUnified(force: force)),
    ]);
    if (!owns) return;
    loading = false;
    _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    cache.removeListener(_changed);
    super.dispose();
  }
}
