class DiaryEpisode {
  const DiaryEpisode(
      {required this.showId,
      required this.title,
      required this.label,
      this.date,
      this.poster,
      this.rating});
  final int showId;
  final String title, label;
  final String? poster;
  final DateTime? date;
  final double? rating;
  factory DiaryEpisode.fromJson(Map<String, dynamic> row) {
    final show = row['show'] as Map;
    return DiaryEpisode(
        showId: show['id'] as int,
        title: show['title'] as String,
        poster: show['posterPath'] as String?,
        label: 'S${row['seasonNumber']} E${row['episodeNumber']}',
        date: DateTime.tryParse(row['watchedAt']?.toString() ?? '')?.toLocal(),
        rating: (row['rating'] as num?)?.toDouble());
  }
}
