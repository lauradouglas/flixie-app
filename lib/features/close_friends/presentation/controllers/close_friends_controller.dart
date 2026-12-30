import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../data/close_friends_service.dart';
import '../../models/watchlist_suggestion.dart';

/// Private, account-scoped grants and recommendation evidence. No reads at startup.
class CloseFriendsController extends ChangeNotifier {
  CloseFriendsController({this.service = const CloseFriendsService()}) {
    EndorsementChanges.instance.addListener(_friendshipChanged);
  }
  final CloseFriendsService service;
  AuthProvider? _auth;
  String? _owner;
  String? get owner => _owner;
  int _session = 0, _membersRead = 0, _inboxRead = 0;
  bool _disposed = false;
  bool membersLoading = false, inboxLoading = false;
  String? membersError, inboxError;
  String? changing, answering;
  Map<String, FriendshipUser>? _members;
  List<FriendshipUser> get members => _members?.values.toList() ?? const [];
  bool get membersLoaded => _members != null;
  bool contains(String id) => _members?.containsKey(id) == true;
  List<WatchlistSuggestion>? _pending;
  List<WatchlistSuggestion> get pending => _pending ?? const [];
  bool get inboxLoaded => _pending != null;
  Map<(bool, int), List<WatchlistCredit>> _credits = {};
  List<WatchlistCredit> credits(bool show, int id) =>
      _credits[(show, id)] ?? const [];

  // Past recommendations keep their notes even after a permission is removed.
  // The filter uses current permissions, independent of watched status.
  final _formerSenders = <String>{};

  Set<(bool, int)> recommendedTitles(String? senderId) => {
        for (final entry in _credits.entries)
          if (entry.value.any((credit) =>
              !_formerSenders.contains(credit.sender.id) &&
              (senderId == null || credit.sender.id == senderId)))
            entry.key
      };

  List<FriendshipUser> recommenders(bool Function(bool, int) isSaved) {
    final people = <String, FriendshipUser>{};
    for (final entry in _credits.entries) {
      if (!isSaved(entry.key.$1, entry.key.$2)) continue;
      for (final credit in entry.value) {
        if (!_formerSenders.contains(credit.sender.id)) {
          people[credit.sender.id] = credit.sender;
        }
      }
    }
    return people.values.toList()
      ..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  }

  void sync(AuthProvider auth) {
    final next = auth.dbUser?.id;
    if (identical(auth, _auth) && _owner == next) return;
    _auth = auth;
    _owner = next;
    _clear();
    scheduleMicrotask(_publish);
  }

  void _clear() {
    _session++;
    _membersRead++;
    _inboxRead++;
    _members = null;
    _pending = null;
    _credits = {};
    _formerSenders.clear();
    changing = answering = membersError = inboxError = null;
    membersLoading = inboxLoading = false;
  }

  void _friendshipChanged() {
    if (_owner == null || EndorsementChanges.instance.viewerId != _owner) {
      return;
    }
    final people = membersLoaded || membersLoading;
    final inbox = inboxLoaded || inboxLoading;
    _clear();
    _publish();
    if (people) unawaited(loadMembers());
    if (inbox) unawaited(loadInbox());
  }

  bool _current(int generation) =>
      !_disposed &&
      _owner != null &&
      _owner == _auth?.dbUser?.id &&
      _session == generation;
  void _publish() {
    if (!_disposed) notifyListeners();
  }

  Future<void> loadMembers({bool refresh = false}) async {
    if (!_current(_session) ||
        membersLoading ||
        changing != null ||
        (!refresh && membersLoaded)) {
      return;
    }
    final session = _session, read = ++_membersRead;
    membersLoading = true;
    membersError = null;
    _publish();
    try {
      final list = await service.friends();
      if (_current(session) && read == _membersRead) {
        _members = {for (final u in list) u.id: u};
        _formerSenders
          ..clear()
          ..addAll(_credits.values
              .expand((rows) => rows)
              .map((credit) => credit.sender.id)
              .where((id) => !contains(id)));
      }
    } catch (_) {
      if (_current(session) && read == _membersRead) {
        membersError = 'Couldn’t load Close Friends.';
      }
    } finally {
      if (_current(session) && read == _membersRead) {
        membersLoading = false;
        _publish();
      }
    }
  }

