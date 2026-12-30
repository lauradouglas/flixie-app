import 'creator_profile.dart';
import 'package:flixie_app/core/utils/app_logger.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/models/profile_avatar.dart';

class User {
  final String id;
  final String? externalId;

  /// The chosen display name. The API uses the original firstName key.
  final String? firstName;
  final String username;
  final String email;
  final String? bio;
  final CreatorProfile? creatorProfile;
  final int iconColorId;
  final int? countryId;
  final int? languageId;
  final bool completedSetup;
  final bool darkMode;
  final String? createdAt;
  final String? updatedAt;
  final String? initials;

  // Nested objects
  final Map<String, dynamic>? country;
  final Map<String, dynamic>? language;
  final Map<String, dynamic>? iconColor;
  final ProfileAvatar? avatar;
  final bool publicDetails, communitySharing;
  final List<String> profileBadges;

  // A Home/widget preview is never proof that all saved titles are loaded.
  final String? libraryRevision;
  final List<WatchlistMovie>? previewMovies;
  final List<dynamic>? previewShows;
  List<WatchlistMovie>? get displayMovies => movieWatchlist ?? previewMovies;
  List<dynamic>? get displayShows => showWatchlist ?? previewShows;

  // Lists
  final List<WatchedMovie>? watchedMovies;
  final List<dynamic>? watchedShows;
  final List<WatchlistMovie>? movieWatchlist;
  final List<dynamic>? showWatchlist;
  final List<FavoriteMovie>? favoriteMovies;
  final List<dynamic>? favoriteShows;
  final List<dynamic>? favoritePeople;
  final Map<String, int> featuredPeople;
  final List<dynamic>? favoriteGenres;

  const User({
    required this.id,
    this.externalId,
    this.firstName,
    required this.username,
    required this.email,
    this.bio,
    this.creatorProfile,
    required this.iconColorId,
    this.countryId,
    this.languageId,
    required this.completedSetup,
    required this.darkMode,
    this.createdAt,
    this.updatedAt,
    this.initials,
    this.country,
    this.language,
    this.iconColor,
    this.avatar,
    this.publicDetails = false,
    this.communitySharing = false,
    this.profileBadges = const [],
    this.libraryRevision,
    this.previewMovies,
    this.previewShows,
    this.watchedMovies,
    this.watchedShows,
    this.movieWatchlist,
    this.showWatchlist,
    this.favoriteMovies,
    this.favoriteShows,
    this.favoritePeople,
    this.featuredPeople = const {},
    this.favoriteGenres,
  });

