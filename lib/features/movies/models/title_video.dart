enum TitleVideoCategory { interview, cast, makingOf, analysis }

class TitleVideo {
  const TitleVideo({
    required this.id,
    required this.title,
    required this.channelTitle,
    required this.category,
    required this.publishedAt,
    required this.durationSeconds,
    required this.spoilers,
    this.seasonNumber,
  });

  final String id, title, channelTitle;
  final TitleVideoCategory category;
  final DateTime publishedAt;
  final int durationSeconds;
  final bool spoilers;
  final int? seasonNumber;
  String get thumbnailUrl => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
  String get categoryLabel => switch (category) {
        TitleVideoCategory.interview => 'Interview',
        TitleVideoCategory.cast => 'Cast & games',
        TitleVideoCategory.makingOf => 'Behind the scenes',
        TitleVideoCategory.analysis => 'Breakdown',
      };
  String get durationLabel {
    final minutes = durationSeconds ~/ 60;
    final seconds = (durationSeconds % 60).toString().padLeft(2, '0');
    return minutes < 60
        ? '$minutes:$seconds'
        : '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}:$seconds';
  }

  static List<TitleVideo> parseResult(dynamic data,
      {required int titleId, required bool isShow, required String region}) {
    if (data is! Map ||
        data['titleId'] != titleId ||
        data['mediaType'] != (isShow ? 'tv' : 'movie') ||
        data['region'] != region ||
        data['items'] is! List) {
      return const [];
    }
    final result = <TitleVideo>[];
    final seen = <String>{};
    for (final row in data['items'] as List) {
      if (row is! Map) continue;
      final id = row['id'], title = row['title'], channel = row['channelTitle'];
      final seconds = row['durationSeconds'];
      final date = DateTime.tryParse('${row['publishedAt']}');
      final category = switch (row['category']) {
        'interview' => TitleVideoCategory.interview,
        'cast' => TitleVideoCategory.cast,
        'making_of' => TitleVideoCategory.makingOf,
        'analysis' => TitleVideoCategory.analysis,
        _ => null,
      };
      if (id is! String ||
          !RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id) ||
          seen.contains(id) ||
          title is! String ||
          title.trim().isEmpty ||
          title.length > 240 ||
          channel is! String ||
          channel.trim().isEmpty ||
          channel.length > 100 ||
          category == null ||
          date == null ||
          seconds is! int ||
          seconds < 30 ||
          seconds > 10800) {
        continue;
      }
      final season = row['seasonNumber'];
      final seasonNumber =
          isShow && season is int && season > 0 && season < 100 ? season : null;
      seen.add(id);
      result.add(TitleVideo(
        id: id,
        title: title.trim(),
        channelTitle: channel.trim(),
        category: category,
        publishedAt: date,
        durationSeconds: seconds,
        spoilers: row['spoilers'] == true ||
            category == TitleVideoCategory.analysis ||
            seasonNumber != null,
        seasonNumber: seasonNumber,
      ));
      if (result.length == 8) break;
    }
    return List.unmodifiable(result);
  }
}
