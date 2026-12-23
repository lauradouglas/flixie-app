import 'dart:async';

import 'package:flixie_app/features/social/data/live_chat_pages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  for (final all in [false, true]) {
    test(
        'moving boundaries replace stale pages without partial totals (loadAll=$all)',
        () async {
      final sources = <int?, StreamController<ChatWindow<String, int>>>{};
      final emitted = <ChatPage<String>>[];
      final sub = liveChatPages<String, int>(
              watch: (after) => (sources[after] = StreamController()).stream,
              position: (id) => id,
              loadAll: all)
          .listen(emitted.add);
      sources[null]!.add((items: ['A', 'B'], next: 2));
      await flush();
      if (all) {
        expect(emitted, isEmpty);
      } else {
        expect(emitted.single.items, ['A', 'B']);
        expect(sources.length, 1);
        final load = emitted.single.loadMore!;
        load();
        load();
        await flush();
        expect(emitted.last.loading, isTrue);
      }
      expect(sources.length, 2);
      sources[2]!.add((items: ['C'], next: null));
      await flush();
      expect(emitted.last.items, ['A', 'B', 'C']);
      expect(emitted.last.loadMore, isNull);
      final before = emitted.length;
      sources[null]!.add((items: ['C', 'A'], next: 1));
      await flush();
      expect(sources[2]!.hasListener, isFalse);
      expect(emitted.length, before);
      sources[1]!.add((items: ['B'], next: null));
      await flush();
      expect(emitted.last.items, ['C', 'A', 'B']);
      sources[null]!.add((items: ['C'], next: null));
      await flush();
      expect(emitted.last.items, ['C']);
      expect(sources[1]!.hasListener, isFalse);
      await sub.cancel();
      for (final source in sources.values) {
        expect(source.hasListener, isFalse);
        await source.close();
      }
    });
  }
  test(
      'membership pages skip already ordered documents and locate chats without messages',
      () async {
    final cursors = <int?>[];
    final page = await liveChatPages<String, int>(
        position: (c) => c,
        watch: (cursor) {
          cursors.add(cursor);
          return Stream.value(cursor == 2
              ? (items: ['Empty chat'], next: null)
              : (items: <String>[], next: (cursor ?? 0) + 1));
        }).first;
    expect(cursors, [null, 1, 2]);
    expect(page.items, ['Empty chat']);
    expect(page.loadMore, isNull);
  });
  test('late footer callbacks cannot start a query after account change',
      () async {
    final events = <ChatPage<String>>[];
    var queries = 0;
    final sub = liveChatPages<String, int>(
        position: (id) => id,
        watch: (_) {
          queries++;
          return Stream.value((items: ['A'], next: 1));
        }).listen(events.add);
    await flush();
    await sub.cancel();
    events.single.loadMore!();
    expect(queries, 1);
  });
}
