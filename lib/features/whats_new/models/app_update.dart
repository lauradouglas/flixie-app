import 'package:flixie_app/features/guides/models/walkthrough.dart';
export 'package:flixie_app/features/guides/models/walkthrough.dart';

class AppUpdate {
  const AppUpdate({
    required this.revision,
    required this.title,
    this.walkthrough,
    this.highlights = const [],
    this.notes = const [],
  }) : assert(revision > 0);

  final int revision;
  final String title;
  final Walkthrough? walkthrough;
  final List<UpdateHighlight> highlights;
  final List<String> notes;
}

enum UpdateHighlight {
  catchUp(
      '14 episodes, one shortcut',
      'Up to season 2, episode 5 of Severance? Mark everything you’ve seen in one go.',
      Walkthrough.episodeCatchUp),
  log(
      'First watch or fifth?',
      'Rate & log saves your first watch. Log again gives a rewatch its own date and rating, keeping the original intact.',
      Walkthrough.rateAndLog),
  home(
      'What’s on tonight?',
      'Swipe through Trending on Home, see why a film made For you, or rediscover a saved film you can stream tonight.',
      Walkthrough.services),
  friends('Who else gave it a 10?',
      'Open a film and tap See ratings. Pick a score to see which friends agree with you.'),
  plans('Worth a film night?',
      'Tap a poster in your Watch Plan to open the film, or play a trailer before you vote. Your picks stay put.'),
  speed('Back to your show, faster',
      'Continue Watching can show your saved episode while Home refreshes. Large Watchlists, watch history and film pages are quicker to browse, too.');

  const UpdateHighlight(this.title, this.summary, [this.guide]);
  final String title, summary;
  final Walkthrough? guide;
}

/// Revisions identify bundled announcements independently of platform build
/// numbers. Prepend a new revision for each release with something to share.
const appUpdates = [
  AppUpdate(
    revision: 1,
    title: 'Catch up in one go',
    walkthrough: Walkthrough.episodeCatchUp,
    highlights: UpdateHighlight.values,
    notes: [
      'Home loads your next episode sooner and keeps Trending in order while trailers load.',
      'Look for clearer play buttons in Interviews & extras on film and TV pages.',
      'Watch Plans now show a Trailer button when a trailer is available.',
      'Change who can see a list you own from the list menu.',
      'Choose your country during signup to see the same local streaming services in Settings and Watchlist.',
      'Find six step-by-step guides in Help Center. Watch a short trailer or practise without changing your account.',
    ],
  ),
];
