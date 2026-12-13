import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/core/utils/genre_catalogue.dart';
import '../models/offline_library_snapshot.dart';

enum OfflineTitleFilter { all, films, shows }

enum OfflineTitleSort { library, title, year }

List<String> offlineGenres(OfflineLibrarySnapshot snapshot) {
  final names = <String, String>{};
  for (final title in snapshot.titles) {
    for (final genre in title.genres) {
      final name = genre.trim();
      if (name.isNotEmpty && isVisibleGenre(name)) {
        names.putIfAbsent(name.toLowerCase(), () => name);
      }
    }
  }
  return names.values.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
}

List<OfflineSavedTitle> selectOfflineTitles(OfflineLibrarySnapshot snapshot,
    {String query = '',
    String? genre,
    OfflineTitleFilter filter = OfflineTitleFilter.all,
    OfflineTitleSort sort = OfflineTitleSort.library}) {
  final search = query.trim().toLowerCase();
  final items = snapshot.titles
      .where((title) =>
          title.title.toLowerCase().contains(search) &&
          (genre == null ||
              title.genres.any((g) =>
                  g.trim().toLowerCase() == genre.trim().toLowerCase())) &&
          (filter == OfflineTitleFilter.all ||
              title.isShow == (filter == OfflineTitleFilter.shows)))
      .toList();
  if (sort != OfflineTitleSort.library) {
    items.sort((a, b) {
      if (sort == OfflineTitleSort.year) {
        final year =
            (offlineReleaseYear(b) ?? 0).compareTo(offlineReleaseYear(a) ?? 0);
        if (year != 0) return year;
      }
      final name = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      return name != 0 ? name : a.key.compareTo(b.key);
    });
  }
  return items;
}

int? offlineReleaseYear(OfflineSavedTitle title) =>
    DateTime.tryParse(title.releaseDate ?? '')?.year;

/// Viewing dates are calendar dates, not timestamps to shift into another day.
DateTime? offlineDiaryDay(MovieWatchEntry entry) {
  final date = DateTime.tryParse(entry.watchedAt ?? '');
  return date == null ? null : DateTime(date.year, date.month, date.day);
}

List<MovieWatchEntry> selectOfflineDiary(OfflineLibrarySnapshot snapshot,
    {String query = ''}) {
  final search = query.trim().toLowerCase();
  final entries = snapshot.diary
      .where((entry) =>
          entry.userId == snapshot.userId &&
          !entry.removed &&
          (entry.movie?.title ?? 'Film ${entry.movieId}')
              .toLowerCase()
              .contains(search))
      .toList();
  entries.sort((a, b) {
    final ad = offlineDiaryDay(a), bd = offlineDiaryDay(b);
    if (ad == null && bd != null) return 1;
    if (ad != null && bd == null) return -1;
    final date = ad == null ? 0 : bd!.compareTo(ad);
    return date != 0 ? date : a.id.compareTo(b.id);
  });
  return entries;
}

/// Only a known earlier calendar-day watch establishes a rewatch in this copy.
Set<String> offlineRewatchIds(List<MovieWatchEntry> entries) {
  final earliest = <int, DateTime>{};
  for (final entry in entries) {
    final date = offlineDiaryDay(entry);
    if (date != null &&
        (earliest[entry.movieId] == null ||
            date.isBefore(earliest[entry.movieId]!))) {
      earliest[entry.movieId] = date;
    }
  }
  return {
    for (final entry in entries)
      if (offlineDiaryDay(entry)?.isAfter(earliest[entry.movieId]!) == true)
        entry.id,
  };
}

OfflineAvailability? offlineTitleAvailability(
    OfflineLibrarySnapshot snapshot, OfflineSavedTitle title) {
  final saved = snapshot.availability[title.key];
  return saved?.region == snapshot.region ? saved : null;
}

String offlineOfferType(WatchProvider provider) {
  final labels = <String>[
    if (provider.availabilityTypes
        .any((type) => {'stream', 'streaming', 'flatrate'}.contains(type)))
      'Streaming',
    if (provider.availabilityTypes.contains('free')) 'Free',
    if (provider.availabilityTypes.contains('ads')) 'With ads',
    if (provider.isRental) 'Rent',
    if (provider.isPurchase) 'Buy',
  ];
  return labels.isEmpty ? 'Offer type not confirmed' : labels.join(' / ');
}

/// A saved subscription choice alone does not establish an included offer.
bool offlineOfferOnYourServices(
        OfflineLibrarySnapshot snapshot, WatchProvider offer) =>
    snapshot.selectedProviderIds.contains(offer.id) && offer.isIncludedOffer;

List<WatchProvider> offlineYourServiceOffers(
        OfflineLibrarySnapshot snapshot, OfflineSavedTitle title) =>
    offlineTitleAvailability(snapshot, title)
        ?.offers
        .where((offer) => offlineOfferOnYourServices(snapshot, offer))
        .toList(growable: false) ??
    const [];

String offlineOfferSummary(
    OfflineLibrarySnapshot snapshot, OfflineSavedTitle title) {
  final saved = offlineTitleAvailability(snapshot, title);
  if (saved == null) return 'Provider details not saved';
  if (saved.offers.isEmpty) return 'No saved provider offers';
  final preferred = offlineYourServiceOffers(snapshot, title);
  final offers = preferred.isEmpty ? saved.offers.take(1) : preferred;
  return offers
      .map((offer) => '${offer.providerName} · ${offlineOfferType(offer)}')
      .toSet()
      .join('\n');
}

String? offlineNotePreview(String? note) {
  final text = note?.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text == null || text.isEmpty) return null;
  if (text.length <= 160) return text;
  final sentence = RegExp(r'^.{1,160}?[.!?](?=\s|$)').firstMatch(text);
  if (sentence != null) return sentence.group(0);
  // Runes preserve supplementary Unicode characters in the short preview.
  return '${String.fromCharCodes(text.runes.take(160))}…';
}

List<String> offlineCompanionNames(MovieWatchEntry entry, String? guestName) =>
    [
      ...{
        for (final person in [...entry.allCompanions, ...entry.groupCompanions])
          if (person.id != entry.userId) person.id: person,
      }.values.map((person) => person.username),
      if (guestName?.trim().isNotEmpty == true) guestName!.trim(),
    ].where((name) => name.trim().isNotEmpty).toList();
