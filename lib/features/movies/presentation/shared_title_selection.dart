import 'package:flixie_app/models/person.dart';
import '../models/shared_title.dart';

/// Known-for previews are deliberately excluded: only full credits establish a
/// match. Numeric film/show IDs overlap, so media type is part of the identity.
List<SharedTitle> selectSharedTitles(
    PersonCredits first, PersonCredits second) {
  final left = _index(first), right = _index(second);
  final matches = <SharedTitle>[];
  for (final entry in left.entries) {
    final other = right[entry.key];
    if (other == null) continue;
    final credit = entry.value;
    matches.add(SharedTitle(
      id: entry.key.$2,
      isShow: entry.key.$1,
      title: credit.title.isEmpty ? other.title : credit.title,
      rating: credit.rating > 0 ? credit.rating : other.rating,
      posterPath: credit.poster ?? other.poster,
      releaseDate: credit.date ?? other.date,
      popularity: credit.popularity > other.popularity
          ? credit.popularity
          : other.popularity,
      firstRoles: List.unmodifiable(credit.roles),
      secondRoles: List.unmodifiable(other.roles),
    ));
  }
  matches.sort((a, b) {
    final popularity = b.popularity.compareTo(a.popularity);
    if (popularity != 0) return popularity;
    final name = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    if (name != 0) return name;
    final type = (a.isShow ? 1 : 0).compareTo(b.isShow ? 1 : 0);
    return type != 0 ? type : a.id.compareTo(b.id);
  });
  return List.unmodifiable(matches);
}

class _Credit {
  _Credit(this.title, this.poster, this.date, this.popularity);
  String title;
  String? poster, date;
  double popularity;
  double rating = 0;
  final roles = <String>{};
}

Map<(bool, int), _Credit> _index(PersonCredits credits) {
  final result = <(bool, int), _Credit>{};
  void add(int id, String type, String title, String? poster, String? date,
      double popularity, double rating, String role) {
    final normalized = type.toLowerCase();
    if (id <= 0 || !{'movie', 'tv', 'show'}.contains(normalized)) return;
    final key = (normalized != 'movie', id);
    final item = result.putIfAbsent(key,
        () => _Credit(title, _nonempty(poster), _nonempty(date), popularity));
    if (item.title.isEmpty) item.title = title;
    item.poster ??= _nonempty(poster);
    item.date ??= _nonempty(date);
    if (popularity > item.popularity) item.popularity = popularity;
    if (rating > 0) item.rating = rating;
    item.roles.add(role.trim().isEmpty ? 'Crew' : role.trim());
  }

  for (final c in credits.allCredits) {
    add(c.id, c.type, c.title, c.posterPath, c.releaseDate, c.popularity,
        c.voteAverage, 'Cast');
  }
  for (final c in credits.crewCredits) {
    add(c.id, c.type, c.title, c.posterPath, c.releaseDate, c.popularity,
        c.voteAverage, c.job);
  }
  return result;
}

String? _nonempty(String? value) =>
    value == null || value.trim().isEmpty ? null : value;
