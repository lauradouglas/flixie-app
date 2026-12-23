import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'library_import_models.dart';

typedef ImportPreview = ({
  LibraryImportData data,
  bool includeRatings,
  bool includeWatchlist,
});

/// After the revision and initial preview, each line checkpoints only
/// changed rows and the current options. Never send the full graph to a worker
/// to write a delta, even by capturing it in a closure.
class LibraryImportStore {
  LibraryImportStore(this.userId, {Future<Directory> Function()? directory})
      : _directory = directory ?? getApplicationSupportDirectory;

  final String userId;
  final Future<Directory> Function() _directory;
  String get _legacyKey => 'library_import_v1_$userId';
  String? _revision;
  File? _file;

  // Serialise across controllers too, including a quick sign-out and re-entry.
  static Future<void> _tail = Future.value();
  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<File> _journal() async {
    final cached = _file;
    if (cached != null) return cached;
    final key = sha256.convert(utf8.encode(userId));
    return _file = File(
        p.join((await _directory()).path, 'library-import-v2', '$key.jsonl'));
  }

  Future<ImportPreview?> read() => _serial(() async {
        final prefs = await SharedPreferences.getInstance();
        final legacy = prefs.getString(_legacyKey);
        if (!kIsWeb) {
          final file = await _journal();
          if (await file.exists()) {
            final (revision, preview) = await compute(_restore, file.path);
            _revision = revision;
            if (legacy != null) await prefs.remove(_legacyKey);
            return preview;
          }
        }
        if (legacy == null) return null;
        final preview = await compute(_decodePreview, legacy);
        if (!kIsWeb) await _replace(preview);
        return preview;
      });

  Future<void> replace(ImportPreview preview) =>
      _serial(() => _replace(preview));

  Future<void> _replace(ImportPreview preview) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      // The web build has no application-support directory.
      if (!await prefs.setString(_legacyKey, _encodePreview(preview))) {
        throw StateError('Unable to save import progress.');
      }
      return;
    }
    final file = await _journal();
    final revision = jsonEncode(const Uuid().v4());
    await compute(_writePreview, (file.path, revision, preview));
    _revision = revision;
    // Only retire a legacy copy once the new preview is durable.
    if (prefs.containsKey(_legacyKey)) await prefs.remove(_legacyKey);
  }

  Future<void> checkpoint(ImportPreview preview, List<int> changed) =>
      _serial(() async {
        if (kIsWeb) return _replace(preview);
        final revision = _revision;
        if (revision == null) throw StateError('Missing import preview.');
        final rows = <String, dynamic>{};
        for (final i in changed) {
          final row = preview.data.rows[i];
          rows['$i'] = {
            'status': row.status,
            if (row.status == 'done')
              'result': row.result
            else ...{
              'match': row.match,
              'candidates': row.candidates,
            }
          };
        }
        await compute(_append, (
          (await _journal()).path,
          revision,
          rows,
          preview.includeRatings,
          preview.includeWatchlist,
        ));
      });

  Future<void> clear() => _serial(() async {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey(_legacyKey) && !await prefs.remove(_legacyKey)) {
          throw StateError('Unable to clear import progress.');
        }
        if (kIsWeb) return;
        final file = await _journal();
        for (final target in [file, File('${file.path}.tmp')]) {
          if (await target.exists()) await target.delete();
        }
        _revision = null;
      });

  static String _encodePreview(ImportPreview preview) => jsonEncode({
        ...preview.data.toJson(),
        'includeRatings': preview.includeRatings,
        'includeWatchlist': preview.includeWatchlist,
      });

  static ImportPreview _decodePreview(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (
      data: LibraryImportData.fromJson(json),
      includeRatings: json['includeRatings'] as bool? ?? true,
      includeWatchlist: json['includeWatchlist'] as bool? ?? true,
    );
  }

  static void _writePreview((String, String, ImportPreview) input) {
    final (path, revision, preview) = input;
    final tmp = File('$path.tmp');
    tmp.parent.createSync(recursive: true);
    tmp.writeAsStringSync('$revision\n${_encodePreview(preview)}\n',
        flush: true);
    tmp.renameSync(path);
  }

  static void _append(
      (String, String, Map<String, dynamic>, bool, bool) input) {
    final (path, revision, changes, ratings, watchlist) = input;
    final file = File(path);
    final handle = file.openSync();
    try {
      if (ascii.decode(handle.readSync(revision.length)) != revision) {
        throw StateError('This preview was replaced.');
      }
    } finally {
      handle.closeSync();
    }
    final line = jsonEncode({
      'includeRatings': ratings,
      'includeWatchlist': watchlist,
      'changes': changes,
    });
    final journal = file.openSync(mode: FileMode.append);
    final start = journal.lengthSync();
    try {
      journal.writeStringSync('$line\n');
      journal.flushSync();
    } catch (_) {
      journal.truncateSync(start);
      rethrow;
    } finally {
      journal.closeSync();
    }
  }

  // Ignore an interrupted final append, even if it ended mid-UTF-8 character.
  // Find its boundary before streaming a potentially large journal.
  static int _completeLength(File file) {
    final handle = file.openSync();
    try {
      var end = handle.lengthSync();
      while (end > 0) {
        final start = end > 8192 ? end - 8192 : 0;
        handle.setPositionSync(start);
        final newline = handle.readSync(end - start).lastIndexOf(10);
        if (newline >= 0) return start + newline + 1;
        end = start;
      }
      throw const FormatException('Missing import preview');
    } finally {
      handle.closeSync();
    }
  }

  static Future<(String, ImportPreview)> _restore(String path) async {
    final file = File(path);
    final end = _completeLength(file);
    final lines = file
        .openRead(0, end)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    String? revision;
    ImportPreview? preview;
    await for (final line in lines) {
      if (revision == null) {
        revision = line;
      } else if (preview == null) {
        preview = _decodePreview(line);
      } else {
        final delta = jsonDecode(line) as Map<String, dynamic>;
        for (final entry
            in (delta['changes'] as Map<String, dynamic>).entries) {
          final row = preview.data.rows[int.parse(entry.key)];
          final fields = entry.value as Map<String, dynamic>;
          row.status = fields['status'] as String;
          if (row.status == 'done') {
            row.result = fields['result'] as Map<String, dynamic>;
          } else {
            row.match = fields['match'] as Map<String, dynamic>?;
            row.candidates =
                List<Map<String, dynamic>>.from(fields['candidates'] as List);
          }
        }
        preview = (
          data: preview.data,
          includeRatings: delta['includeRatings'] as bool,
          includeWatchlist: delta['includeWatchlist'] as bool,
        );
      }
    }
    if (revision == null || preview == null) {
      throw const FormatException('Incomplete import preview');
    }
    if (end < file.lengthSync()) {
      final journal = file.openSync(mode: FileMode.append);
      try {
        journal.truncateSync(end);
      } finally {
        journal.closeSync();
      }
    }
    return (revision, preview);
  }
}
