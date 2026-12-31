import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/recommendations/models/endorsement_changes.dart';
import '../../data/saved_for_us_service.dart';
import '../../models/pair_collection.dart';

/// Account scoped. The Watchlist reads counts, only an open collection loads titles.
class SavedForUsController extends ChangeNotifier {
  SavedForUsController({this.service = const SavedForUsService()}) {
    EndorsementChanges.instance.addListener(_socialChanged);
  }
  final SavedForUsService service;
  String? _owner;
  String? get owner => _owner;
  int _session = 0, _read = 0;
  bool loading = false, busy = false, loaded = false, _disposed = false;
  String? error;
  List<PairFriend> friends = const [];
  PairCollection? collection;
  String? _requestedFriendId;
  String? get activeFriendId => collection?.friendId ?? _requestedFriendId;
  PairFriend? get selected =>
      friends.where((f) => f.user.id == collection?.friendId).firstOrNull;
  int get count => friends.fold(0, (n, f) => n + f.incoming);

  void sync(String? next) {
    if (next == _owner) return;
    _owner = next;
    _clear();
    scheduleMicrotask(_publish);
  }

  void _clear() {
    _session++;
    _read++;
    friends = const [];
    collection = null;
    _requestedFriendId = null;
    loaded = loading = busy = false;
    error = null;
  }

  void _socialChanged() {
    if (EndorsementChanges.instance.viewerId == owner) invalidate();
  }

  void invalidate() {
    final reload = loaded || loading;
    final id = activeFriendId;
    _clear();
    _publish();
    if (reload) unawaited(load(friendId: id, open: id != null));
  }

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load(
      {String? friendId,
      bool open = false,
      bool requireFriend = false,
      bool refreshFriends = true}) async {
    if (owner == null || _disposed || busy) return;
    final token = ++_read;
    final preferred = friendId ?? activeFriendId;
    _requestedFriendId = open ? preferred : null;
    if (open && preferred != collection?.friendId) collection = null;
    loading = true;
    error = null;
    _publish();
    try {
      // A tap in the visible row only needs the selected collection. Its
      // endpoint rechecks mutual access. Refresh counts on entry and writes.
      if (refreshFriends || !loaded) {
        final people = (await service.friends()).toList();
        if (token != _read) return;
        people.sort((a, b) => b.incoming.compareTo(a.incoming) != 0
            ? b.incoming.compareTo(a.incoming)
            : a.user.username.compareTo(b.user.username));
        friends = people;
        loaded = true;
      }
      final id =
          friends.where((p) => p.user.id == preferred).firstOrNull?.user.id ??
              (requireFriend ? null : friends.firstOrNull?.user.id);
      if (collection?.friendId != id) collection = null;
      _requestedFriendId = open ? id : null;
      if (id != null && (open || collection != null)) {
        final result = await service.collection(id);
        if (token == _read) collection = result;
      }
    } catch (_) {
      if (token == _read) {
        collection = null;
        friends = const [];
        loaded = false;
        error = 'Couldn’t load Saved for us. Please try again.';
      }
    } finally {
      if (token == _read) {
        loading = false;
        _publish();
      }
    }
  }

  Future<String?> change(
      String friendId, Future<void> Function() action) async {
    if (owner == null || busy || _disposed) return 'Please try again.';
    final generation = _session;
    _read++;
    loading = false;
    busy = true;
    _publish();
    String? failure;
    var refresh = true;
    try {
      await action();
    } catch (e) {
      refresh =
          e is ApiException && (e.statusCode == 409 || e.statusCode == 404);
      failure = e is ApiException && e.statusCode == 409
          ? 'This title or invitation has changed. Check your Watchlist and try again.'
          : e is ApiException && e.statusCode == 404
              ? 'Become Close Friends to save titles together.'
              : e is ApiException && e.statusCode == 400
                  ? 'Check the message or date and try again.'
                  : 'Couldn’t save this. Please try again.';
    } finally {
      if (generation == _session) {
        busy = false;
        if (refresh) {
          await load(friendId: friendId, open: true);
        } else {
          _publish();
        }
      }
    }
    return generation == _session ? failure : 'Account changed.';
  }

  @override
  void dispose() {
    EndorsementChanges.instance.removeListener(_socialChanged);
    _disposed = true;
    _clear();
    super.dispose();
  }
}
