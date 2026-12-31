import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/close_friends/data/close_friends_service.dart';
import 'package:flixie_app/features/close_friends/models/watchlist_suggestion.dart';
import 'package:flixie_app/features/close_friends/models/close_friend_request.dart';
import 'package:flixie_app/features/close_friends/presentation/controllers/close_friends_controller.dart';
import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../watchlist/watchlist_partial_library_actions_test.dart'
    show ActionAuth;
import '../watchlist/watchlist_loading_test.dart' show account;
import 'recommendations_journey.dart' show owner, sophie, james, alien;

WatchlistSuggestion item(Map<String, dynamic> person,
        {bool accepted = false}) =>
    WatchlistSuggestion.fromJson({
      'id': person['id'],
      'sender': person,
      'type': 'movie',
      'title': alien,
      'note': 'From ${person['firstName']}',
      'status': accepted ? 'accepted' : 'pending',
      'createdAt': '2026-12-29'
    });

class DelayedService extends CloseFriendsService {
  int writes = 0;
  List<WatchlistSuggestion> items = [item(sophie), item(james)];
  Completer<List<WatchlistSuggestion>>? read;
  Completer<void>? write;
  bool failure = false;
  @override
  Future<List<WatchlistSuggestion>> suggestions(bool Function() current) async {
    if (read != null) return read!.future;
    return items;
  }

  bool incoming = false;
  @override
  Future<CloseFriendsMembership> membership() async {
    final person = FriendshipUser.fromJson(sophie);
    return (
      friends: [if (!incoming) person],
      legacy: <FriendshipUser>[],
      requests: [
        if (incoming)
          CloseFriendRequest(id: 'id', person: person, incoming: true)
      ]
    );
  }

  @override
  Future<void> remove(String id) async {}
  @override
  Future<String> invite(String id) async {
    attempts.add(id);
    await write?.future;
    return 'outgoing';
  }

  final attempts = <String>[];
  @override
  Future<WatchlistSuggestion?> respond(
      String id, CloseFriendDecision decision) async {
    writes++;
    await write?.future;
    return null;
  }

  @override
  Future<RecommendationDecision> decide(
      String owner, WatchlistSuggestion item, bool accept) async {
    writes++;
    await write?.future;
    if (failure) throw StateError('offline');
    return (
      alreadySaved: true,
      movie: WatchlistMovie(
          id: 'movie', userId: owner, movieId: 348, movie: item.title),
      show: null
    );
  }
}

