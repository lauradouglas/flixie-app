import 'package:flixie_app/models/search_result.dart';

/// Optional presentation data for a device-local query. No account data or scores.
class SearchHistoryEntry {
  const SearchHistoryEntry(this.mode,
      {this.kind, this.image, this.description});
  final String mode;
  final String? kind, image, description;

  Map<String, dynamic> toJson() => {
        'mode': mode,
        'kind': kind,
        'image': image,
        'description': description,
      };

  factory SearchHistoryEntry.fromJson(Map<String, dynamic> data) =>
      SearchHistoryEntry(data['mode'] as String,
          kind: data['kind'] as String?,
          image: data['image'] as String?,
          description: data['description'] as String?);

  factory SearchHistoryEntry.media(String mode, SearchResultItem item) {
    if (item.person case final person?) {
      return SearchHistoryEntry(mode,
          kind: 'person',
          image: person.profileImgUrl,
          description: searchPersonRole(person.department));
    }
    final date = item.movie?.releaseDate ?? item.show?.firstAirDate;
    final year =
        date == null ? null : RegExp(r'^\d{4}').firstMatch(date)?.group(0);
    return SearchHistoryEntry(mode,
        kind: item.isShow ? 'tv' : 'movie',
        image: item.movie?.poster ?? item.show?.posterPath,
        description: [item.isShow ? 'TV show' : 'Film', if (year != null) year]
            .join(' · '));
  }

  factory SearchHistoryEntry.entity(String mode, SearchEntityResult item) =>
      SearchHistoryEntry(mode,
          kind: item.type.name,
          image: item.posterPath ?? item.logoPath,
          description: item.type == SearchEntityType.collection
              ? 'Collection'
              : 'Studio');
}

String searchPersonRole(String? department) =>
    switch (department?.toLowerCase()) {
      'acting' => 'Actor',
      'directing' => 'Director',
      'writing' => 'Writer',
      'production' => 'Production',
      '' || null => 'Person',
      _ => department!,
    };
