import 'package:flixie_app/features/settings/data/availability_alert_service.dart';
import 'package:flixie_app/core/auth/push_notification_service.dart';
import 'package:flixie_app/features/social/data/community_service.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/features/settings/data/reference_data_service.dart';
import 'package:flixie_app/features/settings/presentation/controllers/settings_controller.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/movies/data/search_service.dart';
import 'package:flixie_app/features/home/data/trending_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';

class SetupTitle {
  const SetupTitle(this.id, this.name, this.poster,
      {this.isShow = false, this.reason});
  final int id;
  final String name;
  final String? poster;
  final bool isShow;
  final String? reason;
  String get key => '${isShow ? 'show' : 'movie'}:$id';
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'poster': poster, 'isShow': isShow};
  factory SetupTitle.fromJson(Map<String, dynamic> json) => SetupTitle(
      json['id'] as int, json['name'] as String, json['poster'] as String?,
      isShow: json['isShow'] == true);
}

/// Setup taste is intentionally independent of favourites, ratings and watches.
class SetupTasteStore {
  static String key(String userId) => 'setup_taste_v1:$userId';
  static Future<List<SetupTitle>> load(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key(userId));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => SetupTitle.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}

class SetupService {
  const SetupService();
  Future<AvailabilityAlertSettings> availabilityAlerts() =>
      const AvailabilityAlertService().load();
  Future<void> saveAvailabilityAlerts(bool enabled) async {
    await const AvailabilityAlertService().save(enabled);
  }

  Future<bool> enableAvailabilityPush() =>
      PushNotificationService.enableNotifications();
  Future<bool> sharing() => const CommunityService().sharing();
  Future<void> setSharing(bool value) =>
      const CommunityService().setSharing(value);
  Future<List<Country>> countries() => ReferenceDataService.getCountries();
  Future<List<WatchProvider>> providers(int countryId) async {
    final data = await ApiClient.get('/utils/streaming-providers/$countryId',
        authenticated: false);
    if (data is! Map ||
        data['countryId'] != countryId ||
        data['watchProviders'] is! List) {
      throw const FormatException('Invalid regional streaming catalogue');
    }
    final seen = <int>{};
    return (data['watchProviders'] as List)
        .map((row) => WatchProvider.fromJson(row as Map<String, dynamic>))
        .where((provider) =>
            provider.id > 0 && provider.isVisible && seen.add(provider.id))
        .toList();
  }

  Future<List<WatchProvider>> savedProviders(String id) =>
      UserService.getUserWatchProviders(id);
  Future<void> saveCountry(String id, Country country) async {
    await UserService.updateUserField(id, 'countryId', country.id);
  }

  Future<void> saveWatching(
      String id, Country country, Set<int> providers) async {
    await saveCountry(id, country);
    await SettingsController.instance
        .updateUserWatchProviders(id, providers.toList());
  }

  Future<void> addProfileFavourite(String id, SetupTitle title) async {
    if (title.isShow) {
      await UserService.addShowsToFavorites(id, [title.id]);
    } else {
      await UserService.addMoviesToFavorites(id, [title.id]);
    }
  }

  Future<List<SetupTitle>> search(String query, bool shows) async {
    final results =
        await SearchService.search(query, type: shows ? 'tv' : 'movie');
    return results.results
        .where((r) => shows ? r.show != null : r.movie != null)
        .map((r) => shows
            ? SetupTitle(r.show!.id, r.show!.name, r.show!.posterPath,
                isShow: true)
            : SetupTitle(r.movie!.id, r.movie!.name, r.movie!.poster))
        .toList();
  }

  Future<List<SetupTitle>> popular(bool shows) async {
    Object? failure;
    Future<List<T>> available<T>(Future<List<T>> request) async {
      try {
        return await request;
      } catch (error) {
        failure = error;
        return [];
      }
    }

    if (shows) {
      final sources = await Future.wait([
        available(TrendingService.getTrendingShows()),
        available(ShowService.getTopRatedShows()),
      ]);
      if (sources.every((source) => source.isEmpty) && failure != null) {
        throw failure!;
      }
      return _blendSetupRanked(sources[0], sources[1], (show) => show.id)
          .map((show) =>
              SetupTitle(show.id, show.name, show.posterPath, isShow: true))
          .toList();
    }
    final sources = await Future.wait([
      available(TrendingService.getTrendingMovies()),
      available(MovieService().getTopRatedMovies()),
    ]);
    if (sources.every((source) => source.isEmpty) && failure != null) {
      throw failure!;
    }
    return blendSetupMovies(sources[0], sources[1])
        .map((movie) => SetupTitle(movie.id, movie.name, movie.poster))
        .toList();
  }

  Future<List<SetupTitle>> recommendations(List<SetupTitle> seeds) async {
    if (seeds.isEmpty) return (await popular(false)).take(6).toList();
    final rows = await Future.wait(seeds.take(5).map((seed) async {
      if (seed.isShow) {
        final rows = await ShowService.getRecommendations(seed.id);
        return rows
            .take(6)
            .map((s) => SetupTitle(s.id, s.title, s.poster,
                isShow: true, reason: 'Because you chose ${seed.name}'))
            .toList();
      }
      return (await MovieService().getMovieRecommendations(seed.id))
          .take(6)
          .map((m) => SetupTitle(m.id, m.title, m.posterPath,
              reason: 'Because you chose ${seed.name}'))
          .toList();
    }));
    final seen = seeds.map((s) => s.key).toSet();
    final result = <SetupTitle>[];
    for (var i = 0; i < 6; i++) {
      for (final row in rows) {
        if (i < row.length && seen.add(row[i].key)) result.add(row[i]);
      }
    }
    return result.take(6).toList();
  }

  Future<void> addToWatchlist(String userId, SetupTitle title) => title.isShow
      ? ShowService.addToWatchlist(userId, title.id)
      : MovieService().addToWatchlist(userId, title.id);
}

/// The regional endpoint ranks by local selections and catalogue priority.
/// Searching must preserve that order, including services with non-Latin names.
List<WatchProvider> setupProviders(List<WatchProvider> providers,
    {String query = ''}) {
  final input = query.trim().toLowerCase();
  final search = canonicalWatchProviderName(input);
  return providers
      .where((p) =>
          p.isVisible &&
          (p.providerName.toLowerCase().contains(input) ||
              (search.isNotEmpty && p.matchKey.contains(search))))
      .toList();
}

/// Preserve upstream popularity and all-time rating ranks while giving both
/// sources room near the start. These APIs do not supply popularity scores.
List<MovieShort> blendSetupMovies(
        List<MovieShort> popular, List<MovieShort> topRated) =>
    _blendSetupRanked(popular, topRated, (movie) => movie.id);

List<T> _blendSetupRanked<T>(
    List<T> popular, List<T> topRated, int Function(T) id) {
  final result = <T>[];
  final seen = <int>{};
  final length =
      popular.length > topRated.length ? popular.length : topRated.length;
  for (var index = 0; index < length; index++) {
    for (final source in [popular, topRated]) {
      if (index < source.length && seen.add(id(source[index]))) {
        result.add(source[index]);
      }
    }
  }
  return result;
}