  Future<void> setMember(FriendshipUser user, bool active) async {
    if (!_current(_session) ||
        changing != null ||
        answering != null ||
        !membersLoaded) {
      return;
    }
    final session = _session;
    changing = user.id;
    _membersRead++;
    membersLoading = false;
    _publish();
    try {
      await service.setMember(user.id, active);
      if (!_current(session)) return;
      if (active) {
        _members![user.id] = user;
        _formerSenders.remove(user.id);
      } else {
        _members!.remove(user.id);
        _formerSenders.add(user.id);
        _pending?.removeWhere((item) => item.sender.id == user.id);
      }
      if (inboxLoading) {
        _inboxRead++;
        inboxLoading = false;
        unawaited(loadInbox(refresh: true));
      }
    } finally {
      if (_current(session)) {
        changing = null;
        _publish();
      }
    }
  }

  Future<void> loadInbox({bool refresh = false}) async {
    if (!_current(_session) ||
        inboxLoading ||
        answering != null ||
        (!refresh && inboxLoaded)) {
      return;
    }
    final session = _session, read = ++_inboxRead;
    bool current() => _current(session) && read == _inboxRead;
    inboxLoading = true;
    inboxError = null;
    _publish();
    try {
      final items = await service.suggestions(current);
      if (!current()) return;
      _credits = {};
      _formerSenders.clear();
      _pending = [];
      for (final item in items) {
        if (item.accepted) {
          (_credits[item.key] ??= []).add(item.credit);
          if (!item.isCloseFriend) _formerSenders.add(item.sender.id);
        } else {
          _pending!.add(item);
        }
      }
    } catch (_) {
      if (current()) inboxError = 'Couldn’t load recommendations.';
    } finally {
      if (current()) {
        inboxLoading = false;
        _publish();
      }
    }
  }

  Future<String?> decide(WatchlistSuggestion item, bool accept) async {
    if (!_current(_session) ||
        answering != null ||
        changing != null ||
        !pending.contains(item)) {
      return null;
    }
    final session = _session;
    _inboxRead++;
    inboxLoading = false;
    answering = item.id;
    _publish();
    bool reconcile = false;
    try {
      final result = await service.decide(_owner!, item, accept);
      if (!_current(session)) return null;
      _pending!.remove(item);
      if (!accept) return 'Declined. ${item.sender.label} won’t be notified.';
      if (result.movie == null && result.show == null) {
        reconcile = true;
        return 'This recommendation was already answered.';
      }
      _credits[item.key] = [...?_credits[item.key], item.credit];
      _formerSenders.remove(item.sender.id);
      final auth = _auth!;
      final account = auth.dbUser!;
      // Partial profiles must never be promoted to a full library by one save.
      if (result.movie != null &&
          account.movieWatchlist != null &&
          !account.movieWatchlist!.any(
              (row) => row.movieId == item.title.id && row.removed != true)) {
        auth.updateUserList(movieWatchlist: [
          ...account.movieWatchlist!
              .where((row) => row.movieId != item.title.id),
          result.movie!
        ]);
      } else if (result.show != null &&
          account.showWatchlist != null &&
          !account.showWatchlist!.any((row) =>
              row['showId'] == item.title.id && row['removed'] != true)) {
        auth.updateUserList(showWatchlist: [
          ...account.showWatchlist!
              .where((row) => row['showId'] != item.title.id),
          result.show!
        ]);
      }
      auth.markChanged(ActivityArea.watchlist);
      return result.alreadySaved
          ? '${item.title.title} is already on your Watchlist.'
          : '${item.title.title} added to your Watchlist.';
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 409) {
        reconcile = true;
        if (_current(session)) _pending!.remove(item);
        return 'This recommendation is no longer available.';
      }
      rethrow;
    } finally {
      if (_current(session)) {
        answering = null;
        _publish();
        if (reconcile) unawaited(loadInbox(refresh: true));
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    EndorsementChanges.instance.removeListener(_friendshipChanged);
    super.dispose();
  }
}
