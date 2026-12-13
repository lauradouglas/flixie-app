import '../models/regional_title_info.dart';
import 'package:flixie_app/core/api/api_client.dart';

class RegionalTitleInfoService {
  const RegionalTitleInfoService();

  // Public metadata only: share hero/details reads, with bounded device memory.
  static final _reads =
      <String, ({DateTime expires, Future<Map<String, dynamic>> result})>{};

  Future<Map<String, dynamic>> load(int id, bool isShow, String region) {
    final key = '$isShow:$id:$region';
    final now = DateTime.now();
    _reads.removeWhere((_, read) => !read.expires.isAfter(now));
    final hit = _reads[key];
    if (hit != null) return hit.result;
    while (_reads.length >= 32) {
      _reads.remove(_reads.keys.first);
    }
    late final Future<Map<String, dynamic>> pending;
    pending =
        _fetch(id, isShow, region).catchError((Object error, StackTrace stack) {
      if (identical(_reads[key]?.result, pending)) _reads.remove(key);
      Error.throwWithStackTrace(error, stack);
    });
    _reads[key] =
        (expires: now.add(const Duration(minutes: 10)), result: pending);
    return pending;
  }

  Future<Map<String, dynamic>> _fetch(
      int id, bool isShow, String region) async {
    final json = Map<String, dynamic>.from(await ApiClient.get(
        '/${isShow ? 'shows' : 'movies'}/$id/regional-info',
        queryParams: {'region': region}) as Map);
    RegionalTitleData.fromJson(json, region);
    return json;
  }
}
