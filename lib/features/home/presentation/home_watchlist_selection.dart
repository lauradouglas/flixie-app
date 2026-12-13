import 'package:flixie_app/features/movies/domain/release_status.dart';
import 'package:flixie_app/models/watch_provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../models/home_watchlist_pick.dart';

/// A small Home preview must not start a metadata scan of an entire library.
/// Recent catalogue dates choose candidates only; they never prove availability.
List<WatchlistMovieDetails> homeWatchlistCandidates(
    List<WatchlistMovieDetails> saved,
    {DateTime? now,
    int limit = 24}) {
  final today = _day(now ?? DateTime.now());
  final indices = {for (var i = 0; i < saved.length; i++) saved[i].id: i};
  final result =
      saved.where((m) => m.id > 0 && m.title.trim().isNotEmpty).toList();
  result.sort((a, b) {
    DateTime? date(WatchlistMovieDetails m) {
      final value = releaseCalendarDate(m.releaseDate);
      return value == null ? null : _day(value);
    }

    final ad = date(a), bd = date(b);
    final af = ad?.isAfter(today) == true, bf = bd?.isAfter(today) == true;
    if (af != bf) return af ? 1 : -1;
    if (!af && (ad != null) != (bd != null)) return ad != null ? -1 : 1;
    if (!af && ad != null && bd != null) {
      final newest = bd.compareTo(ad);
      if (newest != 0) return newest;
    }
    return indices[a.id]!.compareTo(indices[b.id]!);
  });
  return result.take(limit).toList(growable: false);
}

List<HomeWatchlistPick> selectHomeWatchlistPicks(
    List<WatchlistMovieDetails> saved, Map<int, HomeWatchlistEvidence> evidence,
    {required Set<int> selectedProviders, DateTime? now}) {
  final today = _day(now ?? DateTime.now());
  final order = {for (var i = 0; i < saved.length; i++) saved[i].id: i};
  final picks = <HomeWatchlistPick>[];
  for (final movie in saved) {
    final data = evidence[movie.id];
    final consumer =
        data?.releases?.where((r) => {2, 3, 4, 5, 6}.contains(r.type)).toList();
    final past = consumer?.where((r) => !_day(r.date).isAfter(today)).toList();
    final upcoming = consumer?.isNotEmpty == true
        ? past!.isEmpty
        : isNotReleasedYet(date: movie.releaseDate, now: today);
    if (upcoming) continue;
    final recent = past
            ?.where((r) => today.difference(_day(r.date)).inDays < 28)
            .toList() ??
        [];
    final cinema = recent.where((r) => r.type == 2 || r.type == 3).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final digital = recent.where((r) => r.type == 4).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final offers = data?.offers ?? const <WatchProvider>[];
    final included = offers
        .where((p) =>
            p.isIncludedOffer && !p.isFree && selectedProviders.contains(p.id))
        .toList();
    final free = offers
        .where((p) => p.isFree && selectedProviders.contains(p.id))
        .toList();
    final (kind, matches) = included.isNotEmpty
        ? (HomeWatchlistKind.included, included)
        : (HomeWatchlistKind.free, free);
    final highlights = [
      if (cinema.isNotEmpty) _day(cinema.first.date),
      if (digital.isNotEmpty && matches.isNotEmpty) _day(digital.first.date),
    ]..sort((a, b) => b.compareTo(a));
    if (matches.isNotEmpty) {
      picks.add(HomeWatchlistPick(movie, kind,
          provider: matches.first.providerName,
          recentRelease: highlights.firstOrNull));
    } else if (cinema.isNotEmpty) {
      picks.add(HomeWatchlistPick(movie, HomeWatchlistKind.cinema,
          recentRelease: _day(cinema.first.date)));
    }
  }
  picks.sort((a, b) {
    if ((a.recentRelease != null) != (b.recentRelease != null)) {
      return a.recentRelease != null ? -1 : 1;
    }
    if (a.recentRelease != null && b.recentRelease != null) {
      final newest = b.recentRelease!.compareTo(a.recentRelease!);
      if (newest != 0) return newest;
    }
    final type = a.kind.index.compareTo(b.kind.index);
    return type != 0 ? type : order[a.movie.id]!.compareTo(order[b.movie.id]!);
  });
  return picks.take(3).toList(growable: false);
}

DateTime _day(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day);
