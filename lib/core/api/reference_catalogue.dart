import 'api_client.dart';

/// One immutable reference list per endpoint. Private selections are always
/// fetched separately. Errors and empty catalogues remain retryable.
class ReferenceCatalogue<T> {
  ReferenceCatalogue(this._load, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final Future<Iterable<T>> Function() _load;
  final DateTime Function() _now;
  int? _revision;
  DateTime? _expires;
  List<T>? _rows;
  Future<List<T>>? _request;

  Future<List<T>> read() {
    if (_revision == ApiClient.tokenRevision) {
      final pending = _request;
      if (pending != null) return pending;
      final rows = _rows;
      if (rows != null && _now().isBefore(_expires!)) return Future.value(rows);
    }
    _revision = ApiClient.tokenRevision;
    _rows = null;
    final request = _load().then(List<T>.unmodifiable);
    _request = request;
    request.then<void>((rows) {
      if (!identical(_request, request)) return;
      _request = null;
      if (rows.isNotEmpty) {
        _rows = rows;
        _expires = _now().add(const Duration(hours: 1));
      }
    }, onError: (Object error, StackTrace stack) {
      if (identical(_request, request)) _request = null;
    });
    return request;
  }
}
