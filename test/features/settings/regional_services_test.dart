import 'dart:convert';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/settings/presentation/widgets/watch_providers_sheet.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/api_fixture.dart';
import '../../watchlist_screen_states_test.dart' show ScreenAuth;

class _CanadianViewer extends ScreenAuth {
  @override
  User get dbUser => super.dbUser.copyWith(
      countryId: 2, country: {'abbreviation': 'CA', 'name': 'Canada'});

  @override
  void updateCachedUserWatchProviderIds(Iterable<int> providerIds) {
    services = providerIds.toSet();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final remove in [false, true]) {
    testWidgets(
        'Settings keeps the regional order and ${remove ? "removes" : "preserves"} a previously saved service',
        (tester) async {
      final viewer = _CanadianViewer();
      final requests = <String>[];
      List<dynamic>? saved;
      useApiFixture(MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        if (request.method == 'PUT') {
          saved = jsonDecode(request.body)['watchProviderIds'];
          return http.Response('{}', 200);
        }
        final regional = request.url.path == '/utils/streaming-providers/2';
        return http.Response(
            jsonEncode(regional
                ? {
                    'countryId': 2,
                    'region': 'CA',
                    'watchProviders': [
                      {'id': 8, 'providerName': 'Netflix'},
                      {'id': 230, 'providerName': 'Crave'},
                      {'id': 230, 'providerName': 'Duplicate'},
                    ]
                  }
                : {
                    'watchProviders': [
                      {'id': 38, 'providerName': 'BBC iPlayer'}
                    ]
                  }),
            200,
            headers: {'content-type': 'application/json'});
      }));
      await _open(tester, viewer);
      expect(
          requests,
          unorderedEquals([
            'GET /users/viewer/watch-providers',
            'GET /utils/streaming-providers/2'
          ]));
      expect(find.text('Duplicate'), findsNothing);
      expect(tester.getTopLeft(find.text('Netflix')).dy,
          lessThan(tester.getTopLeft(find.text('Crave')).dy));
      expect(find.textContaining('Previously saved'), findsOneWidget);
      if (remove) {
        await tester.ensureVisible(find.text('BBC iPlayer'));
        await tester.tap(find.text('BBC iPlayer'));
        await tester.pump();
      }
      await tester.ensureVisible(find.text('Crave'));
      await tester.tap(find.text('Crave'));
      await tester.pump();
      await tester.tap(find.text('Save Providers'));
      await tester.pumpAndSettle();
      expect(saved, unorderedEquals([230, if (!remove) 38]));
      expect(viewer.services, unorderedEquals(saved!));
      expect(find.byType(WatchProvidersSheet), findsNothing);
    });
  }

  testWidgets('a different market cannot replace saved services',
      (tester) async {
    final writes = <String>[];
    useApiFixture(MockClient((request) async {
      if (request.method != 'GET') writes.add(request.body);
      return http.Response(
          jsonEncode({
            'countryId': 2,
            'region': 'US',
            'watchProviders': [
              {'id': 15, 'providerName': 'Hulu'}
            ]
          }),
          200,
          headers: {'content-type': 'application/json'});
    }));
    await _open(tester, _CanadianViewer());
    expect(find.textContaining('Retry'), findsOneWidget);
    expect(find.text('Hulu'), findsNothing);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Save Providers'))
            .onPressed,
        isNull);
    expect(writes, isEmpty);
  });
}

Future<void> _open(WidgetTester tester, AuthProvider viewer) async {
  await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
    value: viewer,
    child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showWatchProvidersSetup(context),
                    child: const Text('Edit'))))),
  ));
  await tester.tap(find.text('Edit'));
  await tester.pumpAndSettle();
}
