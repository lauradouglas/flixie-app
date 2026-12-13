import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:provider/provider.dart';
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/models/watchlist_movie.dart';
import '../../data/watch_soon_service.dart';
import '../controllers/watch_soon_controller.dart';
import 'watch_soon_button.dart';
import 'watch_soon_section.dart';

const _alien =
    WatchlistMovieDetails(id: 348, title: 'Alien', releaseDate: '1979-05-25');

class _PreviewService extends WatchSoonService {
  List<WatchlistMovieDetails> rows = [_alien];
  @override
  Future<List<WatchlistMovieDetails>> load() async => [...rows];
  @override
  Future<void> set(int movieId, bool enabled) async {
    rows = enabled ? [_alien] : [];
  }
}

@Preview(name: 'Watch soon · phone', group: 'Watchlist', size: Size(390, 760))
@Preview(name: 'Watch soon · tablet', group: 'Watchlist', size: Size(820, 900))
@Preview(
    name: 'Watch soon · large text',
    group: 'Watchlist',
    size: Size(320, 760),
    textScaleFactor: 2)
Widget watchSoonPreview() => const WatchSoonPreview();

@Preview(name: 'Watch soon · Home', group: 'Home', size: Size(390, 760))
@Preview(name: 'Watch soon · Home tablet', group: 'Home', size: Size(820, 900))
@Preview(
    name: 'Watch soon · Home large text',
    group: 'Home',
    size: Size(320, 900),
    textScaleFactor: 2)
Widget watchSoonHomePreview() => const WatchSoonPreview(home: true);

/// Offline interactive fixtures: never touches accounts, providers or watch history.
class WatchSoonPreview extends StatefulWidget {
  const WatchSoonPreview({super.key, this.home = false});
  final bool home;
  @override
  State<WatchSoonPreview> createState() => _WatchSoonPreviewState();
}

class _WatchSoonPreviewState extends State<WatchSoonPreview> {
  late final controller = WatchSoonController(service: _PreviewService())
    ..syncUser('fictional-preview', 0);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
      value: controller,
      child: Theme(
          data: Theme.of(context).brightness == Brightness.light
              ? AppTheme.lightTheme
              : AppTheme.darkTheme,
          child: Scaffold(
              backgroundColor: context.colors.background,
              appBar: AppBar(title: Text(widget.home ? 'Home' : 'Watchlist')),
              body: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    WatchSoonSection(home: widget.home, onLog: (_) {}),
                    if (!widget.home)
                      const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: WatchSoonButton(movie: _alien)),
                  ])))));
}
