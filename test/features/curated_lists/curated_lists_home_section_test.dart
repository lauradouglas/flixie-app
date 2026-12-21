import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/curated_lists/data/curated_lists_service.dart';
import 'dart:convert';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import '../../support/api_fixture.dart';
import 'package:flixie_app/features/curated_lists/presentation/widgets/curated_lists_home_section.dart';

void main() {
  final now = DateTime.now();
  Map<String, dynamic> list(String id, int start, int end) => {
        'id': id,
        'title': id,
        'challengeStartsAt': now.add(Duration(days: start)).toIso8601String(),
        'challengeEndsAt': now.add(Duration(days: end)).toIso8601String()
      };
  test('a full fallback page of active lists does not start an archive scan',
      () async {
    final calls = <Uri>[];
    useApiFixture(MockClient((request) async {
      calls.add(request.url);
      return http.Response(
          jsonEncode({
            'items': calls.length == 1
                ? [list('Featured', -1, 5)]
                : List.generate(25, (i) => list('List $i', -2, 6))
          }),
          200);
    }));
    final rows = await const CuratedListsService().lists(homepage: true);
    expect(rows.single.title, 'Featured');
    expect(calls, hasLength(2));
    expect(calls.first.queryParameters['companion'], 'true');
  });
  for (final mode in ['empty', 'upcoming', 'active']) {
    testWidgets('$mode promotion controls Home and archive visibility',
        (t) async {
      var archiveReads = 0;
      useApiFixture(MockClient((request) async {
        final homepage = request.url.queryParameters['homepage'] == 'true';
        if (!homepage) archiveReads++;
        return http.Response(
            jsonEncode({
              'items': homepage
                  ? (mode == 'empty'
                      ? []
                      : [list('Featured', mode == 'active' ? -1 : 1, 5)])
                  : [list('Expired', -10, -5)]
            }),
            200);
      }));
      await t.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
              body: SingleChildScrollView(child: CuratedListsHomeSection()))));
      await t.pumpAndSettle();
      expect(find.text('Watch challenges'),
          mode == 'empty' ? findsNothing : findsOneWidget);
      expect(find.text('Expired'),
          mode == 'active' ? findsOneWidget : findsNothing);
      expect(archiveReads, mode == 'active' ? 1 : 0);
      expect(t.takeException(), isNull);
    });
  }
}
