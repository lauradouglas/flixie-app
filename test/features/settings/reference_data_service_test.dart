import 'dart:convert';

import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/api/reference_catalogue.dart';
import 'package:flixie_app/features/profile/data/avatar_service.dart';
import 'package:flixie_app/features/settings/data/reference_data_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    ApiClient.useClientForTesting(null);
    ApiClient.setToken(null);
  });

  test(
      'reopening settings and the avatar picker shares one read per catalogue and session',
      () async {
    final calls = <String, int>{};
    final fixtures = {
      '/utils/languages': [
        {'id': 1, 'name': 'English'}
      ],
      '/utils/countries': [
        {'id': 1, 'name': 'United Kingdom', 'abbreviation': 'GB'}
      ],
      '/utils/genres': [
        {'id': 18, 'name': 'Drama'}
      ],
      '/utils/colors': [
        {'id': 1, 'name': 'White', 'hexCode': '#ffffff'}
      ],
      '/utils/watch-providers': {
        'watchProviders': [
          {'id': 8, 'providerName': 'Netflix'}
        ]
      },
      '/avatars': {
        'avatars': [
          {
            'id': 1,
            'key': 'pip',
            'displayName': 'Pip',
            'storagePath': 'avatars/pip'
          }
        ]
      },
    };
    ApiClient.useClientForTesting(MockClient((request) async {
      final key = request.url.path;
      calls[key] = (calls[key] ?? 0) + 1;
      return http.Response(jsonEncode(fixtures[key]), 200);
    }));
    for (var i = 0; i < 2; i++) {
      expect(
          (await ReferenceDataService.getLanguages()).single.name, 'English');
      expect((await ReferenceDataService.getCountries()).single.abbreviation,
          'GB');
      expect((await ReferenceDataService.getGenres()).single.name, 'Drama');
      expect((await ReferenceDataService.getColors()).single.name, 'White');
      expect((await ReferenceDataService.getWatchProviders()).single.id, 8);
      expect((await AvatarService.getAvatars()).single.key, 'pip');
    }
    expect(calls, {for (final path in fixtures.keys) path: 1});
    ApiClient.setToken(null);
    await AvatarService.getAvatars();
    expect(calls['/avatars'], 2);
  });

  test(
      'in-flight catalogue reads coalesce, expire, and recover from empty or failed responses',
      () async {
    var now = DateTime(2026);
    var calls = 0;
    final catalogue = ReferenceCatalogue<int>(() async {
      if (++calls == 1) throw StateError('offline');
      if (calls == 2) return [];
      return [calls];
    }, now: () => now);
    final first = catalogue.read();
    expect(catalogue.read(), same(first));
    await expectLater(first, throwsStateError);
    expect(await catalogue.read(), isEmpty);
    final rows = await catalogue.read();
    expect(rows, [3]);
    expect(rows.clear, throwsUnsupportedError);
    now = now.add(const Duration(minutes: 59));
    expect(await catalogue.read(), same(rows));
    now = now.add(const Duration(minutes: 1));
    expect(await catalogue.read(), [4]);
  });
}
