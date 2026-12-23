import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/authentication/data/setup_service.dart';

class RejectingPreferences extends InMemorySharedPreferencesStore {
  RejectingPreferences(super.data) : super.withData();
  @override
  Future<bool> remove(String key) async => false;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const alien = SetupTitle(348, 'Alien', '/alien.jpg');
  const show = SetupTitle(348, 'A show', '/show.jpg', isShow: true);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('picks survive store recreation, distinguish movie/show, and remove',
      () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    await store.toggle(show);
    expect((await GuestWatchlistStore().read()).map((p) => p.key),
        ['movie:348', 'show:348']);
    expect(await store.toggle(alien), false);
    expect((await store.read()).single.name, 'A show');
  });
  test('partial save retains unacknowledged picks for retry', () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    await store.toggle(show);
    final saved = <String>[];
    await expectLater(
        store.merge(
            active: () => true,
            save: (p) async {
              if (p.isShow) throw StateError('offline');
              saved.add(p.key);
            }),
        throwsStateError);
    expect((await store.read()).single.key, show.key);
    await store.merge(active: () => true, save: (p) async => saved.add(p.key));
    expect(await store.read(), isEmpty);
    expect(saved, [alien.key, show.key]);
    expect(
        (await SharedPreferences.getInstance())
            .containsKey(GuestWatchlistStore.storageKey),
        isFalse);
    expect(store.homeKeys, isEmpty);
  });
  test('merge bounds in-flight saves, keeps order and publishes one update',
      () async {
    final store = GuestWatchlistStore();
    for (var id = 0; id < 10; id++) {
      await store.toggle(SetupTitle(id, 'Alien $id', null));
    }
    var updates = 0, active = 0, peak = 0;
    store.addListener(() => updates++);
    final saved = await store.merge(
        active: () => true,
        save: (pick) async {
          active++;
          if (active > peak) peak = active;
          await Future<void>.delayed(Duration(milliseconds: 4 - pick.id % 4));
          active--;
        });
    expect(peak, 4);
    expect(updates, 1);
    expect(saved.map((p) => p.id), List.generate(10, (i) => i));
    expect(await store.read(), isEmpty);
  });

  test('failed wave waits for other saves and leaves later picks for retry',
      () async {
    final store = GuestWatchlistStore();
    for (var id = 0; id < 6; id++) {
      await store.toggle(SetupTitle(id, 'Alien $id', null));
    }
    final calls = <int>[];
    await expectLater(
        store.merge(
            active: () => true,
            save: (pick) async {
              calls.add(pick.id);
              if (pick.id == 1) throw StateError('offline');
              await Future<void>.delayed(Duration.zero);
            }),
        throwsStateError);
    expect(calls, [0, 1, 2, 3]);
    expect((await store.read()).map((p) => p.id), [1, 4, 5]);
  });

  test('account switch retains pick even after late successful response',
      () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    var active = true;
    await expectLater(
        store.merge(
            active: () => active,
            save: (_) async {
              active = false;
            }),
        throwsStateError);
    expect((await store.read()).single.key, alien.key);
  });
  test('cancelled signup never changes durable picks', () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    expect((await GuestWatchlistStore().read()).single.key, alien.key);
  });
  test('concurrent additions are serialized without losing a pick', () async {
    final store = GuestWatchlistStore();
    await Future.wait([store.toggle(alien), store.toggle(show)]);
    expect(await store.read(), hasLength(2));
  });
  test('failed disk removal preserves pick in the preferences cache', () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    final prefs = await SharedPreferences.getInstance();
    final platform = SharedPreferencesStorePlatform.instance;
    SharedPreferencesStorePlatform.instance = RejectingPreferences({
      'flutter.${GuestWatchlistStore.storageKey}':
          prefs.getString(GuestWatchlistStore.storageKey)!,
    });
    addTearDown(() => SharedPreferencesStorePlatform.instance = platform);
    await expectLater(store.remove(alien.key), throwsStateError);
    expect((await store.read()).single.key, alien.key);
  });
  test('repeated remove cannot add a title back', () async {
    final store = GuestWatchlistStore();
    await store.toggle(alien);
    await Future.wait([store.remove(alien.key), store.remove(alien.key)]);
    expect(await store.read(), isEmpty);
  });
}
