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
      'Films in Trending stay in order while trailer details load.',
      'Sign-up, Settings and Watchlist now show the same streaming services for your region.',
    ],
  ),
];
