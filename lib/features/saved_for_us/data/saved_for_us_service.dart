import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_short.dart';
import '../models/pair_collection.dart';

class SavedForUsService {
  const SavedForUsService();
  static const root = '/users/me/close-friends/saved-for-us';
  static int _read = 0;
  String _pair(String id) => '$root/${Uri.encodeComponent(id)}';
  Future<List<PairFriend>> friends() async {
    final json = await ApiClient.get(root, requestScope: 'pairs:${++_read}');
    return (json['friends'] as List)
        .cast<Map<String, dynamic>>()
        .map(PairFriend.fromJson)
        .toList();
  }

  Future<PairCollection> collection(String id) async {
    final result = PairCollection.fromJson(
        await ApiClient.get(_pair(id), requestScope: 'pair:${++_read}')
            as Map<String, dynamic>);
    if (result.friendId != id) throw const FormatException('Wrong collection');
    return result;
  }

  Future<void> sharing(String id, bool enabled) async {
    final json =
        await ApiClient.put('${_pair(id)}/sharing', body: {'enabled': enabled});
    if (json['enabled'] != enabled) {
      throw const FormatException('Sharing not updated');
    }
  }

  Future<void> send(String id, MovieShort media, String draftId,
      {String? note, DateTime? date}) async {
    final json = await ApiClient.post('${_pair(id)}/requests',
        logRequestBody: false,
        body: {
          'id': draftId,
          'type': media.isShow ? 'show' : 'movie',
          'titleId': media.id,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
          if (date != null)
            'watchedOn': date.toIso8601String().split('T').first,
        });
    if (json['id'] != draftId) {
      throw const FormatException('Request not confirmed');
    }
  }

  Future<void> answer(String id, String request, String decision) async {
    final json = await ApiClient.put(
        '${_pair(id)}/requests/${Uri.encodeComponent(request)}',
        body: {'decision': decision});
    if (json['id'] != request ||
        json['status'] !=
            const {
              'accept': 'accepted',
              'decline': 'declined',
              'cancel': 'cancelled'
            }[decision]) {
      throw const FormatException('Decision not confirmed');
    }
  }
}
