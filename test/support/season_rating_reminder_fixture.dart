import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flixie_app/features/movies/data/season_rating_reminder_service.dart';
import 'package:flixie_app/features/movies/models/season_rating.dart';
import 'package:flixie_app/features/movies/data/overall_show_rating_service.dart';

TvShow reminderShow(
        {bool complete = true,
        int number = 1,
        bool confirmedCount = true,
        String? finaleDate = '2022-04-08',
        int? count = 9,
        int showId = 95396}) =>
    TvShow(
      id: showId,
      name: 'Severance',
      numberOfSeasons: 2,
      seasons: [
        TvSeason(
            id: number,
            seasonNumber: number,
            name: 'Season $number',
            episodeCount: count,
            episodeCountConfirmed: confirmedCount,
            episodes: List.generate(
                9,
                (i) => TvEpisode(
                    id: number * 100 + i + 1,
                    seasonNumber: number,
                    episodeNumber: i + 1,
                    name: 'Episode ${i + 1}',
                    airDate: i == 8 ? finaleDate : '2022-02-18',
                    watched: complete || i < 8)))
      ],
    );

class ReminderAuth extends ChangeNotifier implements AuthProvider {
  ReminderAuth({String owner = 'fictional-season-casey'}) : user = _user(owner);
  User? user;
  int changes = 0;
  static User _user(String id) => User(
      id: id,
      username: 'Casey',
      email: '$id@example.invalid',
      iconColorId: 0,
      completedSetup: true,
      darkMode: true);
  void select(String? id) {
    user = id == null ? null : _user(id);
    notifyListeners();
  }

  @override
  User? get dbUser => user;
  @override
  int get activityVersion => changes;
  @override
  void markActivityChanged() {
    changes++;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class ReminderService extends SeasonRatingReminderService {
  TvShow current = reminderShow();
  double? rating;
  bool failRead = false, failSave = false, canRate = true;
  Completer<TvShow>? showGate;
  Completer<void>? saveGate;
  int showReads = 0, ratingReads = 0;
  final saves = <(String, int, int, double)>[];
  @override
  Future<TvShow> show(String owner, int showId) async {
    showReads++;
    if (failRead) throw StateError('Offline');
    return showGate == null ? current : await showGate!.future;
  }

  @override
  Future<SeasonRatings> ratings(String owner, int showId) async {
    ratingReads++;
    return SeasonRatings(showId: current.id, seasons: [
      SeasonRating(
          seasonId: 1,
          seasonNumber: current.seasons.first.seasonNumber,
          name: current.seasons.first.name,
          canRate: canRate,
          userRating: rating)
    ]);
  }

  @override
  Future<void> save(String owner, int showId, int season, double value) async {
    if (failSave) throw StateError('Offline');
    await saveGate?.future;
    saves.add((owner, showId, season, value));
    rating = value;
  }
}

class ReminderOverallService extends OverallShowRatingService {
  OverallShowRating value =
      const OverallShowRating(score: 8, recommendation: 'recommend');
  bool failLoad = false, failSave = false;
  int reads = 0;
  Completer<OverallShowRating>? readGate;
  Completer<void>? saveGate;
  final saves = <(int, String, int, String?)>[];
  @override
  Future<OverallShowRating> load(int showId, String viewer) async {
    reads++;
    if (failLoad) throw StateError('Fictional read failed');
    return readGate == null ? value : await readGate!.future;
  }

  @override
  Future<void> save(int showId, String viewer, int score,
      {String? recommendation}) async {
    if (failSave) throw StateError('Fictional save failed');
    await saveGate?.future;
    saves.add((showId, viewer, score, recommendation));
    value = OverallShowRating(score: score, recommendation: recommendation);
  }
}
