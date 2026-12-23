import 'dart:async';
import 'dart:io';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/features/offline_library/data/offline_library_data_service.dart';
import 'package:flixie_app/features/offline_library/data/offline_poster_store.dart';
import 'package:flutter/foundation.dart';

User offlineCasey({String id = 'fictional-casey', String region = 'GB'}) =>
    User.fromJson({
      'id': id,
      'externalId': 'fictional-firebase-$id',
      'username': 'Casey',
      'email': '',
      'iconColorId': 0,
      'completedSetup': true,
      'darkMode': true,
      'country': {'iso31661': region, 'isoCode': region, 'code': region},
      'watchedMovies': [],
      'watchedShows': [],
      'favoriteMovies': [],
      'favoriteShows': [],
      'favoritePeople': [],
      'favoriteGenres': [],
      'movieWatchlist': [
        for (final e in [
          (348, 'Alien'),
          (129, 'The Odyssey'),
          (634649, 'Spider-Man: No Way Home')
        ])
          {
            'id': 'saved-${e.$1}',
            'userId': id,
            'movieId': e.$1,
            'movie': {
              'id': e.$1,
              'title': e.$2,
              'genres': e.$1 == 348
                  ? ['Horror', 'Science Fiction']
                  : ['Action', 'Adventure'],
            },
            'removed': false
          }
      ],
      'showWatchlist': [
        {
          'id': 'saved-show',
          'showId': 348,
          'removed': false,
          'show': {
            'id': 348,
            'name': 'Alien: Earth',
            'genres': [
              {'id': 18, 'name': 'Drama'}
            ]
          }
        }
      ],
    });

final offlineDiaryEntry = MovieWatchEntry.fromJson({
  'id': 'fictional-memory',
  'userId': 'fictional-casey',
  'movieId': 348,
  'movie': {'id': 348, 'title': 'Alien'},
  'removed': false,
  'watchedAt': '2026-11-01T12:00:00Z',
  'rating': 8.5,
  'notes': 'Still brilliant. The sound makes it.',
  'externalInvite': {
    'id': 'fictional-online-invitation',
    'displayName': 'Alex'
  },
  'watchedAtCinema': true,
  'companions': [
    {
      'id': 'fictional-jamie',
      'username': 'Jamie',
      'profileBadges': ['EARLY_ADOPTER']
    }
  ],
});

WatchProvider offlineOffer({String type = 'flatrate'}) =>
    WatchProvider.fromJson(
        {'id': 8, 'providerName': 'Netflix', 'availabilityType': type});

class OfflineFixtureAuth extends ChangeNotifier implements AuthProvider {
  OfflineFixtureAuth({User? user}) : account = user ?? offlineCasey();
  User? account;
  @override
  String? recoveryError;
  @override
  Future<void> retrySession() async {}
  @override
  User? get dbUser => account;
  @override
  AuthStatus status = AuthStatus.authenticated;
  @override
  bool termsVerified = true;
  @override
  int activityVersion = 0;
  @override
  bool activityIncludesRefreshedProfile = false;
  @override
  String? cachedWatchProviderRegion = 'GB';
  @override
  Map<int, List<WatchProvider>> cachedWatchProvidersByMovieId = {};
  @override
  Set<int>? cachedUserWatchProviderIds = {8};
  @override
  Map<int, List<WatchProvider>> cachedWatchProvidersByShowId = {};
  @override
  void markActivityChanged() => activityVersion++;
  @override
  Future<bool> ensureLibraryLoaded() async =>
      account?.hasLibrarySnapshot == true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class OfflineFixtureService extends OfflineLibraryDataService {
  List<MovieWatchEntry> entries = [offlineDiaryEntry];
  Completer<void>? diaryGate, providerGate;
  bool failDiary = false, failProviders = false;
  int diaryReads = 0, activeProviders = 0, maxActiveProviders = 0;
  final providerReads = <String>[];
  final providerPageSizes = <int>[];
  @override
  Future<DiaryUpdate> diary(String userId, OfflineLibrarySnapshot previous,
      {required bool Function() current}) async {
    diaryReads++;
    await diaryGate?.future;
    if (failDiary) throw StateError('Fictional offline connection');
    return (entries: entries, checkpoint: null, complete: true);
  }

  @override
  Future<List<WatchProvider>> selectedProviders(String userId) async =>
      [offlineOffer()];
  @override
  Future<Map<String, List<WatchProvider>>> providers(
      List<OfflineSavedTitle> titles, String region) async {
    providerPageSizes.add(titles.length);
    providerReads.addAll(titles.map((title) => '${title.key}:$region'));
    activeProviders++;
    if (activeProviders > maxActiveProviders) {
      maxActiveProviders = activeProviders;
    }
    try {
      await providerGate?.future;
      if (failProviders) throw StateError('Fictional provider failure');
      return {
        for (final title in titles)
          title.key: title.id == 129
              ? []
              : [offlineOffer(type: title.isShow ? 'rent' : 'flatrate')],
      };
    } finally {
      activeProviders--;
    }
  }
}

class OfflineFixturePosters extends OfflinePosterStore {
  int clears = 0;
  @override
  Future<File?> read(String? path) async => null;
  @override
  Future<void> warm(Iterable<String?> paths, bool Function() isCurrent) async {}
  @override
  Future<void> clear() async {
    clears++;
  }
}
