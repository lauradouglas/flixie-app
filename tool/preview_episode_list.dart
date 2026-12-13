// Debug-only offline layout fixture. No account or API calls.
import 'package:flixie_app/app/theme/app_theme.dart';
import 'package:flixie_app/features/movies/presentation/widgets/show_episode_card.dart';
import 'package:flixie_app/models/show.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() {
  if (!kDebugMode) throw StateError('Local preview only');
  runApp(const _EpisodePreview());
}

class _EpisodePreview extends StatefulWidget {
  const _EpisodePreview();
  @override
  State<_EpisodePreview> createState() => _EpisodePreviewState();
}

class _EpisodePreviewState extends State<_EpisodePreview> {
  bool _dark =
      const bool.fromEnvironment('EPISODE_PREVIEW_DARK', defaultValue: true);
  bool _large = const bool.fromEnvironment('EPISODE_PREVIEW_LARGE');
  final Set<int> _watched = {};

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        builder: (context, child) => ColoredBox(
          color: context.colors.background,
          child: MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(_large ? 2 : 1)),
            child: child!,
          ),
        ),
        home: Scaffold(
          appBar: AppBar(title: const Text('Episodes'), actions: [
            IconButton(
              tooltip: 'Toggle preview theme',
              onPressed: () => setState(() => _dark = !_dark),
              icon: const Icon(Icons.brightness_6_outlined),
            ),
            IconButton(
              tooltip: 'Toggle larger preview text',
              onPressed: () => setState(() => _large = !_large),
              icon: const Icon(Icons.text_increase),
            ),
          ]),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Builder(
                        builder: (context) => Text('Alien: Earth',
                            style: Theme.of(context).textTheme.headlineSmall),
                      ),
                      const Text('Season 1 · Local fictional preview'),
                      for (var i = 1; i <= 2; i++)
                        ShowEpisodeCard(
                          episode: TvEpisode(
                            id: i,
                            seasonNumber: 1,
                            episodeNumber: i,
                            name: i == 1 ? 'The signal' : 'A way home',
                            runtime: 55,
                            watched: _watched.contains(i),
                            overview:
                                'The crew explores a distant world and follows a signal beyond '
                                'the edge of their settlement. While two friends search for a '
                                'safe way home, the rest of the team discovers why the earlier '
                                'expedition never returned. Everyone must decide who they can '
                                'trust before the next storm arrives. The final clue changes '
                                'their plans and brings the whole crew together for one last attempt.',
                          ),
                          showDivider: i == 1,
                          isUpdating: false,
                          onOpen: () {},
                          onToggleWatched: () => setState(() {
                            if (!_watched.add(i)) _watched.remove(i);
                          }),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
