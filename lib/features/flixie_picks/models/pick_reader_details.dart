import 'package:flixie_app/models/friendship.dart';

class PickReaderDetails {
  const PickReaderDetails({this.ratings = const {}, this.watches = const {}});

  final Map<String, int> ratings;
  final Map<String, PickWatchMemory> watches;

  factory PickReaderDetails.fromJson(Map<String, dynamic> json) {
    // Older API releases return just the score map.
    final scores = json['ratings'] as Map? ?? json;
    final entries = json['watches'] as Map? ?? const {};
    return PickReaderDetails(
      ratings: {
        for (final entry in scores.entries)
          if (entry.value is int && entry.value >= 1 && entry.value <= 10)
            entry.key as String: entry.value as int
      },
      watches: {
        for (final entry in entries.entries)
          entry.key as String:
              PickWatchMemory.fromJson(entry.value as Map<String, dynamic>)
      },
    );
  }
}

class PickWatchMemory {
  const PickWatchMemory(
      {this.date,
      this.cinema = false,
      this.notes = '',
      this.companions = const [],
      this.externalName = ''});
  final DateTime? date;
  final bool cinema;
  final String notes, externalName;
  final List<FriendshipUser> companions;

  factory PickWatchMemory.fromJson(Map<String, dynamic> json) =>
      PickWatchMemory(
        date: DateTime.tryParse(json['watchedAt'] as String? ?? '')?.toUtc(),
        cinema: json['watchedAtCinema'] == true,
        notes: json['notes'] as String? ?? '',
        externalName: json['externalName'] as String? ?? '',
        companions: (json['companions'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(FriendshipUser.fromJson)
            .toList(),
      );
}
