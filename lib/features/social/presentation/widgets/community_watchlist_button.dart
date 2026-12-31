import 'package:flutter/material.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/features/movies/data/show_service.dart';
import 'package:flixie_app/features/profile/data/user_service.dart';
import 'package:flixie_app/models/activity_list_item.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'package:flixie_app/features/watchlist/presentation/watchlist_save_feedback.dart';

class CommunityWatchlistButton extends StatefulWidget {
  const CommunityWatchlistButton(
      {super.key,
      required this.item,
      this.featured = false,
      this.compact = false});
  final ActivityListItem item;
  final bool featured, compact;
  @override
  State<CommunityWatchlistButton> createState() =>
      CommunityWatchlistButtonState();
}

class CommunityWatchlistButtonState extends State<CommunityWatchlistButton> {
  bool _busy = false, _saved = false;
  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    final user = auth.dbUser;
    if (user == null || _busy) return;
    setState(() => _busy = true);
    try {
      if (widget.item.showId != null) {
        await ShowService.addToWatchlist(user.id, widget.item.showId!);
        if (auth.dbUser?.id != user.id) return;
        auth.updateUserList(showWatchlist: [
          {
            'userId': user.id,
            'showId': widget.item.showId,
            'removed': false,
            'show': {
              'id': widget.item.showId,
              'title': widget.item.mediaTitle,
              'posterPath': widget.item.mediaPosterPath
            }
          },
          ...?auth.dbUser?.showWatchlist
              ?.where((i) => i is! Map || i['showId'] != widget.item.showId)
        ]);
      } else {
        final entry =
            await UserService.addToWatchlist(user.id, widget.item.movieId!);
        if (auth.dbUser?.id != user.id) return;
        auth.updateUserList(movieWatchlist: [
          entry,
          ...?auth.dbUser?.movieWatchlist
              ?.where((i) => i.movieId != entry.movieId)
        ]);
      }
      auth.markChanged(ActivityArea.watchlist);
      if (mounted) setState(() => _saved = true);
      if (mounted &&
          widget.item.movieId != null &&
          auth.dbUser?.id == user.id) {
        await showWatchlistSaveFeedback(context,
            owner: user.id,
            movie: WatchlistMovieDetails(
                id: widget.item.movieId!,
                title: widget.item.mediaTitle ?? 'Film',
                posterPath: widget.item.mediaPosterPath),
            isCurrent: () => auth.dbUser?.id == user.id);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Couldn’t save to watchlist. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider?>()?.dbUser;
    // A title can also be removed from the library on its detail page.
    final saved = (_saved &&
            (widget.item.showId != null
                ? user?.showWatchlist == null
                : user?.movieWatchlist == null)) ||
        (widget.item.showId != null
            ? user?.showWatchlist?.any((i) =>
                    i is Map &&
                    i['showId'] == widget.item.showId &&
                    i['removed'] != true) ==
                true
            : user?.movieWatchlist?.any((i) =>
                    i.movieId == widget.item.movieId && i.removed != true) ==
                true);
    if (widget.featured || widget.compact) {
      final icon = Icon(saved ? Icons.check : Icons.bookmark_add_outlined,
          size: widget.featured ? 18 : 16);
      final label = Text(
          saved
              ? 'Saved'
              : _busy
                  ? 'Saving…'
                  : 'Watchlist',
          style: TextStyle(
              fontSize: widget.featured ? 15 : 13,
              fontWeight: FontWeight.w700));
      if (widget.featured && !saved) {
        return FilledButton.icon(
            onPressed: _busy ? null : _save,
            style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                minimumSize: const Size(48, 48)),
            icon: icon,
            label: label);
      }
      return TextButton(
          onPressed: _busy || saved ? null : _save,
          style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              foregroundColor: context.colors.primaryText,
              disabledForegroundColor:
                  saved ? context.colors.secondaryTint : context.colors.light),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(width: 4),
            Flexible(child: label)
          ]));
    }
    return TextButton.icon(
        onPressed: _busy || saved ? null : _save,
        icon: Icon(saved ? Icons.bookmark_added : Icons.bookmark_add_outlined),
        label: Text(saved
            ? 'Saved to watchlist'
            : _busy
                ? 'Saving…'
                : 'Watchlist'));
  }
}
