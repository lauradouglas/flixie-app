import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/analytics/flixie_analytics.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../controllers/search_watchlist_controller.dart';

class SearchWatchlistScope extends StatelessWidget {
  const SearchWatchlistScope({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final owner =
        context.select<AuthProvider?, String?>((auth) => auth?.dbUser?.id);
    return ChangeNotifierProvider(
        key: ValueKey(owner),
        create: (_) {
          if (owner == null) {
            unawaited(GuestWatchlistStore.instance
                .refreshSnapshot()
                .catchError((Object _) {}));
          }
          return SearchWatchlistController();
        },
        lazy: false,
        child: child);
  }
}

class SearchSaveButton extends StatelessWidget {
  const SearchSaveButton({super.key, required this.title});
  final MovieShort title;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider?>();
    if (auth == null || title.id <= 0) return const SizedBox.shrink();
    final (owner, saved) =
        context.select<AuthProvider, (String?, bool)>((auth) {
      final user = auth.dbUser;
      return (
        user?.id,
        user != null && SearchWatchlistController.contains(user, title)
      );
    });
    if (owner == null) {
      final store = GuestWatchlistStore.instance;
      return ListenableBuilder(
          listenable: store,
          builder: (context, _) => _button(
              context,
              store.homeKeys.contains(title.homeKey),
              () => GuestAccess.require(context,
                  intent: 'watchlist',
                  mediaTitle: title.name,
                  mediaPoster: title.poster,
                  path: '/${title.isShow ? 'shows' : 'movies'}/${title.id}')));
    }
    final busy = context.select<SearchWatchlistController, bool>(
        (s) => s.pending(owner, title.homeKey));
    return _button(context, saved,
        busy ? null : () => _toggle(context, auth, owner, !saved));
  }

  Widget _button(BuildContext context, bool saved, VoidCallback? onPressed) =>
      IconButton(
          tooltip: saved
              ? 'Remove ${title.name} from Watchlist'
              : 'Add ${title.name} to Watchlist',
          style: IconButton.styleFrom(
              minimumSize: const Size.square(46),
              backgroundColor: saved
                  ? context.colors.secondary.withValues(alpha: .12)
                  : context.colors.surfaceElevated,
              foregroundColor:
                  saved ? context.colors.secondary : context.colors.primaryText,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
          onPressed: onPressed,
          icon: onPressed == null
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(
                  saved
                      ? Icons.bookmark_added_outlined
                      : Icons.bookmark_add_outlined,
                  size: 22));

  Future<void> _toggle(
      BuildContext context, AuthProvider auth, String owner, bool add) async {
    final actions = context.read<SearchWatchlistController>();
    final analytics = context.read<AnalyticsController?>();
    final type = title.isShow ? 'show' : 'movie';
    bool current() => context.mounted && auth.dbUser?.id == owner;
    void message(String text) {
      if (!current()) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(text), duration: const Duration(seconds: 2)));
    }

    try {
      if (!await actions.change(auth, title, add: add)) return;
    } catch (_) {
      message('Couldn’t update your watchlist. Try again.');
      return;
    }
    if (auth.dbUser?.id != owner) return;
    if (analytics != null) {
      final event = add
          ? analytics.watchlistAdded(
              contentType: type, contentId: title.id, source: 'search')
          : analytics.watchlistRemoved(
              contentType: type, contentId: title.id, source: 'search');
      unawaited(event.catchError((Object _) {}));
    }
    if (!context.mounted) return;
    if (add && !title.isShow) {
      await showWatchlistSaveFeedback(context,
          owner: owner,
          isCurrent: current,
          movie: WatchlistMovieDetails(
              id: title.id,
              title: title.name,
              posterPath: title.poster,
              releaseDate: title.releaseDate));
    } else {
      message(add ? 'Added to your watchlist' : 'Removed from your watchlist');
    }
  }
}
