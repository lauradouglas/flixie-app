import 'dart:async';

import 'package:flixie_app/features/profile/data/avatar_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'shared reads retry transient errors and forget old and signed-out paths',
      () async {
    var calls = 0;
    final resolver = AvatarUrlResolver(loader: (path) async {
      if (++calls == 1) throw StateError('offline');
      return '$path/$calls';
    });
    final first = resolver.resolve('pip');
    expect(resolver.resolve('pip'), same(first));
    await expectLater(first, throwsStateError);
    expect(await resolver.resolve('pip'), 'pip/2');
    for (var i = 0; i < 200; i++) {
      await resolver.resolve('other-$i');
    }
    expect(await resolver.resolve('pip'), 'pip/203');
    resolver.clear();
    expect(await resolver.resolve('pip'), 'pip/204');
  });

  test('late errors leave the newer avatar cached', () async {
    final old = Completer<String>();
    var calls = 0;
    final resolver = AvatarUrlResolver(
        loader: (_) => ++calls == 1 ? old.future : Future.value('new'));
    final failed = expectLater(resolver.resolve('pip'), throwsStateError);
    expect(await resolver.resolve('pip', retry: true), 'new');
    old.completeError(StateError('timeout'));
    await failed;
    expect(await resolver.resolve('pip'), 'new');
    expect(calls, 2);
  });
}
