import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flixie_app/features/library_import/data/library_import_store.dart';

/// Use the real journal in isolation, including across controller recreation.
Directory useImportDirectory() {
  final directory = Directory.systemTemp.createTempSync('flixie-import-test-');
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (_) async => directory.path);
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    directory.deleteSync(recursive: true);
  });
  return directory;
}

/// Widget tests run in fake time, without filesystem access.
class MemoryImportStore extends LibraryImportStore {
  MemoryImportStore([super.userId = 'empty']);
  ImportPreview? preview;
  @override
  Future<ImportPreview?> read() async => preview;
  @override
  Future<void> replace(ImportPreview value) async => preview = value;
  @override
  Future<void> checkpoint(ImportPreview value, List<int> changed) async =>
      preview = value;
  @override
  Future<void> clear() async => preview = null;
}
