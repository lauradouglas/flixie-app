import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/models/continue_watching_show.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_store.dart';
import '../../data/home_continue_watching_data_service.dart';
import '../../models/home_episode_progress.dart';
import '../../../movies/data/episode_batch_service.dart';

class HomeContinueWatchingController extends ChangeNotifier {
  HomeContinueWatchingController({
    required this.currentUserId,
    this.service = const HomeContinueWatchingDataService(),
  });
  final String? Function() currentUserId;
  final HomeContinueWatchingDataService service;
  HomeEpisodeSnapshot? snapshot;
  bool loading = false, saving = false;
  String? error;
  String? _owner;
  int? _showId;
  int _activity = -1, _generation = 0;
  bool _disposed = false;
  ContinueWatchingShow? _summary;
  String? _summaryKey;

  ContinueWatchingQuickProgress? get quickProgress => _summary?.quickProgress;
  bool get cached => _summary?.isCached == true;
  bool get supportsQuickActions =>
      !cached &&
      (snapshot != null
          ? snapshot!.supportsQuickActions
          : quickProgress?.supportsQuickActions == true &&
              quickProgress!.released());

  void sync(String? owner, int showId, int activity,
      {ContinueWatchingShow? summary}) {
    final quick = summary?.quickProgress;
    final summaryKey = summary == null
        ? null
        : '${summary.isCached}:${quick?.toJson()}:${summary.watchedEpisodes}';
    if (_owner == owner &&
        _showId == showId &&
        _activity == activity &&
        _summaryKey == summaryKey) {
      return;
    }
    final same = _owner == owner && _showId == showId;
    if (same && saving) {
      // Another Home card can finish while this range is being saved. Its
      // activity notification must not cancel acknowledged writes or leave this
      // card busy forever. Account/show changes still invalidate immediately.
      _activity = activity;
      return;
    }
    _generation++;
    service.invalidate();
    _owner = owner;
    _showId = showId;
    _activity = activity;
    snapshot = null;
    saving = false;
    _summary = summary;
    _summaryKey = summaryKey;
    error = null;
    // A saved copy is presentation only. A fresh compact summary already has
    // everything needed to show the card; fetch the catalogue on interaction.
    loading = owner != null && !cached && quick == null;
    final generation = _generation;
    if (loading) {
      scheduleMicrotask(() {
        if (_current(generation)) unawaited(refresh());
      });
    }
  }

  bool _current(int generation) =>
      !_disposed &&
      generation == _generation &&
      _owner != null &&
      currentUserId() == _owner;

  Future<void> refresh() async {
    if (_disposed || _owner == null || saving || cached) return;
    final generation = _generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await service
          .load(_owner!, _showId!)
          .timeout(const Duration(seconds: 12));
      if (_current(generation) && result.show.id == _showId) {
        snapshot = result;
      }
    } catch (_) {
      if (_current(generation)) error = 'Episode details couldn’t load.';
    } finally {
      if (_current(generation)) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> ensureDetails() async {
    if (cached || saving || loading || !_current(_generation)) return false;
    final generation = _generation;
    if (snapshot == null) await refresh();
    return _current(generation) && snapshot?.supportsQuickActions == true;
  }

  Future<HomeEpisodeSaveResult?> save(int endpoint,
      {DateTime? watchedAt}) async {
    if (saving || loading || !supportsQuickActions || !_current(_generation)) {
      return null;
    }
    final generation = _generation, owner = _owner!, showId = _showId!;
    saving = true;
    error = null;
    notifyListeners();
    final revisions = <int, String>{};
    var failed = 0;
    try {
      final preview = snapshot;
      service.invalidate();
      final summary = _summary, quick = summary?.quickProgress;
      if (preview == null &&
          summary != null &&
          summary.showId == showId &&
          quick != null &&
          quick.supportsMarkNext &&
          watchedAt == null) {
        if (endpoint != quick.episodeId) {
          throw StateError('The next episode changed');
        }
        try {
          final undo = await service.logNext(owner, summary,
              isCurrent: () => _current(generation));
          if (!_current(generation)) return null;
          // Wait for Home to refresh before offering another quick action.
          _summary = null;
          return HomeEpisodeSaveResult(undo, 0);
        } catch (_) {
          if (_current(generation)) {
            error =
                'Couldn’t confirm progress. Check your episodes and try again.';
          }
          return null;
        }
      }
      // Catch-up uses the exact preview. Older servers still need a full
      // preflight to check for earlier gaps and season completion.
      final fresh = preview != null && preview.show.supportsEpisodeBatch
          ? preview
          : await service.load(owner, showId);
      if (!_current(generation)) return null;
      if (fresh.show.id != showId || !fresh.supportsQuickActions) {
        throw StateError('Progress unavailable');
      }
      snapshot = fresh;
      final progress = HomeEpisodeProgress(fresh.show);
      final target =
          progress.episodes.where((e) => e.id == endpoint).firstOrNull;
      if (target == null ||
          (!target.watched && progress.rangeTo(endpoint).isEmpty)) {
        throw StateError('The selected episode is no longer available');
      }
      final changes = progress.changesTo(endpoint);
      if (preview == null &&
          quickProgress?.episodeId == endpoint &&
          changes.any((episode) => episode.id != endpoint)) {
        throw StateError('The next episode changed');
      }
      final batch = EpisodeBatchService.supported(fresh.show, changes);
      if (batch) {
        try {
          final revision = await service.logBatch(owner, showId, changes,
              watchedAt: watchedAt);
          if (!_current(generation)) return null;
          for (final episode in changes) {
            revisions[episode.id] = revision;
          }
          snapshot = HomeEpisodeSnapshot(
              fresh.show.withEpisodeProgress({
                for (final episode in changes)
                  episode.id: episode.withWatched(true, watchedAt),
              }),
              supportsQuickActions: true);
        } catch (_) {
          failed = changes.length;
        }
      } else {
        for (final episode in changes) {
          if (!_current(generation)) return null;
          try {
            revisions[episode.id] = await service.log(owner, showId, episode.id,
                watchedAt: watchedAt);
            if (!_current(generation)) return null;
            snapshot = HomeEpisodeSnapshot(
                snapshot!.show.withEpisodeProgress(
                    {episode.id: episode.withWatched(true, watchedAt)}),
                supportsQuickActions: true);
          } catch (_) {
            failed++;
          }
        }
      }
      if (!_current(generation)) return null;
      if (failed > 0) {
        // Reconcile uncertain network outcomes; never claim failed saves stuck.
        try {
          final result = await service.load(owner, showId);
          if (_current(generation)) snapshot = result;
        } catch (_) {
          if (batch && _current(generation)) snapshot = null;
        }
        if (batch) {
          if (_current(generation)) {
            error =
                'Couldn’t confirm progress. Check your episodes and try again.';
          }
          return null;
        }
      }
      if (failed == 0 && revisions.isNotEmpty && snapshot != null) {
        await SeasonRatingReminderStore.shared.observe(
            owner, fresh.show, snapshot!.show,
            isCurrent: () => _current(generation));
      }
      return HomeEpisodeSaveResult(
          HomeEpisodeUndo(owner, showId, Map.unmodifiable(revisions),
              batch: batch ? changes : null),
          failed);
    } catch (_) {
      if (_current(generation)) error = 'Couldn’t save progress. Try again.';
      return null;
    } finally {
      if (_current(generation)) {
        saving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    snapshot = null;
    _generation++;
    super.dispose();
  }
}
