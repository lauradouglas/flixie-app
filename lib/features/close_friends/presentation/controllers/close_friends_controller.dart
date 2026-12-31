import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import 'package:flixie_app/models/friendship.dart';
import '../../data/close_friends_service.dart';
import '../../models/close_friend_request.dart';
import '../../models/watchlist_suggestion.dart';

/// Account-scoped mutual friendships, invitations and recommendation evidence.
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
  final _requests = <String, CloseFriendRequest>{};
  final _legacy = <String, FriendshipUser>{};
  Iterable<CloseFriendRequest> get incoming =>
      _requests.values.where((r) => r.incoming);
  Iterable<CloseFriendRequest> get outgoing =>
      _requests.values.where((r) => !r.incoming);
  Iterable<FriendshipUser> get legacy => _legacy.values;
  bool wasSelected(String id) => _legacy.containsKey(id);
  CloseFriendRequest? requestFor(String id) => _requests[id];
  bool get busy => changing != null || answering != null;
  List<WatchlistSuggestion>? _pending;
  List<WatchlistSuggestion> get pending => _pending ?? const [];
  bool _inboxLoaded = false;
  bool get inboxLoaded => _inboxLoaded;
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
    _requests.clear();
    _legacy.clear();
    _pending = null;
    _inboxLoaded = false;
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
      final list = await service.membership();
      if (_current(session) && read == _membersRead) {
        _members = {for (final u in list.friends) u.id: u};
        _legacy
          ..clear()
          ..addEntries(list.legacy.map((u) => MapEntry(u.id, u)));
        _requests
          ..clear()
          ..addEntries(list.requests.map((r) => MapEntry(r.person.id, r)));
        _formerSenders
          ..clear()
          ..addAll(_credits.values
              .expand((rows) => rows)
              .map((credit) => credit.sender.id)
              .where((id) => !contains(id) && !wasSelected(id)));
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

  bool canInvite(String id) =>
      membersLoaded &&
      membersError == null &&
      id.isNotEmpty &&
      id != owner &&
      !contains(id) &&
      requestFor(id) == null;

  Future<bool> invite(FriendshipUser user) async {
    if (!canInvite(user.id)) return false;
    return _change(user.id, () async {
      final id = await service.invite(user.id);
      return () {
        _requests[user.id] =
            CloseFriendRequest(id: id, person: user, incoming: false);
      };
    });
  }

  /// Each request has its own server id. Keep confirmed invitations even
  /// when a different person in this selection is no longer eligible.
  Future<({int sent, Set<String> failed})?> inviteMany(
      Iterable<FriendshipUser> selection) async {
    final targets = {
      for (final user in selection)
        if (canInvite(user.id)) user.id: user
    };
    if (targets.isEmpty || busy) return null;
    final session = _session;
    final confirmed = <String, CloseFriendRequest>{};
    final failed = <String>{};
    var refresh = false;
    final applied = await _change(targets.keys.first, () async {
      final queue = targets.values.iterator;
      Future<void> sendNext() async {
        while (_current(session) && queue.moveNext()) {
          final person = queue.current;
          try {
            final id = await service.invite(person.id);
            confirmed[person.id] =
                CloseFriendRequest(id: id, person: person, incoming: false);
          } catch (e) {
            failed.add(person.id);
            if (e is ApiException &&
                (e.statusCode == 404 || e.statusCode == 409)) {
              refresh = true;
            }
          }
        }
      }

      // Bound concurrency and stop starting requests on an account change.
      await Future.wait([for (var i = 0; i < 3; i++) sendNext()]);
      return () => _requests.addAll(confirmed);
    });
    if (!applied || !_current(session)) return null;
    if (refresh) unawaited(loadMembers(refresh: true));
    return (sent: confirmed.length, failed: failed);
  }

  Future<bool> inviteWithRecommendation(FriendshipUser user,
          {required int titleId, required bool isShow, required String note}) =>
      _change(user.id, () async {
        final id = await service.inviteWithRecommendation(user.id,
            titleId: titleId, isShow: isShow, note: note);
        return () {
          _requests[user.id] = CloseFriendRequest(
              id: id, person: user, incoming: false, hasRecommendation: true);
        };
      });

  Future<bool> remove(FriendshipUser user) async {
    if (!contains(user.id) && !wasSelected(user.id)) return false;
    return _change(user.id, () async {
      await service.remove(user.id);
      return () {
        _members!.remove(user.id);
        _legacy.remove(user.id);
        _formerSenders.add(user.id);
        _pending?.removeWhere((item) => item.sender.id == user.id);
      };
    });
  }

  // Notifications can be answered before the directory has ever been opened.
  Future<bool> respond(String id, String personId, CloseFriendDecision decision,
      {ValueChanged<WatchlistSuggestion>? onRecommendation}) async {
    WatchlistSuggestion? revealed;
    final request = requestFor(personId);
    final known = request != null && request.id == id;
    final saved = await _change(personId, () async {
      final item = await service.respond(id, decision);
      return () {
        if (decision == CloseFriendDecision.accept &&
            item != null &&
            item.sender.id == personId &&
            !item.accepted) {
          // One returned item doesn't mean the rest of this account's inbox is loaded.
          _pending = [item, ...pending.where((p) => p.id != item.id)];
          revealed = item;
        }
        if (!known) return;
        _requests.remove(personId);
        if (decision == CloseFriendDecision.accept) {
          _legacy.remove(personId);
          _members?[personId] = request.person;
          _formerSenders.remove(personId);
        }
      };
    });
    if (saved && revealed != null) onRecommendation?.call(revealed!);
    if (saved && (!known || !membersLoaded)) {
      final refresh = loadMembers(refresh: true);
      if (revealed == null) {
        await refresh;
      } else {
        unawaited(refresh);
      }
    }
    return saved;
  }

  Future<bool> _change(
      String personId, Future<VoidCallback> Function() write) async {
    if (!_current(_session) || busy) return false;
    final session = _session;
    changing = personId;
    _membersRead++;
    membersLoading = false;
    _publish();
    try {
      final apply = await write();
      if (!_current(session)) return false;
      apply();
      if (inboxLoading) {
        _inboxRead++;
        inboxLoading = false;
        unawaited(loadInbox(refresh: true));
      }
      return true;
    } catch (_) {
      if (_current(session)) {
        scheduleMicrotask(() => loadMembers(refresh: true));
      }
      rethrow;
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
      _inboxLoaded = true;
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
      if (!accept) return 'Recommendation declined.';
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
