import 'package:flixie_app/models/movie_short.dart';

class PickForUsResult {
  final MovieShort movie;
  final int runtime;
  final List<String> reasonDetails;
  final List<String> viewingOptions;
  final List<PickViewerAvailability> viewers;
  final List<String> reasonCodes;
  final List<String> genres;
  final String? year;
  final String? availabilityRule;
  const PickForUsResult(this.movie, this.runtime,
      {this.reasonDetails = const [],
      this.viewingOptions = const [],
      this.viewers = const [],
      this.reasonCodes = const [],
      this.genres = const [],
      this.year,
      this.availabilityRule});
  factory PickForUsResult.fromJson(Map<String, dynamic> json) =>
      PickForUsResult(
          MovieShort.fromJson(json), (json['runtime'] as num).toInt(),
          availabilityRule: json['availability']?['rule'] as String?,
          year: (json['releaseDate'] as String?)?.split('-').first,
          genres:
              (json['genreNames'] as List? ?? []).whereType<String>().toList(),
          reasonCodes: (json['reasonDetails'] as List? ?? [])
              .whereType<Map>()
              .map((r) => r['code'])
              .whereType<String>()
              .toList(),
          viewers: (json['availability']?['viewers'] as List? ?? [])
              .map((v) =>
                  PickViewerAvailability.fromJson(v as Map<String, dynamic>))
              .toList(),
          reasonDetails: (json['reasonDetails'] as List? ?? [])
              .whereType<Map>()
              .map((r) => r['text'])
              .whereType<String>()
              .toList(),
          viewingOptions: <String>{
            for (final viewer
                in (json['availability']?['viewers'] as List? ?? []))
              if (viewer['check'] == 'unavailable')
                'Couldn’t check availability in ${viewer['region'] ?? 'this region'}.'
              else
                for (final offer in (viewer['offers'] as List? ?? []))
                  "${offer['providerName']} · ${offer['region']} · ${offer['type'] == 'rent' ? 'Rental fee applies' : offer['type'] == 'subscription' ? 'Subscription' : offer['type']}",
          }.toList());
}

class PickForUsResponse {
  final List<PickForUsResult> choices;
  final String? message;
  final String? outcome;
  final List<String> issues;
  const PickForUsResponse(this.choices, this.message,
      {this.outcome, this.issues = const []});
  factory PickForUsResponse.fromJson(Map<String, dynamic> json) =>
      PickForUsResponse(
          (json['choices'] as List)
              .map((e) => PickForUsResult.fromJson(e as Map<String, dynamic>))
              .toList(),
          json['message'] as String?,
          outcome: json['search']?['outcome'] as String?,
          issues: (json['search']?['issues'] as List? ?? [])
              .whereType<String>()
              .toList());
}

class PickViewerAvailability {
  const PickViewerAvailability(
      this.userId, this.region, this.check, this.offers,
      {this.providerOffers = const []});
  final String userId;
  final String? region;
  final String check;
  final List<String> offers;
  final List<PickProviderOption> providerOffers;
  factory PickViewerAvailability.fromJson(Map<String, dynamic> json) =>
      PickViewerAvailability(
          json['userId'] as String,
          json['region'] as String?,
          json['check'] as String,
          (json['offers'] as List? ?? [])
              .map((o) =>
                  "${o['providerName']}${o['type'] == 'rent' ? ' · Rental fee applies' : o['type'] == 'free' ? ' · Free' : o['type'] == 'ads' ? ' · With ads' : ''}")
              .toSet()
              .toList(),
          providerOffers: (json['offers'] as List? ?? [])
              .map(
                  (o) => PickProviderOption.fromJson(o as Map<String, dynamic>))
              .toList());
}

class PickProviderOption {
  const PickProviderOption(this.id, this.name, this.type, {this.logoPath});
  final int id;
  final String name, type;
  final String? logoPath;
  factory PickProviderOption.fromJson(Map<String, dynamic> json) =>
      PickProviderOption(
          (json['providerId'] as num?)?.toInt() ?? 0,
          json['providerName'] as String,
          json['type'] as String? ?? 'subscription',
          logoPath: json['logoPath'] as String?);
  String get label =>
      '$name${type == 'rent' ? ' · Rental fee applies' : type == 'free' ? ' · Free' : type == 'ads' ? ' · With ads' : ''}';
}
