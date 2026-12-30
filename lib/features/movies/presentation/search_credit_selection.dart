import 'package:flixie_app/models/person.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/models/search_result.dart';

/// Prefer a full name. Only promote a surname if the leading result matches it.
SearchResultItem? featuredPerson(String term, List<SearchResultItem> results) {
  final q = term.trim().toLowerCase();
  if (q.length < 3 || results.isEmpty) return null;
  final exact = results.where((r) => r.person?.name.toLowerCase() == q);
  if (exact.isNotEmpty) return exact.first;
  final first = results.first.person;
  if (first != null &&
      q.length >= 4 &&
      first.name.toLowerCase().split(' ').last == q) {
    return results.first;
  }
  return null;
}

typedef SearchCredits = ({String heading, List<SearchResultItem> titles});

/// Use actual credit roles and keep film and show identities distinct.
SearchCredits? selectSearchCredits(SearchResultItem match,
    PersonCredits credits, List<SearchResultItem> direct) {
  final person = match.person!;
  final directed = person.department?.toLowerCase() == 'directing';
  final seen = <(bool, int)>{
    for (final r in direct)
      if (r.movie != null)
        (false, r.movie!.id)
      else if (r.show != null)
        (true, r.show!.id)
  };
  final rows = <SearchResultItem>[];
  void add(int id, String type, String title, String? poster, String? date,
      double rating, double popularity) {
    final kind = type.toLowerCase();
    if (id <= 0 ||
        title.trim().isEmpty ||
        !{'tv', 'show', 'movie'}.contains(kind)) {
      return;
    }
    final show = kind != 'movie';
    if (!seen.add((show, id))) return;
    final description = match.knownForOverviews[(show, id)];
    rows.add(show
        ? SearchResultItem.fromShow(TvShow(
            id: id,
            name: title,
            posterPath: poster,
            firstAirDate: date,
            voteAverage: rating,
            popularity: popularity,
            overview: description))
        : SearchResultItem.fromMovie(MovieShort(
            id: id,
            name: title,
            poster: poster,
            releaseDate: date,
            voteAverage: rating,
            popularity: popularity,
            overview: description)));
  }

  if (directed || credits.allCredits.isEmpty) {
    for (final c in credits.crewCredits) {
      if (directed && c.job.toLowerCase() != 'director') continue;
      add(c.id, c.type, c.title, c.posterPath, c.releaseDate, c.voteAverage,
          c.popularity);
    }
  } else {
    for (final c in credits.allCredits) {
      add(c.id, c.type, c.title, c.posterPath, c.releaseDate, c.voteAverage,
          c.popularity);
    }
  }
  if (rows.isEmpty) return null;
  final heading =
      directed ? 'Directed by ${person.name.split(' ').last}' : 'Known for';
  return (
    heading: heading,
    titles: rankSearchResultsByPopularity(rows).take(4).toList(growable: false)
  );
}
