import 'package:flixie_app/core/utils/tmdb_image.dart';

import 'pick_poll.dart';

class FlixiePick {
  const FlixiePick({
    required this.slug,
    required this.title,
    required this.deck,
    required this.byline,
    required this.readMinutes,
    required this.spoilerFree,
    required this.coverFilmIds,
    required this.intro,
    required this.films,
    required this.closingTitle,
    required this.closing,
    this.poll,
    this.challenge,
    this.mediaCount,
    this.cueLabel,
    this.hasShows = false,
  });

  final String slug, title, deck, byline, closingTitle, closing;
  final PickPoll? poll;
  final PickChallenge? challenge;
  final bool hasShows;
  bool get containsShows => hasShows || films.any((film) => film.isShow);
  final String? cueLabel;
  String get noticeLabel =>
      cueLabel ??
      (slug == 'films-that-hit-differently-the-second-time'
          ? 'On the rewatch'
          : 'Worth noticing');
  final int readMinutes;
  final int? mediaCount;
  int get titleCount => mediaCount ?? films.length;
  final bool spoilerFree;
  final List<String> coverFilmIds, intro;
  final List<FlixiePickFilm> films;

  String get path => '/picks/$slug';
  List<FlixiePickFilm> get coverFilms => List.unmodifiable(
      coverFilmIds.map((id) => films.firstWhere((film) => film.id == id)));

  factory FlixiePick.fromJson(Map<String, dynamic> json) {
    final films = List<FlixiePickFilm>.unmodifiable((json['films'] as List).map(
        (film) =>
            FlixiePickFilm.fromJson(Map<String, dynamic>.from(film as Map))));
    final covers = List<String>.unmodifiable(
        (json['coverFilmIds'] as List).cast<String>());
    final slug = json['slug'] as String;
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug) ||
        films.map((film) => film.id).toSet().length != films.length ||
        covers.toSet().length != covers.length ||
        covers.any((id) => !films.any((film) => film.id == id))) {
      throw const FormatException('Invalid Flixie Pick');
    }
    return FlixiePick(
      slug: slug,
      challenge: PickChallenge.parse(json['challenge']),
      poll: PickPoll.parse(json['poll'], films.map((film) => film.id).toSet()),
      title: json['title'] as String,
      deck: json['deck'] as String,
      byline: json['byline'] as String,
      readMinutes: json['readMinutes'] as int,
      spoilerFree: json['spoilerFree'] as bool,
      coverFilmIds: covers,
      intro: List.unmodifiable((json['intro'] as List).cast<String>()),
      films: films,
      closingTitle: json['closingTitle'] as String,
      closing: (json['closing'] as String?) ?? '',
      mediaCount: json['mediaCount'] as int?,
      cueLabel: json['cueLabel'] as String?,
      hasShows: json['hasShows'] == true,
    );
  }
}

class PickChallenge {
  const PickChallenge(this.id, this.description, this.pipKey);
  final String id, description;
  final String? pipKey;

  static PickChallenge? parse(Object? value) {
    if (value is! Map) return null;
    final id = value['id'], text = value['joinDescription'];
    final end = DateTime.tryParse('${value['challengeEndsAt']}');
    if (id is! String ||
        !RegExp(r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$')
            .hasMatch(id) ||
        text is! String ||
        text.trim().isEmpty ||
        end == null ||
        !end.isAfter(DateTime.now())) {
      return null;
    }
    final key = value['rewardPipKey'];
    return PickChallenge(id, text, key is String ? key : null);
  }
}

class FlixiePickFilm {
  const FlixiePickFilm({
    required this.id,
    required this.mediaId,
    required this.title,
    required this.year,
    this.poster = '',
    this.posterPath = '',
    this.mediaKind = 'movie',
    required this.paragraphs,
    required this.cue,
    required this.source,
    this.founderRating,
    this.yearSource,
    this.yearNote,
  });
  final String id, title, poster, cue;
  final int mediaId;
  final int? year, founderRating;
  String get mediaKey => '$mediaKind:$mediaId';
  final String mediaKind, posterPath;
  bool get isShow => mediaKind == 'show';
  int get homeKey => isShow ? -mediaId : mediaId;
  String get detailPath => Uri(
      path: '/${isShow ? "shows" : "movies"}/$mediaId',
      queryParameters: {'source': 'list'}).toString();
  bool get hasBundledPoster => const {
        'arrival.jpg',
        'shutter-island.jpg',
        'get-out.jpg',
        'memento.jpg',
        'eternal-sunshine.jpg',
        'perfect-blue.jpg',
        'handmaiden.jpg',
        'aftersun.jpg'
      }.contains(poster);
  TmdbImage? get remotePoster => posterPath.startsWith('https://') ||
          RegExp(r'^/[A-Za-z0-9_.-]+\.(jpg|png|webp)$').hasMatch(posterPath)
      ? TmdbImage.poster(posterPath)
      : null;
  final List<String> paragraphs;
  final Uri source;
  final Uri? yearSource;
  final String? yearNote;

  String get posterAsset => 'assets/editorial/posters/$poster';

  factory FlixiePickFilm.fromJson(Map<String, dynamic> json) {
    final mediaId =
        (json['mediaId'] ?? json['movieId'] ?? json['showId']) as int;
    final poster = (json['poster'] as String?) ?? '';
    final kind = (json['mediaKind'] as String?) ?? 'movie';
    if (mediaId < 1 ||
        !const {'movie', 'show'}.contains(kind) ||
        (poster.isNotEmpty && !RegExp(r'^[a-z0-9-]+\.jpg$').hasMatch(poster))) {
      throw const FormatException('Invalid Picks film');
    }
    return FlixiePickFilm(
      id: json['id'] as String,
      mediaId: mediaId,
      mediaKind: kind,
      posterPath: (json['posterPath'] as String?) ?? '',
      title: json['title'] as String,
      year: json['year'] as int?,
      founderRating: json['founderRating'] as int?,
      poster: poster,
      paragraphs:
          List.unmodifiable((json['paragraphs'] as List).cast<String>()),
      cue: json['cue'] as String,
      source: Uri.parse(json['source'] as String),
      yearSource: json['yearSource'] == null
          ? null
          : Uri.parse(json['yearSource'] as String),
      yearNote: json['yearNote'] as String?,
    );
  }
}
