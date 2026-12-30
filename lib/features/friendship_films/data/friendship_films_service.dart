import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/saved_for_us/data/saved_for_us_service.dart';
import '../models/friendship_history.dart';

class FriendshipFilmsService {
  const FriendshipFilmsService();
  static const _base = '/users/me/close-friends/friendship-films';
  static int _read = 0;
  String _pair(String id) => '$_base/${Uri.encodeComponent(id)}';
  Future<List<FilmFriend>> friends() async {
    final data = await ApiClient.get(_base, requestScope: 'films:${++_read}');
    return (data['friends'] as List)
        .cast<Json>()
        .map(FilmFriend.fromJson)
        .toList();
  }

  Future<FriendshipHistory> history(String id, {int? year}) async {
    final data = await ApiClient.get(_pair(id),
        queryParams: {if (year != null) 'year': year.toString()},
        requestScope: 'films:${++_read}');
    final page = FriendshipHistory.fromJson(data as Json);
    if (page.friend.id != id) throw const FormatException('Unexpected friend');
    return page;
  }

  Future<void> privacy(String id, Map<String, bool> values) async {
    final data = await ApiClient.put('${_pair(id)}/privacy', body: values);
    if (values.keys.any((k) => data[k] != values[k])) {
      throw const FormatException('Privacy not updated');
    }
  }

  Future<void> answer(String id, FilmNight night, String decision) =>
      const SavedForUsService().answer(id, night.id, decision);
  Future<void> action(
      String id, FilmRecap recap, String action, Set<String> fields) async {
    final result = await ApiClient.put('${_pair(id)}/recap', body: {
      'year': recap.year,
      'action': action,
      if (action == 'request') ...{
        'revision': recap.revision,
        'fields': fields.toList()
      } else
        'id': recap.id
    });
    final expected = switch (action) {
      'request' => 'pending',
      'approve' || 'share' => 'approved',
      'decline' => 'declined',
      _ => 'draft'
    };
    if (result['id'] == null ||
        action != 'request' && result['id'] != recap.id ||
        result['status'] != expected) {
      throw const FormatException('Recap changed');
    }
  }
}
