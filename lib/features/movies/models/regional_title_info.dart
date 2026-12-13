class RegionalRelease {
  const RegionalRelease(this.type, this.date, this.certification);
  final int type;
  final DateTime date;
  final String? certification;
  String get label =>
      const {
        1: 'Premiere',
        2: 'Limited cinema',
        3: 'Cinema',
        4: 'Digital',
        5: 'Physical',
        6: 'TV',
      }[type] ??
      'Release';
}

class RegionalTitleData {
  const RegionalTitleData(this.region, this.certifications, this.releases);
  final String region;
  final List<String> certifications;
  final List<RegionalRelease> releases;
  String get countryLabel => region == 'GB' ? 'UK' : region;

  factory RegionalTitleData.fromJson(Map<String, dynamic> json, String region) {
    if (json['region'] != region ||
        json['certifications'] is! List ||
        json['releases'] is! List) {
      throw const FormatException('Invalid regional title information');
    }
    final ratings = (json['certifications'] as List)
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    final releases = <RegionalRelease>[];
    for (final row in (json['releases'] as List).whereType<Map>()) {
      final date = DateTime.tryParse(row['date']?.toString() ?? '');
      final type = row['type'];
      if (date == null || type is! int || type < 1 || type > 6) continue;
      final rating = row['certification']?.toString().trim();
      releases.add(RegionalRelease(
          type, date, rating == null || rating.isEmpty ? null : rating));
    }
    return RegionalTitleData(region, ratings, releases);
  }

  List<String> ratingsFor(Set<int> types) => releases
      .where((r) => types.contains(r.type))
      .map((r) => r.certification)
      .whereType<String>()
      .toSet()
      .toList();

  List<String> get heroRatings {
    final cinema = ratingsFor({2, 3});
    return cinema.isNotEmpty ? cinema : certifications;
  }
}
