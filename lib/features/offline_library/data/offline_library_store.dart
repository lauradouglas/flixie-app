import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models/offline_library_snapshot.dart';

/// Atomic, account/environment-scoped files. All operations share one queue, so
/// a logout delete cannot be overtaken by an older in-flight save.
class OfflineLibraryStore {
  OfflineLibraryStore({Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _directory;
  Future<void> _queue = Future.value();
  static const maxBytes = 16 * 1024 * 1024;

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<File> _file(String scope, String identity) async {
    final directory = await _directory();
    final key = sha256.convert(utf8.encode('$scope\n$identity')).toString();
    return File(p.join(directory.path, 'offline-library-v1', '$key.json'));
  }

  Future<OfflineLibrarySnapshot?> read(String scope, String identity) =>
      _serial(() async {
        if (kIsWeb) return null;
        try {
          final file = await _file(scope, identity);
          if (!await file.exists() || await file.length() > maxBytes) {
            return null;
          }
          final snapshot = OfflineLibrarySnapshot.fromJson(
              jsonDecode(await file.readAsString()) as Map<String, dynamic>);
          return snapshot.scope == scope && snapshot.identity == identity
              ? snapshot
              : null;
        } catch (_) {
          return null; // Missing, older and damaged copies never block authentication.
        }
      });

  Future<void> write(OfflineLibrarySnapshot snapshot,
          {required bool Function() isCurrent}) =>
      _serial(() async {
        if (kIsWeb || !isCurrent()) return;
        final bytes = utf8.encode(jsonEncode(snapshot.toJson()));
        if (bytes.length > maxBytes) {
          throw const FormatException('Saved library is too large');
        }
        final file = await _file(snapshot.scope, snapshot.identity);
        if (!isCurrent()) return;
        await file.parent.create(recursive: true);
        final pending = File(p.setExtension(file.path, '.pending'));
        await pending.writeAsBytes(bytes, flush: true);
        if (!isCurrent()) {
          await pending.delete();
          return;
        }
        await pending.rename(file.path);
      });

  Future<void> clear(String scope, String identity) => _serial(() async {
        if (kIsWeb) return;
        for (final file in [await _file(scope, identity)]) {
          if (await file.exists()) await file.delete();
          final pending = File(p.setExtension(file.path, '.pending'));
          if (await pending.exists()) await pending.delete();
        }
      });
}
