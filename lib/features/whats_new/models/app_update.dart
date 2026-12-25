import 'package:flixie_app/features/guides/models/walkthrough.dart';
export 'package:flixie_app/features/guides/models/walkthrough.dart';

class AppUpdate {
  const AppUpdate({
    required this.revision,
    required this.title,
    this.walkthrough,
    this.notes = const [],
  }) : assert(revision > 0);

  final int revision;
  final String title;
  final Walkthrough? walkthrough;
  final List<String> notes;
}

/// Revisions identify bundled announcements independently of platform build
/// numbers. Prepend a new revision for each release with something to share.
const appUpdates = [
  AppUpdate(
    revision: 1,
    title: 'Catch up in one go',
    walkthrough: Walkthrough.episodeCatchUp,
    notes: [
      'Home loads your next episode sooner. Large Watchlists, watch history and film pages are quicker to browse.',
      'Explore the new layouts for Trending, For you and Your watchlist on Home. Films stay in order while trailers load.',
      'Look for clearer play buttons in Interviews & extras on film and TV pages.',
      'Open a film or play an available trailer straight from a Watch Plan.',
      'Tap See ratings on a film to find out which friends gave it each score.',
      'Change who can see a list you own from the list menu.',
      'Choose your country during signup to see the same local streaming services in Settings and Watchlist.',
      'Find six step-by-step guides in Help Center. Watch a short trailer or practise without changing your account.',
    ],
  ),
];
