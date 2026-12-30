import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../../data/episode_message_service.dart';
import '../../models/episode_message.dart';

/// The readable transcript lives on one visible route. Re-check the envelope
/// on resume, after a watch edit and before displaying a reply.
class EpisodeThreadController extends ChangeNotifier {
  EpisodeThreadController(this.id, this.owner,
      {required this.current,
      required this.progressChanged,
      this.service = const EpisodeMessageService()});
  final String owner, id;
  final bool Function() current;
  final VoidCallback progressChanged;
  final EpisodeMessageService service;
  EpisodeEnvelope? envelope;
  List<EpisodeLine>? lines;
  String? older, error;
  bool busy = false, removed = false;
  int _generation = 0;
  bool _alive = true;
  bool _valid(int generation) =>
      _alive && generation == _generation && current();

  void conceal() {
    _generation++;
    lines = null;
    older = null;
    busy = false;
    envelope = null;
    error = null;
    if (_alive) notifyListeners();
  }

  Future<void> load({bool openRead = false}) async {
    if (!_alive || !current()) return;
    final token = ++_generation;
    busy = true;
    lines = null;
    older = null;
    envelope = null;
    error = null;
    notifyListeners();
    try {
      final next = await service.envelope(id);
      if (!_valid(token)) return;
      envelope = next;
      if (next.watched && openRead && !next.unread) await _read(token);
    } catch (_) {
      if (_valid(token)) {
        envelope = null;
        error =
            'Couldn’t open this conversation. Check your connection and Close Friends.';
      }
    } finally {
      _finish(token);
    }
  }

  void _finish(int token) {
    if (_valid(token)) {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _read(int token, {String? cursor}) async {
    final page = await service.open(id, cursor: cursor);
    if (!_valid(token)) return;
    if (cursor != null && cursor == page.next) {
      throw const FormatException('Repeated cursor');
    }
    lines = [...page.items.reversed, if (cursor != null) ...?lines];
    older = page.next;
  }

  Future<void> open({bool more = false}) async {
    if (busy || !current() || envelope?.watched != true) return;
    final token = ++_generation;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _read(token, cursor: more ? older : null);
    } catch (e) {
      if (!_valid(token)) return;
      if (e is ApiException && [401, 403, 404, 409].contains(e.statusCode)) {
        await load();
        return;
      }
      error = 'Couldn’t read the conversation. Try again.';
    } finally {
      _finish(token);
    }
  }

  Future<bool> reply(String text, String draft) async {
    final entry = envelope;
    if (entry == null ||
        busy ||
        lines == null ||
        !current() ||
        !entry.watched ||
        text.trim().isEmpty) {
      return false;
    }
    final token = ++_generation;
    busy = true;
    error = null;
    notifyListeners();
    var delivered = false;
    try {
      await service.send(
          id: draft,
          friend: entry.friend.id,
          target: entry.target,
          text: text,
          thread: id);
      delivered = true;
      if (_valid(token)) await _read(token);
    } catch (e) {
      if (!_valid(token)) return false;
      if (e is ApiException && [401, 403, 404, 409].contains(e.statusCode)) {
        await load();
        return delivered;
      }
      error = delivered
          ? 'Reply sent. Refresh to see it.'
          : e is ApiException && e.statusCode == 400
              ? 'Check your message and try again.'
              : 'Couldn’t send. Try again.';
    } finally {
      _finish(token);
    }
    return delivered;
  }

  Future<void> changeWatch({DateTime? date, bool catchUp = false}) async {
    final entry = envelope;
    if (entry == null ||
        busy ||
        !current() ||
        entry.watched != (date == null)) {
      return;
    }
    final token = ++_generation;
    busy = true;
    error = null;
    lines = null;
    older = null;
    notifyListeners();
    var changed = false;
    String? failure;
    try {
      if (date == null) {
        await service.remove(owner, entry);
        removed = true;
        changed = true;
      } else {
        // Match Show Detail's progressive saves. Save the chosen episode last,
        // so an interrupted catch-up cannot accidentally reveal its message.
        for (final episode in [
          if (catchUp) ...entry.earlier,
          entry.target.id
        ]) {
          if (!_valid(token)) return;
          await service.mark(owner, entry.target.showId, episode, date);
          changed = true;
        }
        removed = false;
      }
    } catch (_) {
      failure = changed
          ? 'Some earlier watches were saved. Check the remaining episodes and try again.'
          : 'Couldn’t confirm this watch. Check your progress and try again.';
    } finally {
      if (changed && current()) progressChanged();
      if (_valid(token)) {
        await load();
        if (_alive && current() && failure != null && envelope != null) {
          error = failure;
          notifyListeners();
        }
      }
    }
  }

  @override
  void dispose() {
    _alive = false;
    _generation++;
    lines = null;
    super.dispose();
  }
}
