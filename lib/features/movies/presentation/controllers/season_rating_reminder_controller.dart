import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/show.dart';
import '../../data/season_rating_reminder_service.dart';
import '../../data/season_rating_reminder_store.dart';
import '../../models/season_rating_reminder.dart';
import '../../models/season_rating.dart';

class SeasonRatingReminderController extends ChangeNotifier {
  SeasonRatingReminderController(
      {required this.auth,
      SeasonRatingReminderStore? store,
      this.service = const SeasonRatingReminderService()})
      : store = store ?? SeasonRatingReminderStore.shared {
    _owner = auth.dbUser?.id;
    _activity = auth.activityVersion;
    auth.addListener(_authChanged);
    this.store.addListener(_storeChanged);
  }
  final AuthProvider auth;
  final SeasonRatingReminderStore store;
  final SeasonRatingReminderService service;
  String? _owner;
  int _generation = 0, _read = 0, _activity = 0;
  bool _disposed = false, saving = false;
  SeasonRatingReminder? reminder;
  final _hidden = <String>{};
  bool _current(int generation, String owner) =>
      !_disposed &&
      generation == _generation &&
      _owner == owner &&
      auth.dbUser?.id == owner;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _storeChanged() {
    if (!saving) unawaited(load());
  }

  void _authChanged() {
    if (_owner != auth.dbUser?.id) {
      _owner = auth.dbUser?.id;
      _generation++;
      _read++;
      saving = false;
      reminder = null;
      _hidden.clear();
      _notify();
      unawaited(load());
    } else if (_activity != auth.activityVersion) {
      _activity = auth.activityVersion;
      if (!saving) unawaited(load());
    }
  }

  Future<void> load() async {
    final owner = _owner, generation = _generation, read = ++_read;
    if (_disposed || owner == null || saving) return;
    try {
      final pending = await store.pending(owner);
      if (!_current(generation, owner) || read != _read) return;
      if (pending == null || _hidden.contains(pending.key)) {
        reminder = null;
        _notify();
        return;
      }
      // No catalogue scan: these two reads exist only for one local candidate.
      final result = await Future.wait<Object>([
        service.show(owner, pending.showId),
        service.ratings(owner, pending.showId),
      ]).timeout(const Duration(seconds: 10));
      if (!_current(generation, owner) || read != _read) return;
      final show = result[0] as TvShow;
      final ratings = result[1] as SeasonRatings;
      final season = ratings.seasons
          .where((s) => s.seasonNumber == pending.seasonNumber)
          .firstOrNull;
      if (show.id != pending.showId ||
          ratings.showId != pending.showId ||
          !isSeasonComplete(show, pending.seasonNumber) ||
          season == null ||
          !season.canRate ||
          season.userRating != null) {
        reminder = null;
        _hidden.add(pending.key);
        _notify();
        await store.retire(owner, pending);
        return;
      }
      reminder = SeasonRatingReminder(
          showId: show.id,
          showTitle: show.name,
          seasonNumber: pending.seasonNumber,
          episodeIds: pending.episodeIds,
          completedAt: pending.completedAt,
          posterPath: show.posterPath ?? pending.posterPath);
      _notify();
    } catch (_) {
      if (_current(generation, owner) && read == _read) {
        reminder = null;
        _notify();
      }
    }
  }

  Future<void> dismiss() async {
    final owner = _owner, value = reminder;
    if (owner == null || value == null || saving) return;
    _hidden.add(value.key);
    reminder = null;
    _read++;
    _notify();
    await store.retire(owner, value);
  }

  Future<void> save(SeasonRatingReminder value, double rating) async {
    final owner = _owner, generation = _generation;
    if (owner == null ||
        !_current(generation, owner) ||
        saving ||
        reminder?.key != value.key) {
      throw StateError('This season is no longer available.');
    }
    saving = true;
    _read++;
    _notify();
    try {
      await service.save(owner, value.showId, value.seasonNumber, rating);
      if (!_current(generation, owner)) {
        throw StateError('Your account changed.');
      }
      _hidden.add(value.key);
      reminder = null;
      await store.retire(owner, value);
      if (_current(generation, owner)) auth.markActivityChanged();
    } finally {
      if (_current(generation, owner)) {
        saving = false;
        _notify();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    auth.removeListener(_authChanged);
    store.removeListener(_storeChanged);
    super.dispose();
  }
}
