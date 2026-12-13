import 'dart:async';
import 'dart:convert';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/rewatch_log_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets(
      'account change during release lookup prevents a stale watch sheet',
      (tester) async {
    final pending = Completer<http.Response>();
    var ownerIsCurrent = true, builds = 0;
    Future<void>? opening;
    MovieService().clearCache();
    ApiClient.useClientForTesting(MockClient((request) {
      expect(request.url.path, '/movies/id/965150');
      return pending.future;
    }));
    addTearDown(() {
      ApiClient.useClientForTesting(null);
      MovieService().clearCache();
    });
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => opening = showMovieWatchLogSheet<void>(
                        context: context,
                        movieId: 965150,
                        isCurrent: () => ownerIsCurrent,
                        builder: (_) {
                          builds++;
                          return const Text('Stale watch sheet');
                        }),
                    child: const Text('Watched'))))));
    await tester.tap(find.text('Watched'));
    await tester.pump();
    ownerIsCurrent = false;
    pending.complete(http.Response(
        jsonEncode({
          'id': 965150,
          'title': 'Aftersun',
          'releaseDate': '2022-01-01',
          'status': 'Released'
        }),
        200,
        headers: {'content-type': 'application/json'}));
    await opening;
    await tester.pumpAndSettle();
    expect(builds, 0);
    expect(find.text('Stale watch sheet'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
