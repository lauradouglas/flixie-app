enum SharedTitleFilter {
  all('All'),
  films('Films'),
  shows('Shows');

  const SharedTitleFilter(this.label);
  final String label;
}

/// A film or show present in both people's full cast/crew credits.
class SharedTitle {
  const SharedTitle({
    required this.id,
    required this.isShow,
    required this.title,
    required this.firstRoles,
    required this.secondRoles,
    required this.popularity,
    this.posterPath,
    this.releaseDate,
    this.rating,
  });

  final int id;
  final bool isShow;
  final String title;
  final String? posterPath, releaseDate;
  final List<String> firstRoles, secondRoles;
  final double popularity;
  final double? rating;
}
