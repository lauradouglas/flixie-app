import 'package:collection/collection.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watch_provider.dart';

bool sameDiaryEntries((List<MovieWatchEntry>, List<MovieWatchEntry>) pair) {
  final (previous, next) = pair;
  if (previous.length != next.length) return false;
  for (var i = 0; i < next.length; i++) {
    if (!const DeepCollectionEquality()
        .equals(previous[i].toJson(), next[i].toJson())) {
      return false;
    }
  }
  return true;
}

class OfflineSavedTitle {
  const OfflineSavedTitle(
      {required this.id,
      required this.title,
      required this.isShow,
      this.posterPath,
      this.releaseDate,
      this.genres = const []});
  final int id;
  final String title;
  final bool isShow;
  final String? posterPath, releaseDate;
  final List<String> genres;
  String get key => '${isShow ? 'show' : 'movie'}:$id';
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'isShow': isShow,
        'posterPath': posterPath,
        'releaseDate': releaseDate,
        'genres': genres,
      };
  factory OfflineSavedTitle.fromJson(Map<String, dynamic> data) =>
      OfflineSavedTitle(
          id: data['id'] as int,
          title: data['title'] as String,
          isShow: data['isShow'] as bool,
          posterPath: data['posterPath'] as String?,
          releaseDate: data['releaseDate'] as String?,
          genres: _savedGenres(data['genres']));

  static List<OfflineSavedTitle> fromUser(User user) => [
        for (final item in user.movieWatchlist ?? [])
          if (item.removed != true && item.movie != null)
            OfflineSavedTitle(
                id: item.movieId,
                title: item.movie!.title,
                isShow: false,
                posterPath: item.movie!.posterPath,
                releaseDate: item.movie!.releaseDate,
                genres: _savedGenres(item.movie!.genres)),
        for (final item in (user.showWatchlist ?? []).whereType<Map>())
          if (item['removed'] != true && item['show'] is Map)
            OfflineSavedTitle.fromJson({
              'id': item['showId'] ?? item['show']['id'],
              'title':
                  item['show']['name'] ?? item['show']['title'] ?? 'Saved show',
              'isShow': true,
              'posterPath':
                  item['show']['posterPath'] ?? item['show']['poster_path'],
              'releaseDate': item['show']['firstAirDate'] ??
                  item['show']['first_air_date'],
              'genres': item['show']['genres'],
            }),
      ];
}

List<String> _savedGenres(Object? value) {
  if (value is! List) return const [];
  final names = <String, String>{};
  for (final item in value) {
    final name = (item is String
        ? item
        : item is Map
            ? item['name']
            : null);
    if (name is! String || name.trim().isEmpty) continue;
    names.putIfAbsent(name.trim().toLowerCase(), () => name.trim());
  }
  return List.unmodifiable(names.values);
}

class OfflineAvailability {
  const OfflineAvailability(
      {required this.region, required this.savedAt, required this.offers});
  final String region;
  final DateTime savedAt;
  final List<WatchProvider> offers;
  Map<String, dynamic> toJson() => {
        'region': region,
        'savedAt': savedAt.toUtc().toIso8601String(),
        'offers': [
          for (final p in offers)
            {
              'id': p.id,
              'providerName': p.providerName,
              'displayPriority': p.displayPriority,
              'logoPath': p.logoPath,
              'movies': p.movies,
              'tvShows': p.tvShows,
              'isVisible': p.isVisible,
              'supportsGb': p.supportsGb,
              'supportsUs': p.supportsUs,
              'availabilityTypes': p.availabilityTypes.toList(),
              'watchUrl': p.watchUrl
            }
        ]
      };
  factory OfflineAvailability.fromJson(Map<String, dynamic> data) =>
      OfflineAvailability(
          region: data['region'] as String,
          savedAt: DateTime.parse(data['savedAt'] as String),
          offers: (data['offers'] as List)
              .map((e) =>
                  WatchProvider.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(growable: false));
}

/// Private read-only metadata. It never contains credentials or grants a session.
class OfflineLibrarySnapshot {
  const OfflineLibrarySnapshot(
      {required this.identity,
      required this.scope,
      required this.userId,
      required this.region,
      required this.savedAt,
      required this.titles,
      this.diary = const [],
      this.diarySavedAt,
      this.diaryCheckpoint,
      this.diaryReconciledAt,
      this.availability = const {},
      this.externalCompanionNames = const {},
      this.selectedProviderIds = const {}});
  final String identity, scope, userId, region;
  final DateTime savedAt;
  final DateTime? diarySavedAt, diaryCheckpoint, diaryReconciledAt;
  final List<OfflineSavedTitle> titles;
  final List<MovieWatchEntry> diary;
  final Map<String, OfflineAvailability> availability;
  final Set<int> selectedProviderIds;
  final Map<String, String> externalCompanionNames;
  Map<String, String> get guestNames => {
        for (final entry
            in diary.where((e) => e.userId == userId && !e.removed))
          if (entry.externalInvite != null)
            entry.id: entry.externalInvite!.displayName
          else if (externalCompanionNames.containsKey(entry.id))
            entry.id: externalCompanionNames[entry.id]!,
      };

