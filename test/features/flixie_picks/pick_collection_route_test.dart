import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/flixie_picks/presentation/pages/pick_collection_page.dart';

void main() {
  testWidgets('a failed public post retains retry and a usable back route',
      (tester) async {
    ApiClient.useClientForTesting(MockClient((request) async {
      expect(request.method, 'GET');
      return http.Response('{"error":"fixture outage"}', 503);
    }));
    final router = GoRouter(
        initialLocation: '/picks/fictional-film-night/choose',
        routes: [
          GoRoute(
              path: '/picks/fictional-film-night',
              builder: (_, __) =>
                  const Scaffold(body: Text('Article fixture'))),
          GoRoute(
              path: '/picks/fictional-film-night/choose',
              builder: (_, __) =>
                  const PickCollectionPage(slug: 'fictional-film-night')),
        ]);
    try {
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('Choose titles'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Article fixture'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      ApiClient.useClientForTesting(null);
    }
  });
}
