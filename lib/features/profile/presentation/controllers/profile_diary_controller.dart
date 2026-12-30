import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../../data/profile_data_service.dart';
import '../diary/diary_selection.dart';
import '../../models/diary_episode.dart';

/// On-demand own diary; stale account/request results never publish.
class ProfileDiaryController extends ChangeNotifier {
  ProfileDiaryController(
      {required this.auth,
      this.service = const ProfileDataService(),
      this.includeEpisodes = false,
      this.previewOnly = false}) {
    _viewer = auth.dbUser?.id;
    _version = auth.activityVersion;
    auth.addListener(_authChanged);
  }
  final AuthProvider auth;
  final ProfileDataService service;
  String? _viewer;
  int _generation = 0, _version = 0;
  bool _disposed = false;
  Future<void>? _task;
  final bool includeEpisodes;
  List<DiaryEpisode> episodes = const [];
  bool episodesFailed = false;
  bool previewOnly;
  bool loading = false, failed = false;
  bool _hasData = false, _hasFullDiary = false, _loadingPreview = false;

  // A complete diary can supply a preview. A preview can never supply
  // the calendar, even when the week happens to have no entries.
  bool get loaded => previewOnly ? _hasData : _hasFullDiary;
  DiarySelection selection = DiarySelection([]);
  void _authChanged() {
    if (_disposed) return;
    if (_viewer != auth.dbUser?.id) {
      _viewer = auth.dbUser?.id;
      _generation++;
      _task = null;
      selection = DiarySelection([]);
      episodes = const [];
      episodesFailed = false;
      _hasData = _hasFullDiary = false;
      failed = false;
      loading = false;
      _version = auth.activityVersion;
      notifyListeners();
      if (_viewer != null) unawaited(load());
    } else if (_version != auth.activityVersion) {
      _version = auth.activityVersion;
      unawaited(load(refresh: true));
    }
  }

  Future<void> load({bool refresh = false}) {
    if (_disposed || _viewer == null) return Future.value();
    if (_task != null && !refresh && (previewOnly || !_loadingPreview)) {
      return _task!;
    }
    _loadingPreview = previewOnly;
    if (previewOnly) _hasFullDiary = false;
    final generation = ++_generation, viewer = _viewer!;
    loading = true;
    failed = false;
    notifyListeners();
    return _task = _load(viewer, generation, previewOnly);
  }

  Future<void> _load(String viewer, int generation, bool preview) async {
    bool owns() =>
        !_disposed && generation == _generation && viewer == auth.dbUser?.id;
    try {
      final page = preview
          ? await service.diaryWeekPreview(viewer, diaryMonday(DateTime.now()))
          : (
              entries: await service.movieWatches(viewer),
              rewatches: const <String>{},
              complete: true,
            );
      if (owns()) {
        selection = DiarySelection(
            page.entries.where((e) => e.userId == viewer),
            knownRewatches: page.rewatches);
        _hasData = true;
        _hasFullDiary = page.complete && (!includeEpisodes || !preview);
        if (!preview && includeEpisodes) {
          notifyListeners();
          try {
            final items = await service.diaryEpisodes(viewer);
            if (owns()) {
              episodes = items;
              episodesFailed = false;
            }
          } catch (_) {
            if (owns()) episodesFailed = true;
          }
        }
      }
    } catch (_) {
      if (owns()) failed = true;
    } finally {
      if (owns()) {
        loading = false;
        _task = null;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    auth.removeListener(_authChanged);
    super.dispose();
  }
}
