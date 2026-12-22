import 'package:flixie_app/models/show.dart';

/// Confirmed regular episodes, in catalogue order. An unknown/future release
/// blocks the range; later entries must not bypass it.
class HomeEpisodeProgress {
  HomeEpisodeProgress(this.show, {DateTime? now}) : now = now ?? DateTime.now();
  final TvShow show;
  final DateTime now;

  late final episodes = TvShowEpisodeProgress(show)
      .allEpisodes
      .where((e) => e.id > 0 && e.seasonNumber > 0 && e.episodeNumber > 0)
      .toList(growable: false);
  bool released(TvEpisode e) {
    final date = DateTime.tryParse(e.airDate ?? '');
    return date != null &&
        !DateTime(date.year, date.month, date.day)
            .isAfter(DateTime(now.year, now.month, now.day));
  }

  TvEpisode? get firstUnwatched =>
      episodes.where((e) => !e.watched).firstOrNull;
  TvEpisode? get next {
    final episode = firstUnwatched;
    return episode != null && released(episode) ? episode : null;
  }

  bool get missingDetails =>
      episodes.isEmpty ||
      (firstUnwatched != null &&
          DateTime.tryParse(firstUnwatched!.airDate ?? '') == null);
  List<TvEpisode> get catchUpOptions {
    final first = next;
    if (first == null) return const [];
    return episodes
        .skipWhile((e) => e.id != first.id)
        .takeWhile((e) => e.watched || released(e))
        .take(100)
        .toList(growable: false);
  }

  List<TvEpisode> rangeTo(int endpoint) {
    final options = catchUpOptions;
    final index = options.indexWhere((e) => e.id == endpoint);
    return index < 0 ? const [] : options.take(index + 1).toList();
  }

  List<TvEpisode> changesTo(int endpoint) =>
      rangeTo(endpoint).where((e) => !e.watched).toList(growable: false);
  static String code(TvEpisode e) => 'S${e.seasonNumber} E${e.episodeNumber}';
}

class HomeEpisodeSnapshot {
  const HomeEpisodeSnapshot(this.show, {this.supportsQuickActions = false});
  final TvShow show;
  final bool supportsQuickActions;
}

class HomeEpisodeUndo {
  const HomeEpisodeUndo(this.userId, this.showId, this.revisions, {this.batch});
  final List<TvEpisode>? batch;
  final String userId;
  final int showId;
  final Map<int, String> revisions;
}

class HomeEpisodeSaveResult {
  const HomeEpisodeSaveResult(this.undo, this.failed);
  final HomeEpisodeUndo undo;
  final int failed;
  int get saved => undo.revisions.length;
}
