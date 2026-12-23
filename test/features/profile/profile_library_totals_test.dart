import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/profile/presentation/widgets/profile_library_totals.dart';
import 'package:flixie_app/models/favorite_movie.dart';
import 'package:flixie_app/models/user.dart';
import 'package:flixie_app/models/watched_movie.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Seen extends WatchedMovie {
  const _Seen(int id, {super.removed})
      : super(id: 'seen', userId: 'viewer', movieId: id);
  @override
  Map<String, dynamic> toJson() => throw StateError('Serialised watched film');
}

class _Saved extends WatchlistMovie {
  const _Saved(int id, {super.removed})
      : super(id: 'saved', userId: 'viewer', movieId: id);
  @override
  Map<String, dynamic> toJson() => throw StateError('Serialised saved film');
}

class _Favourite extends FavoriteMovie {
  const _Favourite(int id, {super.removed})
      : super(id: 'favourite', userId: 'viewer', movieId: id);
  @override
  Map<String, dynamic> toJson() => throw StateError('Serialised favourite');
}

void main() {
  testWidgets(
      'both layouts count active films and shows without serialising the library',
      (tester) async {
    final user = User.fromJson({'id': 'viewer'}).copyWith(watchedMovies: [
      for (var n = 0; n < 501; n++) _Seen(n),
      const _Seen(501, removed: true)
    ], watchedShows: const [
      {'removed': false},
      {'removed': true},
      null,
      'invalid'
    ], movieWatchlist: const [
      _Saved(348, removed: false),
      _Saved(557, removed: true)
    ], showWatchlist: const [
      {},
      {'removed': false}
    ], favoriteMovies: const [
      _Favourite(348, removed: true)
    ], favoriteShows: const [
      {'removed': true}
    ]);
    for (final tablet in [false, true]) {
      await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
              body: ProfileLibraryTotals(user: user, tablet: tablet))));
      expect(tester.takeException(), isNull);
      expect(find.text('502'), findsOneWidget);
      expect(find.text('501 films · 1 show'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1 film · 2 shows'), findsOneWidget);
      expect(find.text('0 films · 0 shows'), findsOneWidget);
    }
  });
}
