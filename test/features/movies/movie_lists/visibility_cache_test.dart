import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_lists_controller.dart';
import 'package:flixie_app/models/movie_list.dart';
import '../../../support/api_fixture.dart';

void main() {
  test(
      'a failed refresh cannot reopen old collaborators after a confirmed save',
      () async {
    const owner = 'friends-cache-fixture';
    var reads = 0;
    useApiFixture(MockClient((request) async {
      if (request.method == 'PATCH') {
        return http.Response(
            '{"id":"list","sharingNotificationsHandled":true}', 200);
      }
      reads++;
      if (reads == 2) return http.Response('{"error":"Unavailable"}', 400);
      final friend = reads == 1 ? 'old' : 'new';
      return http.Response(
          '[{"id":"list","name":"Alien","scope":"FRIENDS","collaborators":[{"id":"$friend"}]}]',
          200);
    }));
    final provider = MovieListsProvider(userId: owner);
    addTearDown(provider.dispose);
    await provider.loadLists();
    expect((await provider.listForEditing('list'))!.collaborators.single.id,
        'old');
    expect(
        await provider.renameList('list', 'Alien',
            scope: ListScope.friends, collaboratorIds: ['new']),
        MovieListEditReceipt.complete);
    expect(await provider.listForEditing('list'), isNull);
    expect(provider.error, isNotNull);
    expect((await provider.listForEditing('list'))!.collaborators.single.id,
        'new');
    expect(reads, 3);
  });

  test('a visibility write invalidates cached and in-flight overview reads',
      () async {
    const owner = 'visibility-cache-fixture';
    final reads = <Completer<http.Response>>[];
    useApiFixture(MockClient((request) {
      expect(request.method, 'GET');
      final read = Completer<http.Response>();
      reads.add(read);
      return read.future;
    }));
    final provider = MovieListsProvider(userId: owner);
    addTearDown(provider.dispose);
    final pending = provider.loadLists();
    await Future<void>.delayed(Duration.zero);
    MovieListsProvider.invalidateListMetadata(owner);
    final returning = provider.loadLists(); // Coalesces with the older request.
    reads[0].complete(http.Response(
        '[{"id":"list","name":"Alien","visibility":"FRIENDS"}]', 200));
    await Future<void>.delayed(Duration.zero);
    expect(provider.lists, isEmpty,
        reason: 'Do not publish the obsolete privacy badge');
    expect(reads, hasLength(2));
    reads[1].complete(http.Response(
        '[{"id":"list","name":"Alien","visibility":"PUBLIC"}]', 200));
    await Future.wait([pending, returning]);
    expect(provider.lists.single.visibility, 'PUBLIC');
    final cached = MovieListsProvider(userId: owner);
    expect(cached.lists.single.visibility, 'PUBLIC');
    cached.dispose();
    MovieListsProvider.invalidateListMetadata(owner);
    final afterWrite = MovieListsProvider(userId: owner);
    expect(afterWrite.lists, isEmpty);
    afterWrite.dispose();
  });
}
