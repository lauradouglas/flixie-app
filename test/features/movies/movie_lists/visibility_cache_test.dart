import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/features/movies/presentation/controllers/movie_lists_controller.dart';
import '../../../support/api_fixture.dart';

void main() {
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
