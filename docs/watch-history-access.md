# Watchlist and watched history

The Watchlist destination has a persistent **Watchlist / Watched** switch. There
is no separate Watchlist title bar. The saved view retains its guide, Add film,
Watch soon, search, availability, filters and paging. The former small history
link is replaced by the switch.

Watched mounts the Movies-owned history on first use. It includes titles no
longer saved to Watchlist. It requests 40 films or shows at a time, using the
server cursor as the user scrolls. Search and sort apply across the collection.
Film cards include the latest rating and watch date, watch count and review
status. Only actions on a chosen film need its full diary. Saving a watch
updates that film and posting a review updates its card.

Older servers ignore the paging parameters and return arrays. In this case the
app joins watched films with one diary read and one reviews read, and filters
and sorts locally. Watched shows use a single collection read.
Both views remain mounted while switching, retaining their query, sort and
scroll state. History keeps Films / Shows, title navigation, reviews, logging,
editing and rewatch comparisons. The selected compact rows use smaller, complete
2:3 posters, dates below titles, an inline star/score and a repeat-watch history
button only when there are multiple watches. Single watches retain comparison,
logging, editing and review actions in the plain ellipsis menu. Unknown film
dates and scores say **Date unsure** and **No rating**. Text and metadata wrap;
history controls can scroll on short viewports. Sort
choices use a bounded root-navigator, safe-area bottom sheet. Show collection
dates remain labelled **Added to watched**, rather than claiming an episode
viewing date.

Own Profile has a **Watch history** row immediately below its profile actions,
before Friends. It uses available watched totals without calling unknown
collections empty. The shortcut selects `/watchlist?view=watched`; switching
back to saved removes `view` while preserving other query parameters, including
`availableOn`. Reopening the Profile shortcut therefore selects Watched again.
Existing `/watch-history` links retain their standalone presentation and Back.
The main destinations and each user's avatar/badge rendering are preserved.

History reads retain account/request generation checks. A retained inactive
history waits to refresh changed activity until it becomes visible. Account
changes discard the old collection and reset its query, media selection and
sort, so an old completion cannot repopulate private data.

## Local examples

Run the actual app router with isolated in-memory HTTP and preferences:

```sh
flutter run -t tool/preview_watch_history.dart -d <development-simulator>
```

The debug-only preview supplies fictional Casey with their First 100 border,
saved Alien/Spider-Man, watched Alien/Interstellar/Memento, an Alien rewatch and
Alien: Earth. Memento demonstrates an unknown date and no rating. Test-only
Obsession, account-change, held-response and retry cases
live in `test/support/watch_history_navigation_fixture.dart`. These fixtures
do not make real-account API writes.

The existing guarded database seed
`../FlixieBE/scripts/seed-dev-cinema-watches.ts` supplies fictional
`dev_cinema_diary`, cinema/rewatch/undated Alien entries, available
Spider-Man/Interstellar examples and fictional companions. It preserves edits
on rerun and requires both database settings to point to the same loopback
PostgreSQL database, with `NODE_ENV=development` and `USE_LOCAL_DATABASE=true`.
Start with its `--dry-run` option. On 19 December the local database port refused
the connection, so no seed/database mutation was performed; the offline preview
above is immediately usable independently of that service.

## Focused verification

For the compact-row refinement:

```sh
flutter test test/features/movies/watch_history_card_test.dart \
  test/features/watchlist/watch_history_navigation_test.dart
flutter test tool/compact_watch_history_render_test.dart
```

The row checks cover poster navigation, the rewatch shortcut, each existing
menu action, missing data, show-date wording and long titles at larger text
sizes. The render helper captures the production screen with isolated HTTP,
preferences and bundled fonts; it does not update golden baselines.

The original entry-point change was checked with:

```sh
flutter test test/features/watchlist/watch_history_navigation_test.dart \
  test/features/watchlist/watchlist_opening_test.dart \
  test/features/watchlist/watchlist_help_test.dart \
  test/features/profile/profile_screen_test.dart \
  test/profile_header_layout_test.dart \
  test/features/watchlist/watchlist_back_transition_test.dart

scripts/test-patrol.sh -d <dedicated-test-simulator> \
  -t patrol_test/watch_history_navigation_test.dart --no-label
```

The native journey covers the switch, complete history, retained query,
Films/Shows, film detail and Back, sorting, and the Profile shortcut. Widget
cases additionally exercise activity refresh, account races, recoverable read
failure, 320px/430px phones, landscape, tablet, both themes and doubled text.
Native capture flags are `CAPTURE_HISTORY`, `HISTORY_CAPTURE_RUN`,
`HISTORY_LIGHT` and `HISTORY_LARGE`. Capture handshakes follow the existing
Advanced Search fixture pattern and are inert during ordinary tests.
