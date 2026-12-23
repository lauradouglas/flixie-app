import 'dart:async';

/// Each page keeps its own Firestore subscription. If the last document moves,
/// only subscriptions whose exclusive cursor has changed need replacing.
class ChatPage<T> {
  const ChatPage(this.items, {this.loadMore, this.loading = false});
  final List<T> items;
  final void Function()? loadMore;
  final bool loading;
}

typedef ChatWindow<T, C> = ({List<T> items, C? next});

Stream<ChatPage<T>> liveChatPages<T, C extends Object>({
  required Stream<ChatWindow<T, C>> Function(C? cursor) watch,
  required Object Function(C) position,
  bool loadAll = false,
}) {
  final pages = <ChatWindow<T, C>>[];
  final listeners = <StreamSubscription<ChatWindow<T, C>>>[];
  late final StreamController<ChatPage<T>> output;
  var revision = 0;
  var depth = 1;
  var cancelled = false;

  List<T> items() => [for (final page in pages) ...page.items];

  void listen(C? cursor) {
    final index = listeners.length;
    late final StreamSubscription<ChatWindow<T, C>> subscription;
    subscription = watch(cursor).listen((page) {
      if (cancelled ||
          index >= listeners.length ||
          listeners[index] != subscription) {
        return;
      }
      if (index == pages.length) {
        pages.add(page);
      } else {
        final old = pages[index].next;
        final next = page.next;
        if ((old == null ? null : position(old)) !=
            (next == null ? null : position(next))) {
          while (listeners.length > index + 1) {
            listeners.removeLast().cancel();
          }
          pages.length = index + 1;
        }
        pages[index] = page;
      }
      // Publish complete badge totals only. A moving cursor can otherwise
      // momentarily clear every unread chat on the next page.
      if (listeners.length != pages.length) return;
      final next = pages.last.next;
      if (next != null &&
          (loadAll || pages.length < depth || pages.last.items.isEmpty)) {
        listen(next);
        return;
      }
      final current = items();
      final version = ++revision;
      void loadMore() {
        if (cancelled ||
            next == null ||
            listeners.length != pages.length ||
            revision != version) {
          return;
        }
        depth = pages.length + 1;
        output.add(ChatPage(current, loading: true));
        listen(next);
      }

      output.add(ChatPage(current, loadMore: next == null ? null : loadMore));
    }, onError: (Object error, StackTrace trace) {
      if (!cancelled &&
          index < listeners.length &&
          listeners[index] == subscription) {
        output.addError(error, trace);
      }
    });
    listeners.add(subscription);
  }

  output = StreamController<ChatPage<T>>(
    onListen: () => listen(null),
    onCancel: () async {
      cancelled = true;
      await Future.wait(listeners.map((s) => s.cancel()));
    },
  );
  return output.stream;
}
