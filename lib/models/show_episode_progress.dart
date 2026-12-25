/// A confirmed episode, independent of whether the whole show was watched.
class ShowEpisodeProgress {
  const ShowEpisodeProgress(this.season, this.episode);
  final int season;
  final int episode;

  static ShowEpisodeProgress? parse(Object? data) {
    if (data case {'seasonNumber': int season, 'episodeNumber': int episode}
        when season > 0 && episode > 0) {
      return ShowEpisodeProgress(season, episode);
    }
    return null;
  }

  String get label => season == 1 && episode == 1
      ? 'Started watching'
      : 'Got to season $season, episode $episode';
}
