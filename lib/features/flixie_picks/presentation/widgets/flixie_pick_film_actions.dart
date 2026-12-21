import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/features/guest/presentation/guest_access.dart';
import 'package:flixie_app/features/movies/data/movie_service.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/movies/presentation/widgets/title_rating_editor.dart';
import 'package:flixie_app/features/movies/presentation/widgets/write_review_sheet.dart';
import 'package:flixie_app/features/watchlist/data/guest_watchlist_store.dart';
import 'package:flixie_app/features/watchlist/presentation/controllers/watchlist_actions_controller.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';
import '../../models/flixie_pick.dart';

/// Editorial controls delegate writes and editors to their existing owners.
/// The article supplies the score from its single reader-scoped request.
class FlixiePickFilmActions extends StatefulWidget {
  const FlixiePickFilmActions(
      {super.key,
      required this.film,
      this.rating,
      this.watchlist = WatchlistActionsController.instance});
  final FlixiePickFilm film;
  final int? rating;
  final WatchlistActionsController watchlist;
  @override
  State<FlixiePickFilmActions> createState() => _FlixiePickFilmActionsState();
}

class _FlixiePickFilmActionsState extends State<FlixiePickFilmActions> {
  bool _busy = false;
  String? _error;
  bool _current(String? owner) =>
      mounted && context.read<AuthProvider>().dbUser?.id == owner;