  Map<String, dynamic> toJson() => {
        'schema': 1,
        'identity': identity,
        'scope': scope,
        'userId': userId,
        'region': region,
        'savedAt': savedAt.toUtc().toIso8601String(),
        'diarySavedAt': diarySavedAt?.toUtc().toIso8601String(),
        'diaryCheckpoint': diaryCheckpoint?.toUtc().toIso8601String(),
        'diaryReconciledAt': diaryReconciledAt?.toUtc().toIso8601String(),
        'titles': titles.map((e) => e.toJson()).toList(),
        'selectedProviderIds': selectedProviderIds.toList(),
        'externalCompanionNames': guestNames,
        'availability':
            availability.map((key, value) => MapEntry(key, value.toJson())),
        'diary': [
          for (final entry
              in diary.where((e) => e.userId == userId && !e.removed))
            Map<String, dynamic>.from(entry.toJson())
              ..remove(
                  'externalInvite') // Online invitation capabilities aren't needed offline.
              ..remove('planId')
        ],
      };

  factory OfflineLibrarySnapshot.fromJson(Map<String, dynamic> data) {
    if (data['schema'] != 1) {
      throw const FormatException('Unsupported saved library');
    }
    final owner = data['userId'] as String;
    return OfflineLibrarySnapshot(
        identity: data['identity'] as String,
        scope: data['scope'] as String,
        userId: owner,
        region: data['region'] as String,
        savedAt: DateTime.parse(data['savedAt'] as String),
        diarySavedAt: DateTime.tryParse(data['diarySavedAt'] as String? ?? ''),
        diaryCheckpoint:
            DateTime.tryParse(data['diaryCheckpoint'] as String? ?? ''),
        diaryReconciledAt:
            DateTime.tryParse(data['diaryReconciledAt'] as String? ?? ''),
        titles: (data['titles'] as List)
            .map((e) =>
                OfflineSavedTitle.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(growable: false),
        diary: (data['diary'] as List)
            .map((e) =>
                MovieWatchEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((e) => e.userId == owner && !e.removed)
            .toList(growable: false),
        availability: (data['availability'] as Map).map((key, value) =>
            MapEntry(
                key as String,
                OfflineAvailability.fromJson(
                    Map<String, dynamic>.from(value as Map)))),
        externalCompanionNames: Map<String, String>.from(data['externalCompanionNames'] as Map? ?? const {}),
        selectedProviderIds: (data['selectedProviderIds'] as List).cast<int>().toSet());
  }

  OfflineLibrarySnapshot copyWith(
      {DateTime? savedAt,
      List<MovieWatchEntry>? diary,
      DateTime? diarySavedAt,
      DateTime? diaryCheckpoint,
      DateTime? diaryReconciledAt,
      Map<String, OfflineAvailability>? availability,
      Set<int>? selectedProviderIds}) {
    final retainedGuests = diary != null && externalCompanionNames.isNotEmpty
        ? this.diary.toSet()
        : const <MovieWatchEntry>{};
    return OfflineLibrarySnapshot(
        identity: identity,
        scope: scope,
        userId: userId,
        region: region,
        savedAt: savedAt ?? this.savedAt,
        titles: titles,
        diary: diary ?? this.diary,
        externalCompanionNames: diary == null
            ? guestNames
            : {
                for (final entry in diary)
                  if (entry.externalInvite != null)
                    entry.id: entry.externalInvite!.displayName
                  else if (externalCompanionNames.containsKey(entry.id) &&
                      retainedGuests.contains(entry))
                    entry.id: externalCompanionNames[entry.id]!,
              },
        diarySavedAt: diarySavedAt ?? this.diarySavedAt,
        diaryCheckpoint: diary == null ? this.diaryCheckpoint : diaryCheckpoint,
        diaryReconciledAt: diaryReconciledAt ?? this.diaryReconciledAt,
        availability: availability ?? this.availability,
        selectedProviderIds: selectedProviderIds ?? this.selectedProviderIds);
  }
}
