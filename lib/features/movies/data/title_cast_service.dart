import '../models/title_cast.dart';
import 'movie_service.dart';
import 'show_service.dart';

class TitleCastService {
  const TitleCastService();

  Future<TitleCast> load(int id, {required bool isShow}) async {
    if (isShow) {
      return TitleCast.show((await ShowService.getShowCredits(id)).cast);
    }
    return TitleCast.movie(
        (await MovieService().getMovieCredits(id)).castMembers);
  }
}