  Future<void> _run(String intent) async {
    if (_busy) return;
    final auth = context.read<AuthProvider>(), film = widget.film;
    final owner = auth.dbUser?.id;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Guest saving and rating retain the existing local draft behaviour.
      if (!await GuestAccess.require(context,
          path: '/${film.isShow ? "shows" : "movies"}/${film.mediaId}',
          intent: intent,
          mediaTitle: film.title)) {
        return;
      }
      if (!_current(owner) || owner == null) return;
      if (intent == 'watchlist') {
        if (!await auth.ensureLibraryLoaded()) {
          throw StateError('Watchlist could not be loaded');
        }
        if (!mounted || !_current(owner)) return;
        if (film.isShow) {
          final saved = _hasShow(auth.dbUser?.showWatchlist, film.mediaId);
          if (saved) {
            await ShowService.removeFromWatchlist(owner, film.mediaId);
          } else {
            await ShowService.addToWatchlist(owner, film.mediaId);
          }
          if (!mounted || !_current(owner)) return;
          auth.updateUserList(showWatchlist: [
            ...?auth.dbUser?.showWatchlist
                ?.where((item) => _showId(item) != film.mediaId),
            if (!saved)
              {
                'showId': film.mediaId,
                'createdAt': DateTime.now().toUtc().toIso8601String(),
                'show': {
                  'id': film.mediaId,
                  'title': film.title,
                  'posterPath': film.posterPath
                }
              },
          ]);
          auth.markChanged(ActivityArea.watchlist);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  '${film.title} ${saved ? "removed from" : "saved to"} Watchlist')));
          return;
        }
        final saved = auth.dbUser!.isMovieInWatchlist(film.mediaId);
        final result = await (saved
            ? widget.watchlist.removeFromWatchlist(owner, film.mediaId)
            : widget.watchlist.addToWatchlist(owner, film.mediaId));
        if (!mounted || !_current(owner)) return;
        auth.updateUserList(movieWatchlist: [
          ...?auth.dbUser?.movieWatchlist
              ?.where((item) => item.movieId != film.mediaId),
          if (!saved) result,
        ]);
        auth.markChanged(ActivityArea.watchlist);
        if (!mounted) return;
        if (!saved && result.movie != null) {
          await showWatchlistSaveFeedback(context,
              owner: owner,
              movie: result.movie!,
              isCurrent: () => _current(owner));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(saved
                  ? '${film.title} removed from Watchlist'
                  : '${film.title} saved to Watchlist')));
        }
      } else {
        if (!mounted || !_current(owner)) return;
        final service = film.isShow ? null : context.read<MovieService>();
        final showRating = film.isShow
            ? await ShowService.getUserShowRating(film.mediaId, owner)
            : null;
        final movieRating = film.isShow
            ? null
            : await service!.getUserMovieRating(film.mediaId, owner);
        final rating = (
          rating: film.isShow
              ? (showRating?['rating'] as num?)?.toInt()
              : movieRating?.rating,
          recommended: film.isShow
              ? switch (showRating?['recommendation']) {
                  'recommend' => true,
                  'avoid' => false,
                  _ => null
                }
              : movieRating?.recommended
        );
        if (!mounted || !_current(owner)) return;
        if (intent == 'rate') {
          await showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              useSafeArea: true,
              isScrollControlled: true,
              builder: (sheet) => AccountPromptGuard(
                  owner: owner,
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(sheet).height * .85),
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: TitleRatingEditor(
                              title: 'How was ${film.title}?',
                              initialRating: rating.rating,
                              initialRecommendation: rating.recommended == null
                                  ? null
                                  : rating.recommended!
                                      ? 'recommend'
                                      : 'avoid',
                              onSave: (value, recommendation) async {
                                if (!mounted || !_current(owner)) return;
                                if (film.isShow) {
                                  await ShowService.addShowRating(
                                      film.mediaId, owner, value,
                                      recommendation: recommendation);
                                } else {
                                  await service!.addMovieRating(
                                      film.mediaId,
                                      owner,
                                      value,
                                      recommendation == null ||
                                              recommendation == 'neutral'
                                          ? null
                                          : recommendation == 'recommend');
                                }
                                if (!_current(owner) || !sheet.mounted) return;
                                auth.markChanged(ActivityArea.recommendations);
                                Navigator.pop(sheet);
                              })))));
        } else {
          final history = film.isShow
              ? null
              : await widget.watchlist
                  .getMovieWatchHistory(owner, film.mediaId);
          if (!mounted || !_current(owner)) return;
          await showModalBottomSheet<void>(
              context: context,
              useRootNavigator: true,
              useSafeArea: true,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => AccountPromptGuard(
                  owner: owner,
                  child: WriteReviewSheet(
                      movieId: film.isShow ? null : film.mediaId,
                      showId: film.isShow ? film.mediaId : null,
                      mediaPoster: film.posterPath,
                      userId: owner,
                      mediaTitle: film.title,
                      initialRating: rating.rating?.toDouble(),
                      initialRecommended: rating.recommended,
                      watchEntries: history ?? const [],
                      onSubmitted: (_) {
                        if (!mounted || !_current(owner)) return;
                        auth.invalidateCachedReviews();
                        auth.markChanged(ActivityArea.recommendations);
                      })));
        }
      }
    } catch (_) {
      if (_current(owner)) {
        setState(() => _error =
            'Couldn’t ${intent == 'watchlist' ? 'update Watchlist' : 'open the editor'}. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    // A public reader can be embedded without account providers in previews.
    if (auth == null) return const SizedBox.shrink();
    return ListenableBuilder(
        listenable: GuestWatchlistStore.instance,
        builder: (context, _) {
          final saved = auth.dbUser == null
              ? GuestWatchlistStore.instance.homeKeys
                  .contains(widget.film.homeKey)
              : widget.film.isShow
                  ? _hasShow(auth.dbUser?.showWatchlist, widget.film.mediaId)
                  : auth.dbUser!.isMovieInWatchlist(widget.film.mediaId);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                    key: ValueKey('picks-action-row-${widget.film.id}'),
                    builder: (context, constraints) {
                      final buttons = [
                        _button(
                            'save',
                            saved ? 'Saved' : 'Watchlist',
                            saved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_add_outlined,
                            () => _run('watchlist'),
                            selected: saved),
                        _button(
                            'rate',
                            widget.rating == null ? 'Rate' : 'Your rating',
                            widget.rating == null
                                ? Icons.star_outline_rounded
                                : Icons.star_rounded,
                            () => _run('rate'),
                            selected: widget.rating != null),
                        _button('review', 'Review', Icons.edit_outlined,
                            () => _run('review')),
                      ];
                      // Keep the row stable when Watchlist becomes Saved, and
                      // reflow before scaled labels would break inside a word.
                      final labelStyle = Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(fontWeight: FontWeight.w600);
                      var widestLabel = 0.0;
                      for (final label in [
                        'Watchlist',
                        widget.rating == null ? 'Rate' : 'Your rating',
                        'Review'
                      ]) {
                        final painter = TextPainter(
                            text: TextSpan(text: label, style: labelStyle),
                            textDirection: Directionality.of(context),
                            textScaler: MediaQuery.textScalerOf(context),
                            locale: Localizations.maybeLocaleOf(context),
                            maxLines: 1)
                          ..layout();
                        if (painter.width > widestLabel) {
                          widestLabel = painter.width;
                        }
                        painter.dispose();
                      }
                      if ((constraints.maxWidth - 16) / 3 >= widestLabel + 8) {
                        return IntrinsicHeight(
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              for (var i = 0; i < buttons.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(child: buttons[i]),
                              ],
                            ]));
                      }
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < buttons.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              buttons[i],
                            ],
                          ]);
                    }),
                if (_busy)
                  const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Opening…',
                          semanticsLabel: 'Opening film action')),
                if (_error != null)
                  Text(_error!, style: Theme.of(context).textTheme.bodyMedium),
              ]);
        });
  }

  Widget _button(String action, String label, IconData icon, VoidCallback onTap,
      {bool selected = false}) {
    final colors = context.colors;
    return Semantics(
        selected: selected,
        label: action == 'rate' && selected
            ? 'Your rating: ${widget.rating} out of 10'
            : null,
        child: TextButton(
            key: ValueKey('picks-$action-${widget.film.id}'),
            onPressed: _busy ? null : onTap,
            style: TextButton.styleFrom(
                foregroundColor: selected ? colors.warning : colors.white,
                backgroundColor: selected
                    ? colors.warning.withValues(alpha: .12)
                    : colors.surfaceElevated,
                minimumSize: const Size(44, 64),
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (action == 'rate' && selected)
                Wrap(
                    spacing: 3,
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(icon, size: 18),
                      Text('${widget.rating}/10',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                  color: colors.warning,
                                  fontWeight: FontWeight.w800)),
                    ])
              else
                Icon(icon, size: 20),
              const SizedBox(height: 5),
              Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? colors.warning : colors.white,
                      fontWeight: FontWeight.w600)),
            ])));
  }
}

int? _showId(dynamic item) => item is Map
    ? int.tryParse('${item['showId'] ?? item['id']}')
    : int.tryParse('$item');
bool _hasShow(List<dynamic>? items, int id) =>
    items?.any((item) => _showId(item) == id) ?? false;
