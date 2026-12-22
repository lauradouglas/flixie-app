import 'dart:io';

import 'package:flixie_app/features/offline_library/data/offline_library_store.dart';
import 'package:flixie_app/features/offline_library/models/offline_library_snapshot.dart';
import 'package:flixie_app/models/movie_watch_entry.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watchlist_movie.dart';

import 'offline_library_fixture.dart';

User largeOfflineLibrary() => offlineCasey().copyWith(
      movieWatchlist: [
        for (var id = 1; id <= 299; id++)
          WatchlistMovie(
            id: 'saved-$id',
            userId: 'fictional-casey',
            movieId: id,
            movie: WatchlistMovieDetails(id: id, title: 'Fixture $id'),
          ),
      ],
    );

List<MovieWatchEntry> largeOfflineDiary() => [
      for (var i = 0; i < 500; i++)
        MovieWatchEntry.fromJson({
          ...offlineDiaryEntry.toJson(),
          'id': 'entry-$i',
          'watchedAt': DateTime.utc(2026, 12, 22)
              .subtract(Duration(days: i))
              .toIso8601String(),
        }),
    ];

class CountingOfflineStore extends OfflineLibraryStore {
  CountingOfflineStore(Directory directory)
      : super(directory: () async => directory);
  int writes = 0;

  @override
  Future<void> write(OfflineLibrarySnapshot snapshot,
      {required bool Function() isCurrent}) {
    writes++;
    return super.write(snapshot, isCurrent: isCurrent);
  }
}
