import 'package:flixie_app/core/utils/genre_catalogue.dart';
import 'package:flixie_app/models/watch_provider.dart';

import 'package:flixie_app/models/country.dart';
import 'package:flixie_app/models/genre.dart';
import 'package:flixie_app/models/icon_color.dart';
import 'package:flixie_app/models/language.dart';
import 'package:flixie_app/core/api/api_client.dart';
import 'package:flixie_app/core/api/reference_catalogue.dart';

class ReferenceDataService {
  static Future<List<Language>> getLanguages() => _languages.read();
  static final _languages = ReferenceCatalogue<Language>(() async {
    final data = await ApiClient.get('/utils/languages');
    return (data as List<dynamic>)
        .map((e) => Language.fromJson(e as Map<String, dynamic>));
  });

  static Future<List<Country>> getCountries() => _countries.read();
  static final _countries = ReferenceCatalogue<Country>(() async {
    final data = await ApiClient.get('/utils/countries');
    final entries =
        data is List ? data : (data as Map<String, dynamic>)['countries'];
    if (entries is! List) throw const FormatException('Invalid country list');
    return entries.map((e) => Country.fromJson(e as Map<String, dynamic>));
  });

  static Future<List<Genre>> getGenres() => _genres.read();
  static final _genres = ReferenceCatalogue<Genre>(() async {
    final data = await ApiClient.get('/utils/genres');
    return (data as List<dynamic>)
        .map((e) => Genre.fromJson(e as Map<String, dynamic>))
        .where((genre) => isVisibleGenre(genre.name, id: genre.id));
  });

  static Future<List<IconColor>> getColors() => _colors.read();
  static final _colors = ReferenceCatalogue<IconColor>(() async {
    final data = await ApiClient.get('/utils/colors');
    return (data as List<dynamic>)
        .map((e) => IconColor.fromJson(e as Map<String, dynamic>));
  });

  /// Only use the legacy catalogue to look up artwork by ID.
  static Future<List<WatchProvider>> getWatchProviders() =>
      _watchProviders.read();
  static final _watchProviders = ReferenceCatalogue<WatchProvider>(() async {
    final data = await ApiClient.get('/utils/watch-providers');
    final list = data['watchProviders'] as List<dynamic>;

    return list
        .map((item) => WatchProvider.fromJson(item as Map<String, dynamic>))
        // TMDB's canonical entry is "Disney Plus". Exclude the legacy
        // duplicate so users cannot select both versions of the same service.
        .where((provider) =>
            provider.providerName.trim().toLowerCase() != 'disney+');
  });

  /// Signup, Settings and filters share the backend's regional streaming order.
  /// Never substitute the unfiltered artwork list when a regional lookup fails.
  static Future<List<WatchProvider>> streamingProviders(int countryId,
      {String? expectedRegion}) async {
    final data = await ApiClient.get('/utils/streaming-providers/$countryId',
        authenticated: false);
    if (data is! Map ||
        data['countryId'] != countryId ||
        (expectedRegion != null && data['region'] != expectedRegion) ||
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

  static Future<List<WatchProvider>> streamingProvidersForRegion(
      String region) async {
    String normalize(String code) => code == 'UK' ? 'GB' : code;
    final code = normalize(region.trim().toUpperCase());
    final countries = await getCountries();
    final country = countries.firstWhere(
        (entry) => normalize(entry.abbreviation.toUpperCase()) == code);
    return streamingProviders(country.id, expectedRegion: code);
  }
}
