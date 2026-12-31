import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/social/data/friend_service.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../models/watchlist_suggestion.dart';
import '../models/close_friend_request.dart';

class CloseFriendsService {
  const CloseFriendsService();
  static const _root = '/users/me/close-friends';
  static const _requests = '$_root/recommendations';
  static int _read = 0;

  Future<List<FriendshipUser>> directory(String owner) async {
    final data = await FriendService.getFriends(owner);
    return data.friendships
        .map((item) => item.friendUser)
        .whereType<FriendshipUser>()
        .where((person) => person.id.isNotEmpty && person.id != owner)
        .toList();
  }

  Future<List<FriendshipUser>> recipients() async {
    final data = await ApiClient.get('$_root/recipients',
        requestScope: 'close:${++_read}');
    return (data['friends'] as List)
        .cast<Map<String, dynamic>>()
        .map(FriendshipUser.fromJson)
        .toList();
  }

  Future<CloseFriendsMembership> membership() async {
    final data = await ApiClient.get(_root,
        requestScope: 'close:${++_read}', queryParams: {'requests': 'true'});
    List<FriendshipUser> people(String key) => (data[key] as List)
        .cast<Map<String, dynamic>>()
        .map(FriendshipUser.fromJson)
        .toList();
    return (
      friends: people('friends'),
      legacy: people('legacy'),
      requests: (data['requests'] as List)
          .cast<Map<String, dynamic>>()
          .map(CloseFriendRequest.fromJson)
          .toList(),
    );
  }

  Future<String> invite(String id) async {
    final data =
        await ApiClient.post('$_root/requests', body: {'friendId': id});
    if (data['status'] != 'pending') {
      throw const FormatException('Request not confirmed');
    }
    return data['id'] as String;
  }

  Future<String> inviteWithRecommendation(String friendId,
      {required int titleId,
      required bool isShow,
      required String note}) async {
    final data =
        await ApiClient.post('$_root/requests', logRequestBody: false, body: {
      'friendId': friendId,
      'recommendation': _pick(titleId, isShow, note),
    });
    if (data['status'] != 'pending' || data['hasRecommendation'] != true) {
      throw const FormatException('Invitation not confirmed');
    }
    return data['id'] as String;
  }

  Map<String, dynamic> _pick(int titleId, bool isShow, String note) => {
        'type': isShow ? 'show' : 'movie',
        'titleId': titleId,
        if (note.trim().isNotEmpty) 'note': note.trim()
      };

  Future<WatchlistSuggestion?> respond(
      String id, CloseFriendDecision decision) async {
    final data = await ApiClient.put(
        '$_root/requests/${Uri.encodeComponent(id)}?notifySender=true',
        body: {'decision': decision.name});
    if (data['id'] != id || data['status'] != decision.status) {
      throw const FormatException('Request response not confirmed');
    }
    if (decision != CloseFriendDecision.accept ||
        data['recommendation'] == null) {
      return null;
    }
    return WatchlistSuggestion.fromJson(
        data['recommendation'] as Map<String, dynamic>);
  }

  Future<void> remove(String id) async {
    final data = await ApiClient.put('$_root/${Uri.encodeComponent(id)}',
        body: {'active': false});
    if (data['senderId'] != id || data['active'] != false) {
      throw const FormatException('Membership not confirmed');
    }
  }

  Future<bool> send(
      {required String recipient,
      required int titleId,
      required bool isShow,
      required String note}) async {
    final data = await ApiClient.post(_requests,
        logRequestBody: false,
        body: {'recipientId': recipient, ..._pick(titleId, isShow, note)});
    return data['alreadySent'] as bool;
  }

  Future<List<WatchlistSuggestion>> suggestions(bool Function() current) async {
    final result = <WatchlistSuggestion>[];
    final scope = 'suggestions:${++_read}';
    String? cursor;
    do {
      final data = await ApiClient.get(_requests,
          requestScope: scope,
          queryParams: {if (cursor != null) 'cursor': cursor});
      if (!current()) throw StateError('Expired recommendation read');
      final rows = (data['items'] as List).cast<Map<String, dynamic>>();
      result.addAll(rows.map(WatchlistSuggestion.fromJson));
      final next = data['nextCursor'] as String?;
      if (next != null &&
          (rows.isEmpty ||
              rows.last['id'] != next ||
              (cursor != null && next.compareTo(cursor) <= 0))) {
        throw const FormatException('Invalid recommendation cursor');
      }
      cursor = next;
    } while (cursor != null);
    return result..sort((a, b) => b.sentAt.compareTo(a.sentAt));
  }

  Future<RecommendationDecision> decide(
      String owner, WatchlistSuggestion item, bool accept) async {
    final data = await ApiClient.put(
        '$_requests/${Uri.encodeComponent(item.id)}?notifySender=true',
        body: {'decision': accept ? 'accept' : 'decline'});
    if (data['id'] != item.id ||
        data['status'] != (accept ? 'accepted' : 'declined')) {
      throw const FormatException('Decision not confirmed');
    }
    final saved = data['saved'] as Map<String, dynamic>?;
    if (accept &&
        saved != null &&
        (saved['userId'] != owner ||
            saved['removed'] != false ||
            saved[item.isShow ? 'showId' : 'movieId'] != item.title.id)) {
      throw const FormatException('Wrong saved title');
    }
    return (
      alreadySaved: data['alreadySaved'] == true,
      movie: accept && !item.isShow && saved != null
          ? WatchlistMovie.fromJson(saved)
          : null,
      show: accept && item.isShow ? saved : null
    );
  }
}
