import 'package:flixie_app/core/api/api_client.dart';
import '../models/title_video.dart';

/// Optional public metadata; keys remain exclusively on the backend.
class TitleVideoService {
  const TitleVideoService();
  Future<List<TitleVideo>> get(int id,
      {required bool isShow, required String region}) async {
    try {
      final data = await ApiClient.get(
          '/${isShow ? 'shows' : 'movies'}/$id/extras',
          queryParams: {'region': region},
          authenticated: false);
      return TitleVideo.parseResult(data,
          titleId: id, isShow: isShow, region: region);
    } catch (_) {
      // Old API versions, exhausted free quota and outages all hide this
      // optional section without an error panel or unfiltered fallback.
      return const [];
    }
  }
}
