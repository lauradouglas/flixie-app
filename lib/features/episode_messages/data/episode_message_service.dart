import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/models/friendship.dart';
import '../models/episode_message.dart';

class EpisodeMessageService {
  const EpisodeMessageService();
  static const _base = '/users/me/close-friends';
  static const _root = '$_base/episode-messages';
  static int _read = 0;
  String _thread(String id) => '$_root/${Uri.encodeComponent(id)}';
  Future<Map<String, dynamic>> _get(String path, {String? cursor}) async =>
      await ApiClient.get(path,
          queryParams: {if (cursor != null) 'cursor': cursor},
          requestScope: 'episodes:${++_read}') as Map<String, dynamic>;

  Future<List<FriendshipUser>> friends() async {
    final data = await ApiClient.get(_base,
        queryParams: const {'mutual': 'true'},
        requestScope: 'episodes:${++_read}');
    return [
      for (final item in data['friends'] as List)
        FriendshipUser.fromJson(item as Map<String, dynamic>)
    ];
  }

  Future<({List<EpisodeEnvelope> items, String? next})> inbox(
      {String? cursor}) async {
    final data = await _get(_root, cursor: cursor);
    return (
      items: (data['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(EpisodeEnvelope.fromJson)
          .toList(),
      next: data['nextCursor'] as String?
    );
  }

  Future<EpisodeEnvelope> envelope(String id) async {
    final result = EpisodeEnvelope.fromJson(await _get(_thread(id)));
    if (result.id != id) throw const FormatException('Mismatched conversation');
    return result;
  }

  Future<({List<EpisodeLine> items, String? next})> open(String id,
      {String? cursor}) async {
    final data = await ApiClient.post('${_thread(id)}/open',
        body: {if (cursor != null) 'cursor': cursor}, logRequestBody: false);
    if (data['id'] != id) {
      throw const FormatException('Mismatched conversation');
    }
    return (
      items: (data['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(EpisodeLine.fromJson)
          .toList(),
      next: data['nextCursor'] as String?
    );
  }

  Future<String> send(
      {required String id,
      required String friend,
      required EpisodeTarget target,
      required String text,
      String? thread}) async {
    final data = await ApiClient.post(_root,
        body: {
          'id': id,
          'friendId': friend,
          ...target.coordinates,
          'text': text.trim(),
          if (thread != null) 'threadId': thread
        },
        logRequestBody: false);
    if (data['id'] != id || thread != null && data['threadId'] != thread) {
      throw const FormatException('Message not confirmed');
    }
    return data['threadId'] as String;
  }

  Future<void> mark(String owner, int show, int episode, DateTime time) =>
      ShowService.updateEpisodeProgress(
          userId: owner,
          showId: show,
          episodeId: episode,
          watched: true,
          watchedAt: time.toUtc().toIso8601String());
  Future<void> remove(String owner, EpisodeEnvelope thread) async {
    if (thread.revision == null) {
      throw const FormatException('Missing watch revision');
    }
    await ShowService.updateEpisodeProgress(
        userId: owner,
        showId: thread.target.showId,
        episodeId: thread.target.id,
        watched: false,
        expectedUpdatedAt: thread.revision);
  }
}
