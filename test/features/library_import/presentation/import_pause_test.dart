import 'dart:async';

import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/library_import/data/library_import_controller.dart';
import 'package:flixie_app/features/library_import/data/library_import_models.dart';
import 'package:flixie_app/features/library_import/presentation/library_import_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../data/import_test_support.dart';

void main() {
  testWidgets(
      'pause finishes this batch and resume imports only the remaining titles',
      (tester) async {
    final release = Completer<void>();
    final calls = <int>[];
    final controller = LibraryImportController(
        userId: 'fixture',
        isCurrentUser: () => true,
        store: MemoryImportStore(),
        request: (action, body) async {
          final rows = body['rows'] as List;
          calls.add(rows.first['id']);
          if (calls.length == 1) await release.future;
          return {
            'results': List.filled(rows.length, {'watchlist': 'added'})
          };
        });
    addTearDown(controller.dispose);
    await controller.setData(LibraryImportData([
      for (var id = 1; id <= 30; id++)
        LibraryImportRow(title: 'Alien $id', source: 'IMDb', watchlist: true)
          ..status = 'ready'
          ..match = {'id': id, 'mediaType': 'movie', 'title': 'Alien $id'},
    ], []));
    await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        home: LibraryImportScreen(controller: controller)));
    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
    }

    await tap('Import 30 titles');
    expect(calls, [1]);
    await tap('Pause');
    expect(find.text('Pausing after this batch…'), findsOneWidget);
    release.complete();
    await tester.pumpAndSettle();
    expect(controller.doneCount, 25);
    expect(calls, [1]);
    await tap('Import remaining titles (5)');
    await tester.pumpAndSettle();
    expect(calls, [1, 26]);
    expect(find.textContaining('30 titles processed'), findsOneWidget);
    expect(controller.readyCount, 0);
    expect(tester.takeException(), isNull);
  });
}
