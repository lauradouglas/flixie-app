import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import '../../data/season_rating_service.dart';
import '../../models/season_rating.dart';

/// Lazy, account-bound ratings for one show's seasons. No viewing or show-score writes.
class SeasonRatingsController extends ChangeNotifier {
  SeasonRatingsController(
      {required this.auth,
      required int showId,
      this.service = const SeasonRatingService()})
      : _showId = showId {
    _viewer = auth.dbUser?.id;
    auth.addListener(_authChanged);
  }
  final AuthProvider auth;
  final SeasonRatingService service;
  int _showId, _generation = 0, _read = 0, _mutation = 0;
  String? _viewer;
  bool _disposed = false, _requested = false;
  SeasonRatings? data;
  bool loading = false, failed = false;
  final Set<int> _saving = {};
  bool get signedIn => _viewer != null;
  bool get saving => _saving.isNotEmpty;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _owns(int generation) =>
      !_disposed && generation == _generation && auth.dbUser?.id == _viewer;
  void setShow(int id) {
    if (id == _showId) return;
    _showId = id;
    _reset();
  }

  void _reset() {
    _generation++;
    _read++;
    data = null;
    loading = false;
    failed = false;
    _saving.clear();
    _notify();
    if (_requested) unawaited(load());
  }

  void _authChanged() {
    if (_viewer == auth.dbUser?.id) return;
    _viewer = auth.dbUser?.id;
    _reset();
  }

  Future<void> load() async {
    if (_disposed) return;
    _requested = true;
    final generation = _generation, read = ++_read, mutation = _mutation;
    loading = true;
    failed = false;
    _notify();
    try {
      final result = await service.load(_showId, viewer: _viewer);
      if (_owns(generation) && read == _read && mutation == _mutation) {
        data = result;
      }
    } catch (_) {
      if (_owns(generation) && read == _read) failed = true;
    } finally {
      if (_owns(generation) && read == _read) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> save(int seasonNumber, double? rating) async {
    if (_viewer == null || _saving.contains(seasonNumber) || _disposed) {
      throw StateError('Sign in again to rate this season.');
    }
    final generation = _generation;
    final viewer = _viewer!;
    _mutation++;
    _saving.add(seasonNumber);
    _notify();
    try {
      final value = rating == null
          ? null
          : await service.save(_showId, seasonNumber, rating, viewer: viewer);
      if (rating == null) {
        await service.remove(_showId, seasonNumber, viewer: viewer);
      }
      if (!_owns(generation)) throw StateError('Your account changed.');
      _mutation++;
      data = data?.withRating(seasonNumber, value);
      auth.markChanged(ActivityArea.seasonRatings);
    } finally {
      if (_owns(generation)) {
        _saving.remove(seasonNumber);
        _notify();
        // A refresh failure cannot turn an already-persisted save into an error.
        if (_saving.isEmpty) unawaited(load());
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
