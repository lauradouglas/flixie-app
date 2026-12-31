import 'package:flixie_app/models/friendship.dart';
import 'package:flixie_app/models/movie_short.dart';

typedef Json = Map<String, dynamic>;

MovieShort _title(Json data) => MovieShort(
    id: data['id'] as int? ?? 0,
    name: data['title'] as String,
    poster: data['posterPath'] as String?,
    mediaType: data['type'] as String? ?? 'movie',
    releaseDate: data['releaseDate'] as String?,
    genres: (data['genres'] as List? ?? []).cast<String>());

class FilmFriend {
  FilmFriend.fromJson(Json json)
      : user = FriendshipUser.fromJson(json['user'] as Json),
        count = json['count'] as int,
        incoming = json['incoming'] as int,
        review = json['review'] as int?;
  final FriendshipUser user;
  final int count, incoming;
  final int? review;
}

class FilmNight {
  FilmNight.fromJson(Json json)
      : id = json['id'] as String,
        movie = _title(json['movie'] as Json),
        date = DateTime.tryParse(json['date'] as String? ?? ''),
        watchPlan = json['watchPlan'] == true,
        confirmed = json['status'] == 'accepted',
        mine = json['mine'] == true,
        myScore = json['myScore'] as int?,
        theirScore = json['theirScore'] as int?;
  final String id;
  final MovieShort movie;
  final DateTime? date;
  final bool mine, confirmed, watchPlan;
  final int? myScore, theirScore;
}

class FriendPick {
  FriendPick.fromJson(Json json)
      : media = _title(json),
        mine = json['mine'] == true,
        score = json['score'] as int?;
  final MovieShort media;
  final bool mine;
  final int? score;
}

class SharedSeries {
  SharedSeries.fromJson(Json json)
      : media = _title({...json, 'type': 'show'}),
        season = json['season'] as int,
        episode = json['episode'] as int;
  final MovieShort media;
  final int season, episode;
  String get code => 'S$season E$episode';
}

class FilmComparison {
  FilmComparison.fromJson(Json json)
      : match = json['match'] as int?,
        close = json['close'] as int,
        rated = json['rated'] as int,
        splitId = json['split']?['id'] as int?,
        gap = json['split']?['gap'] as int?,
        genre = json['genre']?['name'] as String?,
        mean = json['genre']?['mean'] as num?,
        titles = (json['genre']?['titles'] as List? ?? []).cast<String>();
  final int? match, splitId, gap;
  final int close, rated;
  final String? genre;
  final num? mean;
  final List<String> titles;
}

class FilmRecap {
  FilmRecap.fromJson(Json json)
      : template = json['template'] as Json,
        revision = json['revision'] as String,
        id = json['id'] as String?,
        status = json['status'] as String,
        mine = json['mine'] == true,
        fields = (json['fields'] as List?)?.cast<String>().toSet();
  final Json template;
  final String revision, status;
  final String? id;
  final bool mine;
  final Set<String>? fields;
  int get year => template['year'] as int;
  int get count => template['count'] as int;
  int get nights => template['nights'] as int;
  List<MovieShort> get posters =>
      (template['posters'] as List).cast<Json>().map(_title).toList();
  bool get editable => status == 'draft' || status == 'declined';
  Map<String, String> get choices => {
        if (template['names'] != null) 'names': template['names'] as String,
        if (template['posters'] != null)
          'posters': posters.map((p) => p.name).join(', '),
        if (template['genre'] != null) 'genre': template['genre'] as String,
        if (template['taste'] != null) 'taste': '${template['taste']}%',
        if (template['split'] != null)
          'split':
              '${template['split']['title']} · ${template['split']['gap']} ${template['split']['gap'] == 1 ? 'point' : 'points'} apart',
        if (template['picks'] != null) 'picks': template['picks'].toString(),
      };
  Set<String> get initialFields =>
      fields ??
      (editable ? (choices.keys.toSet()..remove('split')) : <String>{});
}

class FriendshipHistory {
  FriendshipHistory.fromJson(Json json)
      : friend = FriendshipUser.fromJson(json['friend'] as Json),
        permissions = (json['preferences'] as Json).cast<String, bool>(),
        theirs = (json['otherPreferences'] as Json).cast<String, bool>(),
        _all = [
          ...(json['nights'] as List).cast<Json>().map(FilmNight.fromJson),
          if (json['undatedNights'] case final List entries)
            ...entries.cast<Json>().map(FilmNight.fromJson),
        ],
        stats = FilmComparison.fromJson(json['stats'] as Json),
        hits = (json['picks'] as List)
            .cast<Json>()
            .map(FriendPick.fromJson)
            .toList(),
        shows = (json['shows'] as List)
            .cast<Json>()
            .map(SharedSeries.fromJson)
            .toList(),
        years = (json['years'] as List).cast<int>(),
        recap = json['recap'] == null
            ? null
            : FilmRecap.fromJson(json['recap'] as Json);
  final FriendshipUser friend;
  final Map<String, bool> permissions, theirs;
  bool shared(String key) => permissions[key] == true && theirs[key] == true;
  final List<FilmNight> _all;
  late final pending = _all.where((e) => !e.confirmed).toList();
  late final nights = _all.where((e) => e.confirmed).toList();
  // An undated Watch Plan could have been the pair's first movie night.
  late final firstNight =
      nights.any((n) => n.date == null) ? null : nights.firstOrNull;
  int planCount({int? year}) => nights
      .where((n) => n.watchPlan && (year == null || n.date?.year == year))
      .length;
  late final films = () {
    final seen = <int>{};
    return nights.where((n) => seen.add(n.movie.id)).toList();
  }();
  final FilmComparison stats;
  final List<FriendPick> hits;
  final List<SharedSeries> shows;
  final List<int> years;
  final FilmRecap? recap;
}