  bool get hasLibrarySnapshot =>
      watchedMovies != null &&
      watchedShows != null &&
      movieWatchlist != null &&
      showWatchlist != null &&
      favoriteMovies != null &&
      favoriteShows != null &&
      favoritePeople != null &&
      favoriteGenres != null;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: _stringOrFallback(json['id']),
      externalId: _nullableString(json['externalId']),
      firstName: _nullableString(json['firstName']),
      username: _stringOrFallback(json['username'], fallback: 'user'),
      email: _stringOrFallback(json['email']),
      bio: _nullableString(json['bio']),
      creatorProfile: CreatorProfile.parse(json['creatorProfile']),
      iconColorId: _intValue(json['iconColorId']) ?? 0,
      countryId: _intValue(json['countryId']),
      languageId: _intValue(json['languageId']),
      completedSetup: _boolValue(json['completedSetup']) ?? false,
      darkMode: _boolValue(json['darkMode']) ?? false,
      createdAt: _nullableString(json['createdAt']),
      updatedAt: _nullableString(json['updatedAt']),
      initials: _nullableString(json['initials']),
      country: _asStringMapOrNull(json['country']),
      language: _asStringMapOrNull(json['language']),
      iconColor: _asStringMapOrNull(json['iconColor']),
      avatar: json['avatar'] == null
          ? null
          : ProfileAvatar.fromJson(json['avatar'] as Map<String, dynamic>),
      communitySharing: json['communitySharing'] == true,
      publicDetails: json['publicDetails'] == true ||
          (json['communitySharing'] == true &&
              json['communityProfileDetails'] == true),
      profileBadges: (json['profileBadges'] as List<dynamic>? ?? const [])
          .map((badge) => badge is Map ? badge['badge'] : badge)
          .whereType<String>()
          .toList(),
      libraryRevision: json['libraryRevision'] as String?,
      previewMovies: (json['savedPreview']?['movies'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .where((row) => row['userId'] == json['id'])
          .map(WatchlistMovie.fromJson)
          .toList(),
      previewShows: (json['savedPreview']?['shows'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .where((row) => row['userId'] == json['id'])
          .toList(),
      watchedMovies: json['watchedMovies'] != null
          ? (json['watchedMovies'] as List<dynamic>)
              .map((e) => WatchedMovie.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      watchedShows: json['watchedShows'] as List<dynamic>?,
      movieWatchlist: json['movieWatchlist'] != null
          ? (json['movieWatchlist'] as List<dynamic>)
              .map((e) => WatchlistMovie.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      showWatchlist: json['showWatchlist'] as List<dynamic>?,
      favoriteMovies: json['favoriteMovies'] != null
          ? (json['favoriteMovies'] as List<dynamic>)
              .map((e) => FavoriteMovie.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      favoriteShows: json['favoriteShows'] as List<dynamic>?,
      favoritePeople: json['favoritePeople'] as List<dynamic>?,
      featuredPeople: {
        if (json['featuredPeople'] is Map)
          for (final entry in (json['featuredPeople'] as Map).entries)
            if (entry.value is int && entry.value > 0)
              entry.key.toString(): entry.value as int
      },
      favoriteGenres: json['favoriteGenres'] as List<dynamic>?,
    );
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static String _stringOrFallback(dynamic value, {String fallback = ''}) {
    return _nullableString(value) ?? fallback;
  }

  static int? _intValue(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static bool? _boolValue(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    return null;
  }

  static Map<String, dynamic>? _asStringMapOrNull(dynamic value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  // Helper methods to check movie status
  bool isMovieInWatchlist(int movieId) =>
      movieWatchlist?.any((item) => item.movieId == movieId) ?? false;

  bool isMovieWatched(int movieId) =>
      watchedMovies?.any((item) => item.movieId == movieId) ?? false;

  bool isMovieFavorite(int movieId) =>
      favoriteMovies?.any(
        (item) => item.movieId == movieId && item.removed != true,
      ) ??
      false;

  String? get countryAbbreviation => _countryString('abbreviation');

  /// The ISO 3166-1 alpha-2 region sent to TMDB for availability data.
  ///
  /// Profiles have historically returned either `isoCode` or `abbreviation`,
  /// so keep that API detail in one place and use GB when a profile has not
  /// selected a country yet.
  String get watchProviderRegion {
    final raw = _countryString('isoCode') ??
        _countryString('iso_code') ??
        countryAbbreviation ??
        _countryString('code');
    final region = raw?.trim().toUpperCase();
    if (region == 'UK') return 'GB';
    return region != null && RegExp(r'^[A-Z]{2}$').hasMatch(region)
        ? region
        : 'GB';
  }

  String? _countryString(String key) {
    final value = country?[key];
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  bool isPersonFavorite(int personId) {
    if (favoritePeople == null) return false;
    try {
      return favoritePeople!.any((item) {
        if (item is Map<String, dynamic>) {
          return item['personId'] == personId || item['id'] == personId;
        }
        if (item is int) return item == personId;
        return false;
      });
    } catch (e) {
      logger.w('Error checking person favorite: $e');
      return false;
    }
  }

  /// Edits replace list references. Keep just those made after the read
  /// started and fill the other collections from the same server snapshot.
  User withLoadedLibrary(User full, {required User startedWith}) {
    T? merge<T>(T? before, T? current, T? loaded) =>
        identical(before, current) ? loaded : current ?? loaded;
    return copyWith(
      libraryRevision: full.libraryRevision,
      watchedMovies:
          merge(startedWith.watchedMovies, watchedMovies, full.watchedMovies),
      watchedShows:
          merge(startedWith.watchedShows, watchedShows, full.watchedShows),
      movieWatchlist: merge(
          startedWith.movieWatchlist, movieWatchlist, full.movieWatchlist),
      showWatchlist:
          merge(startedWith.showWatchlist, showWatchlist, full.showWatchlist),
      favoriteMovies: merge(
          startedWith.favoriteMovies, favoriteMovies, full.favoriteMovies),
      favoriteShows:
          merge(startedWith.favoriteShows, favoriteShows, full.favoriteShows),
      favoritePeople: merge(
          startedWith.favoritePeople, favoritePeople, full.favoritePeople),
      favoriteGenres: merge(
          startedWith.favoriteGenres, favoriteGenres, full.favoriteGenres),
    );
  }

  /// Profile update responses may omit collections; an explicit empty list
  /// still replaces the cached collection.
  User preservingCollectionsFrom(User? cached) {
    if (cached == null || cached.id != id) return this;
    return copyWith(
      previewMovies: previewMovies ?? cached.previewMovies,
      previewShows: previewShows ?? cached.previewShows,
      libraryRevision:
          hasLibrarySnapshot ? libraryRevision : cached.libraryRevision,
      movieWatchlist: movieWatchlist ?? cached.movieWatchlist,
      showWatchlist: showWatchlist ?? cached.showWatchlist,
      watchedMovies: watchedMovies ?? cached.watchedMovies,
      watchedShows: watchedShows ?? cached.watchedShows,
      favoriteMovies: favoriteMovies ?? cached.favoriteMovies,
      favoriteShows: favoriteShows ?? cached.favoriteShows,
      favoritePeople: favoritePeople ?? cached.favoritePeople,
      favoriteGenres: favoriteGenres ?? cached.favoriteGenres,
    );
  }

  User copyWith({
    String? id,
    String? externalId,
    String? firstName,
    String? username,
    String? email,
    String? bio,
    int? iconColorId,
    int? countryId,
    int? languageId,
    bool? completedSetup,
    bool? darkMode,
    String? createdAt,
    String? updatedAt,
    String? initials,
    Map<String, dynamic>? country,
    Map<String, dynamic>? language,
    Map<String, dynamic>? iconColor,
    ProfileAvatar? avatar,
    List<String>? profileBadges,
    bool clearAvatar = false,
    String? libraryRevision,
    List<WatchlistMovie>? previewMovies,
    List<dynamic>? previewShows,
    List<WatchedMovie>? watchedMovies,
    List<dynamic>? watchedShows,
    List<WatchlistMovie>? movieWatchlist,
    List<dynamic>? showWatchlist,
    List<FavoriteMovie>? favoriteMovies,
    List<dynamic>? favoriteShows,
    List<dynamic>? favoritePeople,
    Map<String, int>? featuredPeople,
    List<dynamic>? favoriteGenres,
  }) {
    return User(
      id: id ?? this.id,
      externalId: externalId ?? this.externalId,
      firstName: firstName ?? this.firstName,
      username: username ?? this.username,
      email: email ?? this.email,
      bio: bio ?? this.bio,
      creatorProfile: creatorProfile,
      iconColorId: iconColorId ?? this.iconColorId,
      countryId: countryId ?? this.countryId,
      languageId: languageId ?? this.languageId,
      completedSetup: completedSetup ?? this.completedSetup,
      darkMode: darkMode ?? this.darkMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      initials: initials ?? this.initials,
      country: country ?? this.country,
      language: language ?? this.language,
      iconColor: iconColor ?? this.iconColor,
      avatar: clearAvatar ? null : avatar ?? this.avatar,
      communitySharing: communitySharing,
      publicDetails: publicDetails,
      profileBadges: profileBadges ?? this.profileBadges,
      libraryRevision: libraryRevision ?? this.libraryRevision,
      previewMovies: previewMovies ?? this.previewMovies,
      previewShows: previewShows ?? this.previewShows,
      watchedMovies: watchedMovies ?? this.watchedMovies,
      watchedShows: watchedShows ?? this.watchedShows,
      movieWatchlist: movieWatchlist ?? this.movieWatchlist,
      showWatchlist: showWatchlist ?? this.showWatchlist,
      favoriteMovies: favoriteMovies ?? this.favoriteMovies,
      favoriteShows: favoriteShows ?? this.favoriteShows,
      favoritePeople: favoritePeople ?? this.favoritePeople,
      featuredPeople: featuredPeople ?? this.featuredPeople,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'externalId': externalId,
      'firstName': firstName,
      'username': username,
      'email': email,
      'bio': bio,
      'iconColorId': iconColorId,
      'countryId': countryId,
      'languageId': languageId,
      'completedSetup': completedSetup,
      'darkMode': darkMode,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'initials': initials,
      'country': country,
      'language': language,
      'iconColor': iconColor,
      'avatar': avatar?.toJson(),
      'publicDetails': publicDetails,
      'communitySharing': communitySharing,
      'profileBadges': profileBadges,
      'watchedMovies': watchedMovies?.map((e) => e.toJson()).toList(),
      'watchedShows': watchedShows,
      'movieWatchlist': movieWatchlist?.map((e) => e.toJson()).toList(),
      'showWatchlist': showWatchlist,
      'favoriteMovies': favoriteMovies?.map((e) => e.toJson()).toList(),
      'favoriteShows': favoriteShows,
      'favoritePeople': favoritePeople,
      'featuredPeople': featuredPeople,
      'favoriteGenres': favoriteGenres,
    };
  }
}