void main() {
  late DelayedService service;
  late ActionAuth auth;
  late CloseFriendsController state;
  setUp(() {
    service = DelayedService();
    auth = ActionAuth()..current = owner;
    state = CloseFriendsController(service: service)..sync(auth);
    addTearDown(auth.dispose);
    addTearDown(state.dispose);
  });
  test('batch skips the viewer, duplicate, pending and mutual friendships',
      () async {
    await state.loadMembers();
    final friend = FriendshipUser.fromJson(james);
    final selection = [
      friend,
      friend,
      FriendshipUser.fromJson(sophie),
      const FriendshipUser(id: 'viewer', username: 'Me')
    ];
    final result = await state.inviteMany(selection);
    expect(result?.sent, 1);
    expect(state.contains('j'), isFalse);
    expect(state.requestFor('j')?.incoming, isFalse);
    expect(await state.inviteMany(selection), isNull);
    expect(service.attempts, ['j']);
  });

  test(
      'switching accounts stops queued requests and ignores responses in flight',
      () async {
    await state.loadMembers();
    service.write = Completer();
    final users = [
      for (var i = 0; i < 8; i++)
        FriendshipUser(id: 'friend-$i', username: 'test$i')
    ];
    final sending = state.inviteMany(users);
    expect(service.attempts, hasLength(3));
    expect(await state.inviteMany(users), isNull);
    auth.current = account;
    state.sync(auth);
    service.write!.complete();
    expect(await sending, isNull);
    expect(service.attempts, hasLength(3));
    expect(state.outgoing, isEmpty);
    expect(state.busy, isFalse);
  });
  test(
      'duplicate taps are ignored, two credits preserve a single detailed saved film',
      () async {
    const original = WatchlistMovie(
        id: 'original',
        userId: 'viewer',
        movieId: 348,
        movie: WatchlistMovieDetails(id: 348, title: 'Alien', runtime: 117));
    auth.current = owner.copyWith(movieWatchlist: [original]);
    await state.loadInbox();
    final first = state.pending.first;
    service.write = Completer();
    final saving = state.decide(first, true);
    await state.decide(first, false);
    expect(service.writes, 1);
    expect(state.credits(false, 348), isEmpty);
    service.write!.complete();
    await saving;
    await state.decide(state.pending.single, true);
    expect(state.credits(false, 348).map((p) => p.label), ['Sophie', 'James']);
    expect(state.credits(false, 348).map((c) => c.note),
        ['From Sophie', 'From James']);
    expect(state.recommendedTitles(null), {(false, 348)});
    expect(state.credits(true, 348), isEmpty);
    expect(auth.current.movieWatchlist!.single, same(original));
    expect(auth.updates, 0);
  });
  test(
      'failed response keeps the card and a retry does not replace a partial library',
      () async {
    auth.current = account;
    state.sync(auth);
    await state.loadInbox();
    final film = state.pending.first;
    service.failure = true;
    await expectLater(state.decide(film, true), throwsStateError);
    expect(state.pending, contains(film));
    expect(state.answering, isNull);
    service.failure = false;
    await state.decide(film, true);
    expect(state.credits(false, 348).single.label, 'Sophie');
    expect(auth.current.movieWatchlist, isNull);
    expect(auth.activityVersion, 1);
  });
  test('account switch ignores both stale inbox reads and late writes',
      () async {
    service.read = Completer();
    final loading = state.loadInbox();
    auth.current = account;
    state.sync(auth);
    service.read!.complete([item(sophie, accepted: true)]);
    await loading;
    expect(state.inboxLoaded, false);
    expect(state.credits(false, 348), isEmpty);
    service.read = null;
    await state.loadInbox();
    service.write = Completer();
    final saving = state.decide(state.pending.first, true);
    auth.current = owner;
    state.sync(auth);
    service.write!.complete();
    expect(await saving, isNull);
    expect(state.pending, isEmpty);
    expect(state.credits(false, 348), isEmpty);
    expect(auth.activityVersion, 0);
    expect(auth.updates, 0);
  });
  test('revoking permission clears only that friend’s pending cards', () async {
    service.items.add(item(sophie, accepted: true));
    await state.loadMembers();
    await state.loadInbox();
    await state.remove(state.members.single);
    expect(state.members, isEmpty);
    expect(state.pending.single.sender.label, 'James');
    expect(state.credits(false, 348).single.label, 'Sophie');
    expect(state.recommendedTitles(null), isEmpty);
    await state.invite(FriendshipUser.fromJson(sophie));
    expect(state.recommendedTitles('s'), isEmpty);
    service.incoming = true;
    await state.loadMembers(refresh: true);
    await state.respond('id', 's', CloseFriendDecision.accept);
    expect(state.recommendedTitles('s'), {(false, 348)});
  });
  test('an old account cannot publish a late acceptance or answer twice',
      () async {
    service.incoming = true;
    await state.loadMembers();
    service.write = Completer();
    final accepting = state.respond('id', 's', CloseFriendDecision.accept);
    expect(await state.respond('id', 's', CloseFriendDecision.accept), false);
    expect(service.writes, 1);
    auth.current = account;
    state.sync(auth);
    service.write!.complete();
    expect(await accepting, false);
    expect(state.members, isEmpty);
    expect(state.incoming, isEmpty);
  });
}
