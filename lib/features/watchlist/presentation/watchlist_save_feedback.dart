import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flixie_app/features/saved_for_us/presentation/widgets/save_for_us_sheet.dart';
import 'package:flixie_app/models/movie_short.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/core/auth/auth_provider.dart';
import 'package:flixie_app/core/storage/account_guidance_store.dart';
import 'package:flixie_app/core/widgets/account_prompt_guard.dart';
import 'package:flixie_app/core/widgets/flixie_prompt_sheet.dart';
import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import 'controllers/watch_soon_controller.dart';

/// The film must already be persisted and published in the actor's library.
Future<void> showWatchlistSaveFeedback(BuildContext context,
    {required String owner,
    required WatchlistMovieDetails movie,
    required bool Function() isCurrent,
    SnackBarAction? quietAction,
    AccountGuidanceStore store = const AccountGuidanceStore()}) async {
  bool active() =>
      context.mounted &&
      isCurrent() &&
      context.read<AuthProvider>().dbUser?.id == owner;
  if (!active() || ModalRoute.of(context)?.isCurrent == false) {
    return;
  }
  final ready = context.read<AuthProvider>().dbUser?.completedSetup == true;
  final first =
      ready && await store.claim(owner, 'film-saved', isCurrent: active);
  if (!context.mounted ||
      !active() ||
      ModalRoute.of(context)?.isCurrent == false) {
    return;
  }
  final route = ModalRoute.of(context);
  if (first && route?.isCurrent != false) {
    var openWatchlist = false;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    await showFlixiePromptSheet<void>(
        context: context,
        maxHeightFraction: .88,
        maxWidth: 560,
        builder: (_) => AccountPromptGuard(
            owner: owner,
            child: SavedFilmGuidance(
                movie: movie,
                isCurrent: active,
                onWatchlist: () => openWatchlist = true)));
    if (context.mounted && openWatchlist && active()) {
      context.go('/watchlist');
    }
    return;
  }
  ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
      type: FlixieToastType.success,
      content: Text('${movie.title} saved to Watchlist'),
      action: quietAction ??
          SnackBarAction(
              label: 'Watchlist',
              onPressed: () {
                if (active()) context.go('/watchlist');
              })));
}

class SavedFilmGuidance extends StatefulWidget {
  const SavedFilmGuidance(
      {super.key,
      required this.movie,
      required this.isCurrent,
      required this.onWatchlist});
  final WatchlistMovieDetails movie;
  final bool Function() isCurrent;
  final VoidCallback onWatchlist;
  @override
  State<SavedFilmGuidance> createState() => _SavedFilmGuidanceState();
}

class _SavedFilmGuidanceState extends State<SavedFilmGuidance> {
  bool _saving = false;
  String? _error;
  Future<void> _soon(WatchSoonController controller) async {
    if (_saving || !widget.isCurrent()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final saved = await controller.set(widget.movie, true);
    if (!mounted || !widget.isCurrent()) return;
    setState(() {
      _saving = false;
      _error = saved
          ? null
          : 'Your film is saved. Couldn’t save Watch soon. Try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WatchSoonController?>();
    final soon = controller?.contains(widget.movie.id) == true;
    final path = widget.movie.posterPath;
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.check, color: context.colors.secondary, size: 18),
            const SizedBox(width: 6),
            Text('Saved', style: TextStyle(color: context.colors.secondary))
          ]),
          const SizedBox(height: 10),
          Text('${widget.movie.title} is in your watchlist',
              style: text.headlineSmall),
        ])),
        if (MediaQuery.textScalerOf(context).scale(1) <= 1.4) ...[
          const SizedBox(width: 12),
          Image.asset('assets/splash/pip/ticket.png',
              width: 62,
              height: 66,
              fit: BoxFit.contain,
              excludeFromSemantics: true),
        ]
      ]),
      const SizedBox(height: 18),
      Text('Find it in Watchlist whenever you’re choosing a film.',
          style: text.bodyMedium),
      Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
              onPressed: _saving
                  ? null
                  : () {
                      widget.onWatchlist();
                      Navigator.pop(context);
                    },
              child: const Text('View Watchlist'))),
      SaveForUsAction(
          MovieShort(
              id: widget.movie.id,
              name: widget.movie.title,
              poster: widget.movie.posterPath),
          enabled: !_saving),
      if (controller != null) ...[
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (path?.isNotEmpty == true) ...[
            SizedBox(
                width: 52,
                height: 78,
                child: CachedNetworkImage(
                    imageUrl: path!.startsWith('http')
                        ? path
                        : 'https://image.tmdb.org/t/p/w185$path',
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) =>
                        const Icon(Icons.local_movies_outlined))),
            const SizedBox(width: 14),
          ],
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Want to watch it soon?', style: text.titleMedium),
                const SizedBox(height: 4),
                Text(
                    soon
                        ? 'It’ll be easy to find on Home.'
                        : 'Keep it easy to find on Home.',
                    style: text.bodyMedium),
              ]))
        ]),
        const SizedBox(height: 18),
        if (_error != null)
          Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!,
                  style: TextStyle(color: context.colors.danger),
                  semanticsLabel: _error)),
        FilledButton.icon(
            onPressed: _saving || soon ? null : () => _soon(controller),
            icon: Icon(soon ? Icons.check : Icons.bookmark_add_outlined),
            label: Text(_saving
                ? 'Saving…'
                : soon
                    ? 'Added to Watch soon'
                    : 'Add to Watch soon')),
      ],
      const SizedBox(height: 6),
      TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Done')),
    ]);
  }
}
