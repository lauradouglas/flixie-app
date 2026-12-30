# Advanced Search

Open **Search → Advanced**, choose two different people, then **Find shared
titles**. The **Who worked together?** invitation on Search also offers **Choose people**.
Actors, directors and other crew count; results show both people's roles.
**All / Films / Shows** filters the existing results without further reads.
Changing a person after searching automatically refreshes the pair. Opening a
title uses the existing movie/show route and preserves the pair on Back.
Direct entry to `/search/advanced` is public and Back falls back to Search.

The Robert Pattinson / Christopher Nolan example resolves exact real names
through person search, so no person IDs or title matches are hardcoded. Actual
results follow the current catalogue credits; the pair is not limited to two
titles. All supplied cast and crew jobs count, including guest/self/archive,
thanks and other crew credits when present. Role-specific filtering remains a
possible future refinement rather than part of this implementation.

Full credit lists are intersected by media type and title ID. Films and shows
can have the same numeric ID, and repeated crew jobs must not duplicate titles.
Results sort by catalogue popularity, then title/identity for stable ties.
Errors remain distinct from an empty match and can be retried. Person changes
and disposal invalidate older requests. There are no new API/schema contracts.

## Local test data

The feature reads external catalogue credits rather than owning database rows;
no database seed or mutation is needed. The rerunnable debug target provides
isolated catalogue responses immediately:

```sh
flutter run -d <development-device> -t tool/preview_advanced_search.dart
```

The debug target starts on Search with local example history. Try Nolan,
Alien or Severance, remove and restore a recent search, save a guest title,
or choose Studios and open Local Studio. Preferences are mocked and reset
on startup. The studio catalogue is a local example. The live studio sheet
uses `GET /search/company/:id/movies` independently of the two-person flow.

The two-person fixture is `test/features/movies/support/advanced_search_fixture.dart`.
Robert Pattinson / Christopher Nolan return The Odyssey, Tenet and the explicitly
fictional **Local TV collaboration**, exercising cast/crew overlap. Casey Runtime
changes the shared match to Alien. IDs are fictional. It includes film/TV ID
collisions, repeated jobs, a known-for-only non-match, paginated people and
recoverable failures. All requests use an isolated rejecting mock transport;
no real account, production credentials, database or external API is involved.
The preview's title routes are labelled local placeholders. Production uses
the existing complete title pages and real artwork/portraits.

## Focused checks

```sh
flutter test --no-pub test/features/movies/shared_title_selection_test.dart \
  test/features/movies/advanced_search_controller_test.dart \
  test/features/movies/advanced_search_screen_test.dart \
  test/app/router/advanced_search_navigation_test.dart
scripts/test-patrol.sh -d <dedicated-simulator> \
  --target patrol_test/advanced_search_test.dart --no-record-video
```

Patrol reinstalls the app, so use a dedicated test device. Its fixture exercises
Search entry, keyboard/person choice, both media filters, title navigation,
changing a person and empty-state recovery. Optional native capture flags are
`CAPTURE_ADVANCED_SEARCH=true` and `ADVANCED_SEARCH_CAPTURE_RUN=<run>`; the
capture host must acknowledge the ready files in the app's temporary directory.
`ADVANCED_SEARCH_LIGHT=true` and `ADVANCED_SEARCH_LARGE=true` exercise light
appearance and doubled text. Capture flags stay off for ordinary test runs.
