import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/flixie_picks/data/pick_collection_store.dart';
import 'package:flixie_app/features/flixie_picks/data/pick_collection_service.dart';
import 'package:flixie_app/features/flixie_picks/presentation/controllers/pick_collection_controller.dart';
import 'package:flixie_app/features/flixie_picks/models/flixie_pick.dart';

final alien = FlixiePickFilm(
    id: 'alien',
    mediaId: 348,
    title: 'Alien',
    year: 1979,
    poster: 'arrival.jpg',
    paragraphs: const [],
    cue: '',
    source: Uri.parse('https://example.invalid'));
final arrival = FlixiePickFilm(
    id: 'arrival',
    mediaId: 329865,
    title: 'Arrival',
    year: 2016,
    poster: 'arrival.jpg',
    paragraphs: const [],
    cue: '',
    source: Uri.parse('https://example.invalid'));
final show = FlixiePickFilm(
    id: 'sharp',
    mediaId: 72750,
    title: 'Sharp Objects',
    year: 2018,
    mediaKind: 'show',
    paragraphs: const [],
    cue: '',
    source: Uri.parse('https://example.invalid'));
final post = FlixiePick(
    slug: 'fictional-film-night',
    title: 'A fictional film night',
    deck: '',
    byline: 'Fixture',
    readMinutes: 2,
    spoilerFree: true,
    coverFilmIds: const [],
    intro: const [],
    films: [alien, arrival, show],
    closingTitle: '',
    closing: '');

class Library extends PickCollectionService {
  final requests = <(String, String, String, int?, String)>[];
  final receipts = <String>{};
  bool loseReply = false;
  Completer<void>? gate;
  @override
  Future<void> save(String owner, FlixiePickFilm film, String choice,
      int? rating, String draftId) async {
    requests.add((owner, film.mediaKey, choice, rating, draftId));
    if (gate != null) await gate!.future;
    receipts.add(draftId);
    if (loseReply) {
      loseReply = false;
      throw StateError('Lost reply');
    }
  }
}

class RecordingStore extends PickCollectionStore {
  final checkpoints = <Map<String, dynamic>>[];

  @override
  Future<void> write(Map<String, dynamic> data) async {
    checkpoints.add(data['rows'] as Map<String, dynamic>);
    await super.write(data);
  }
}

class RecoveringStore extends PickCollectionStore {
  bool fail = true;
  @override
  Future<void> write(Map<String, dynamic> data) async {
    if (fail) {
      fail = false;
      throw StateError('Temporary device storage failure');
    }
    await super.write(data);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
      'signup retries a temporary device save failure without losing the selected film',
      () async {
    final store = RecoveringStore();
    final c = PickCollectionController(post, store: store);
    addTearDown(c.dispose);
    await c.load(null);
    await c.choose(alien, 'watched');
    expect(c.error, isNotNull);
    expect(await c.beginSignup(), true);
    expect(c.error, isNull);
    expect(c.selected, 1);
    final saved = await store.read();
    expect(saved!['pending'], true);
    expect((saved['rows'] as Map)[alien.mediaKey]['choice'], 'watched');
  });
  Future<(PickCollectionController, Library)> start([String? owner]) async {
    final api = Library();
    final controller = PickCollectionController(post, service: api);
    await controller.load(owner);
    addTearDown(controller.dispose);
    return (controller, api);
  }

