import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/api/api_client.dart';
import '../../data/friendship_films_service.dart';
import '../../models/friendship_history.dart';

enum FilmView { friends, pair, nights, taste, picks, shows, recap }

/// Owns a single account's route. No comparison data survives a friend change.
class FriendshipFilmsController extends ChangeNotifier {
  FriendshipFilmsController(this.owner, this.current,
      {this.service = const FriendshipFilmsService()});
  final String owner;
  final bool Function() current;
  final FriendshipFilmsService service;
  FilmView view = FilmView.friends;
  List<FilmFriend> friends = const [];
  FriendshipHistory? history;
  String? _id, error;
  int? _year;
  bool busy = false, _disposed = false;
  int _generation = 0;
  bool get active => !_disposed && current();
  bool valid(int token) => active && _generation == token;
  void conceal() {
    _generation++;
    history = null;
    friends = const [];
    busy = false;
    error = null;
    if (!_disposed) notifyListeners();
  }

  Future<void> load({String? friend, int? year}) async {
    if (!active) return;
    if (friend != null) {
      _id = friend;
      _year = year;
      view = FilmView.pair;
    } else if (year != null) {
      _year = year;
    }
    final id = _id;
    final token = ++_generation;
    busy = true;
    error = null;
    history = null;
    friends = const [];
    notifyListeners();
    try {
      if (id == null) {
        final rows = await service.friends();
        if (valid(token)) friends = rows;
      } else {
        final page = await service.history(id, year: _year);
        if (!valid(token)) return;
        history = page;
        _year = page.recap?.year;
        if (view == FilmView.recap && page.recap == null ||
            view == FilmView.taste && !page.shared('ratings') ||
            (view == FilmView.picks || view == FilmView.shows) &&
                !page.shared('picks') &&
                !page.shared('shows')) {
          view = FilmView.pair;
        }
      }
    } catch (e) {
      if (valid(token)) {
        error = e is ApiException && e.statusCode == 404
            ? 'This page is available when you both add each other to Close Friends.'
            : 'Couldn’t load your friendship in films. Try again.';
      }
    } finally {
      if (valid(token)) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void go(FilmView next) {
    if (!active || busy) return;
    view = next;
    if (next == FilmView.friends) {
      _id = null;
      _year = null;
      load();
    } else {
      notifyListeners();
    }
  }

  void back() => go(view == FilmView.pair || history == null
      ? FilmView.friends
      : FilmView.pair);

  Future<String?> change(
      FriendshipHistory expected, Future<void> Function() write) async {
    if (!active || busy || history != expected) return null;
    final token = ++_generation;
    busy = true;
    notifyListeners();
    String? failure;
    try {
      await write();
    } catch (e) {
      failure = e is ApiException && [404, 409].contains(e.statusCode)
          ? 'This changed. Review the latest version.'
          : 'Couldn’t confirm that change. Check your connection and try again.';
    }
    if (valid(token)) await load();
    return failure;
  }

  Future<bool> checkExport(FriendshipHistory expected) async {
    if (!active ||
        busy ||
        history != expected ||
        expected.recap?.status != 'approved') {
      return false;
    }
    final token = ++_generation;
    try {
      await service
          .action(expected.friend.id, expected.recap!, 'share', const {});
      return valid(token) && history == expected;
    } catch (_) {
      if (valid(token)) await load();
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    history = null;
    friends = const [];
    super.dispose();
  }
}
