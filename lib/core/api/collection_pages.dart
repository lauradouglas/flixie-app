import 'package:collection/collection.dart';
import 'api_client.dart';

const watchlistFields = [
  'movieWatchlistWithWatchedStatus',
  'showWatchlistWithWatchedStatus',
  'movieWatchlist',
  'showWatchlist',
];
const creditFields = ['cast', 'crew', 'castMembers', 'crewMembers'];

/// Collect a single logical read before publishing it to callers. Byte-limited
/// media and watchlist pages supply nextOffset. Older array endpoints require
/// one more read on an exact boundary and can still ignore offset altogether.
Future<dynamic> getCollection(
  String path, {
  Map<String, String>? queryParams,
  Object? requestScope,
  List<String> fields = const [],
  int? pageSize,
  int Function(Map<String, dynamic>)? count,
  dynamic firstPage,
  bool Function()? current,
}) async {
  final session = ApiClient.sessionGeneration;
  final uri = Uri.parse(path);
  var offset = 0;
  dynamic result;
  dynamic previous;
  List<String>? keys;
  while (true) {
    final dynamic page = offset == 0 && firstPage != null
        ? firstPage
        : await ApiClient.get(path,
            requestScope: requestScope,
            queryParams: offset == 0
                ? queryParams
                : {
                    ...uri.queryParameters,
                    ...?queryParams,
                    'offset': '$offset',
                  });
    if (session != ApiClient.sessionGeneration || current?.call() == false) {
      throw StateError('Collection read cancelled');
    }
    if (page is! List && page is! Map<String, dynamic>) {
      throw const FormatException('Invalid collection page');
    }
    final map = page is Map<String, dynamic> ? page : null;
    final next = map?['nextOffset'];
    final selected = fields.where((key) => map?[key] is List).toList();
    if (offset > 0 &&
        ((page is List) != (result is List) ||
            !const ListEquality<String>().equals(keys, selected))) {
      throw const FormatException('Collection shape changed between pages');
    }
    keys = selected;
    final length = page is List
        ? page.length
        : count?.call(map!) ??
            selected.map((key) => (map![key] as List).length).maxOrNull ??
            0;
    if (next != null && (next is! int || next <= offset || length == 0)) {
      throw const FormatException('Invalid collection continuation');
    }
    final more = next != null || (pageSize != null && length == pageSize);
    if (offset == 0) {
      if (!more) return page;
      result = page is List
          ? <dynamic>[]
          : <String, dynamic>{
              ...map!,
              for (final key in selected) key: <dynamic>[],
            };
      if (result is Map) result.remove('nextOffset');
    } else {
      // A pre-pagination server may return the identical full response.
      if (const DeepCollectionEquality().equals(previous, page)) {
        if (offset == pageSize && next == null) return result;
        throw const FormatException('Repeated collection page');
      }
      if (map != null) {
        for (final key in ['ownerId', 'galleryCount']) {
          if (map[key] != result[key]) {
            throw const FormatException('Collection changed');
          }
        }
      }
    }
    if (page is List) {
      (result as List).addAll(page);
    } else {
      for (final key in selected) {
        (result[key] as List).addAll(map![key] as List);
      }
    }
    if (!more) return result;
    previous = page;
    offset = next as int? ?? offset + pageSize!;
  }
}