  test(
      'guest selects all, keeps explicit watched score and restores without account writes',
      () async {
    final (c, api) = await start();
    await c.choose(alien, 'watched');
    await c.rate(alien, 8);
    await c.selectAll();
    expect(c.selected, 3);
    expect(c.row(alien).rating, 8);
    expect(api.requests, isEmpty);
    await c.choose(show, 'watched');
    expect(c.row(show).choice, 'watchlist');
    final (restored, _) = await start();
    expect(restored.row(alien).rating, 8);
    expect(restored.selected, 3);
    await restored.clear();
    expect(restored.selected, 0);
  });
  test(
      'signup binds only local selection and leaves explicit save for the reader',
      () async {
    final (guest, api) = await start();
    await guest.selectAll();
    expect(await guest.beginSignup(), true);
    final target =
        await PickCollectionStore.instance.claimPending('fictional-a');
    expect(target, '/picks/fictional-film-night/choose');
    expect(api.requests, isEmpty);
    final (member, library) = await start('fictional-a');
    expect(member.selected, 3);
    await member.save(
        actor: 'fictional-a', active: () => true, watchlist: {}, watched: {});
    expect(library.requests.map((r) => r.$2),
        ['movie:348', 'movie:329865', 'show:72750']);
    expect(member.complete, true);
  });
  test(
      'each new draft checkpoints the previous success and the last save survives restart',
      () async {
    final store = RecordingStore();
    final api = Library();
    final c = PickCollectionController(post, store: store, service: api);
    addTearDown(c.dispose);
    await c.load('fictional-a');
    await c.selectAll();
    store.checkpoints.clear();
    await c.save(
        actor: 'fictional-a', active: () => true, watchlist: {}, watched: {});
    expect(store.checkpoints, hasLength(4));
    for (var i = 0; i < api.requests.length; i++) {
      final key = api.requests[i].$2;
      expect(store.checkpoints[i][key]['attempted'], true);
      expect(store.checkpoints[i][key]['draftId'], api.requests[i].$5);
      expect(store.checkpoints[i + 1][key]['done'], true);
    }
    final (restored, _) = await start('fictional-a');
    expect(restored.saved, 3);
  });
  test(
      'lost reply retry uses identical watch payload and skips acknowledged titles',
      () async {
    final (c, api) = await start('fictional-a');
    await c.choose(alien, 'watched');
    await c.rate(alien, 8);
    await c.choose(arrival, 'watchlist');
    api.loseReply = true;
    await c.save(
        actor: 'fictional-a', active: () => true, watchlist: {}, watched: {});
    expect(c.error, isNotNull);
    expect(c.row(alien).attempted, true);
    await c.rate(alien, 2);
    expect(c.row(alien).rating, 8);
    await c.save(
        actor: 'fictional-a', active: () => true, watchlist: {}, watched: {});
    expect(api.requests[0], api.requests[1]);
    expect(api.receipts, hasLength(2));
    expect(c.saved, 2);
    await c.save(
        actor: 'fictional-a', active: () => true, watchlist: {}, watched: {});
    expect(api.requests, hasLength(3));
  });
  test(
      'existing diary and Watchlist entries retain their ratings without duplicate writes',
      () async {
    final (c, api) = await start('fictional-a');
    await c.choose(alien, 'watched');
    await c.selectAll();
    await c.save(
        actor: 'fictional-a',
        active: () => true,
        watchlist: {'movie:329865', 'show:72750'},
        watched: {'movie:348'});
    expect(api.requests, isEmpty);
    expect(c.saved, 3);
  });
  test('double taps serialize and an account change stops the next title',
      () async {
    final (c, api) = await start('fictional-a');
    await c.selectAll();
    var active = true;
    api.gate = Completer<void>();
    final save = c.save(
        actor: 'fictional-a', active: () => active, watchlist: {}, watched: {});
    await Future<void>.delayed(Duration.zero);
    await c.save(
        actor: 'fictional-a', active: () => active, watchlist: {}, watched: {});
    active = false;
    api.gate!.complete();
    await save;
    expect(api.requests, hasLength(1));
    expect(c.saved, 0);
    expect(
        await PickCollectionStore.instance.claimPending('fictional-b'), isNull);
    final (other, _) = await start('fictional-b');
    expect(other.selected, 0);
  });
  test(
      'account-bound choices clear on signout; guest choices survive cancelled signup',
      () async {
    final (c, _) = await start();
    await c.selectAll();
    await c.beginSignup();
    await PickCollectionStore.instance.clearAccount();
    expect(await PickCollectionStore.instance.read(), isNotNull);
    await PickCollectionStore.instance.claimPending('fictional-a');
    await PickCollectionStore.instance.clearAccount();
    expect(await PickCollectionStore.instance.read(), isNull);
  });
  test('expired or malformed selections are discarded', () async {
    final (c, _) = await start();
    await c.selectAll();
    await PickCollectionStore.instance.write({...c.data, 'expires': 1});
    expect(await PickCollectionStore.instance.read(), isNull);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PickCollectionStore.key, '{broken');
    expect(await PickCollectionStore.instance.read(), isNull);
  });
}
