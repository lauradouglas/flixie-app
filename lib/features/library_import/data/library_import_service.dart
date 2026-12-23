import 'package:flixie_app/core/api/api_client.dart';

typedef ImportRequest = Future<Map<String, dynamic>> Function(
    String action, Map<String, dynamic> body);

class LibraryImportService {
  LibraryImportService(this.userId, {ImportRequest? request})
      : _request = request ?? _send;

  final String userId;
  final ImportRequest _request;
  static const batchSize = 25;
  final _unsupported = <String>{};

  static Future<Map<String, dynamic>> _send(
          String action, Map<String, dynamic> body) async =>
      Map<String, dynamic>.from(await ApiClient.post(
          '/users/me/library-import/$action',
          body: body,
          timeout: Duration(seconds: action == 'resolve' ? 15 : 90),
          logRequestBody: false));

  Future<Map<String, dynamic>> single(
          String action, Map<String, dynamic> row) =>
      _request(action, {...row, 'userId': userId});

  /// Null slots are unacknowledged rows. A missing batch route is the only
  /// reason to fall back to the existing API. Never replay an ambiguous POST.
  Future<List<Map<String, dynamic>?>> process(
      String action, List<Map<String, dynamic>> rows,
      {required bool Function() stopped}) async {
    if (rows.length > 2 && !_unsupported.contains(action)) {
      try {
        final response =
            await _request('$action-batch', {'userId': userId, 'rows': rows});
        final results = response['results'];
        if (results is! List || results.length != rows.length) {
          throw const FormatException('Incomplete import response.');
        }
        return [
          for (final result in results)
            result is Map<String, dynamic> ? result : null,
        ];
      } on ApiException catch (error) {
        if (error.statusCode != 404 && error.statusCode != 405) rethrow;
        _unsupported.add(action);
      }
    }
    // Keep fine-grained pause behaviour on tiny imports and older servers.
    final results = <Map<String, dynamic>?>[];
    for (final row in rows) {
      if (stopped()) break;
      try {
        results.add(await single(action, row));
      } catch (_) {
        if (results.isEmpty) rethrow;
        results.add(null);
        break;
      }
    }
    return results;
  }
}
