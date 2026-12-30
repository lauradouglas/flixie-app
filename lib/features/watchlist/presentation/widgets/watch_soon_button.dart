import 'package:flixie_app/core/widgets/flixie_toast.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../controllers/watch_soon_controller.dart';

class WatchSoonButton extends StatefulWidget {
  const WatchSoonButton(
      {super.key, required this.movie, this.closeOnSave = false});
  final bool closeOnSave;
  final WatchlistMovieDetails movie;
  @override
  State<WatchSoonButton> createState() => _WatchSoonButtonState();
}

class _WatchSoonButtonState extends State<WatchSoonButton> {
  WatchSoonController? _controller;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = context.read<WatchSoonController?>();
    if (!identical(controller, _controller)) {
      _controller = controller;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller?.activate();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final controller = context.watch<WatchSoonController?>();
    if (controller == null) return const SizedBox.shrink();
    final selected = controller.contains(movie.id);
    return Semantics(
        toggled: selected,
        child: TextButton.icon(
            onPressed: controller.saving(movie.id) ||
                    (!controller.loaded && controller.loading)
                ? null
                : () async {
                    final saved = await controller.set(movie, !selected);
                    if (saved &&
                        widget.closeOnSave &&
                        context.mounted &&
                        ModalRoute.of(context)?.isCurrent == true) {
                      Navigator.pop(context);
                    }
                    if (!saved && context.mounted) {
                      ScaffoldMessenger.of(context).showFlixieToast(FlixieToast(
                          type: FlixieToastType.error,
                          content: const Text(
                              'Couldn’t save Watch soon. Try again.')));
                    }
                  },
            icon: Icon(
                selected
                    ? Icons.bookmark_added_outlined
                    : Icons.bookmark_add_outlined,
                size: 18),
            label: Text(selected
                ? (widget.closeOnSave
                    ? 'Remove from Watch soon'
                    : 'Watching soon')
                : 'Watch soon')));
  }
}
