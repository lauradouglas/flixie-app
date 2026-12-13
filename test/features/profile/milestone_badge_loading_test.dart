import 'dart:async';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/profile/data/milestone_badge_cache.dart';
import 'package:flixie_app/features/profile/data/milestone_badge_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response badgeResult({int? order = 0}) => http.Response(
    '{"badges":[{"id":"films_50","target":50,"metal":"bronze",'
    '"label":"50 films","earned":true,"displayOrder":$order}]}',
    200);

void main() {
  final cache = MilestoneBadgeCache.instance;
  const service = MilestoneBadgeService();
  setUp(() => cache.useOwner('fictional-casey'));
  tearDown(() {
    cache.clear();
    ApiClient.useClientForTesting(null);
  });

  test('profile joins warming and reopening reuses its own earned badges',
      () async {
    final pending = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((_) {
      reads++;
      return pending.future;
    }));
    final warm = service.warm('fictional-casey');
    final open = service.load('fictional-casey');
    pending.complete(badgeResult());
    await warm;
    expect((await open).single.earned, isTrue);
    expect((await service.load('fictional-casey')).single.displayOrder, 0);
    expect(reads, 1);
    cache.invalidate();
    await service.load('fictional-casey');
    expect(reads, 2, reason: 'activity changes recheck earned awards');
  });

  test('failed background reads stay optional and profile opening retries',
      () async {
    var reads = 0;
    ApiClient.useClientForTesting(MockClient(
        (_) async => ++reads == 1 ? http.Response('{}', 503) : badgeResult()));
    await service.warm('fictional-casey');
    expect((await service.load('fictional-casey')).single.id, 'films_50');
    expect(reads, 2);
  });

  test('friend profiles recheck permissions on every read', () async {
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((_) async {
      reads++;
      return badgeResult();
    }));
    await service.load('fictional-robin');
    await service.load('fictional-robin');
    expect(reads, 2);
  });

  test(
      'activity during warming starts a fresh read and rejects the late result',
      () async {
    final old = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((_) {
      reads++;
      return reads == 1 ? old.future : Future.value(badgeResult(order: null));
    }));
    final warm = service.warm('fictional-casey');
    cache.invalidate();
    expect((await service.load('fictional-casey')).single.displayOrder, isNull);
    old.complete(badgeResult());
    await warm;
    expect((await service.load('fictional-casey')).single.displayOrder, isNull);
    expect(reads, 2);
  });

  test('logout and switching back reject old account responses', () async {
    final old = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((_) {
      reads++;
      return reads == 1 ? old.future : Future.value(badgeResult(order: null));
    }));
    final warm = service.warm('fictional-casey');
    cache.clear();
    cache.useOwner('fictional-robin');
    await service.load('fictional-robin');
    cache.useOwner('fictional-casey');
    old.complete(badgeResult());
    await warm;
    expect((await service.load('fictional-casey')).single.displayOrder, isNull);
    expect(reads, 3);
  });

  test('saved selection replaces warming; late GET cannot restore old badges',
      () async {
    final old = Completer<http.Response>();
    var reads = 0;
    ApiClient.useClientForTesting(MockClient((request) {
      if (request.method == 'PUT') {
        return Future.value(badgeResult(order: null));
      }
      reads++;
      return old.future;
    }));
    final warm = service.warm('fictional-casey');
    await service.save('fictional-casey', []);
    old.complete(badgeResult());
    await warm;
    expect((await service.load('fictional-casey')).single.displayOrder, isNull);
    expect(reads, 1);
  });
}
