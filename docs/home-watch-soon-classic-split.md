# Home Watch soon — Classic split

Selected by the user on 13 November 2026. Implemented locally; not in TestFlight.

Home’s You wanted to watch card keeps one explicitly prioritised film. The full portrait poster is 96×144 and opens the existing film route, preserving ID, Watchlist attribution and navigation extras. The title opens the same route. Watch options retains its existing film-page destination; Log watch retains the existing full logging flow. Neither navigation action changes the saved film or priority.

The Watch soon label sits with the film details. The card uses Trending’s themed surface with 16px content padding, compact metadata and clear filled/outlined actions. Width and actual text scaling determine when details/actions stack; titles wrap without ellipses. Missing artwork has a labelled, tappable fallback. Body copy remains in shared theme roles.

Home’s more button opens showFlixiePromptSheet (root navigator, safe area, viewport-bound scroll). Removing the priority keeps the saved film. Current viewer, controller identity, membership and saving state are rechecked after the choice; failures retain the priority and expose retry feedback. The ordinary Watch soon list retains its layout and immediate removal control; its poster is also clickable.

The compact provider line reuses WatchlistProvidersInline and its complete regional detail sheet. Only explicitly included/free offers on selected services are described as included; rentals, purchases, unselected subscriptions and missing offer evidence remain distinct. Empty/unconfirmed data does not imply a cinema release or a newly arrived service offer. Detail dividers render only between offers. No new enrichment calls or backend changes.

## Validation

53 focused cases pass: 11 Watch soon/controller/poster cases, one Watchlist-to-Home journey, two Home-priority cases, 26 new Classic split/menu/provider cases and 13 additional Home integration cases. Scoped fatal-info analysis is clean. One separate Flutter render check creates real component captures with local illustrative artwork/availability in phone dark/light, 320px doubled text, tablet and landscape doubled text. Five final captures were inspected; no golden baselines were regenerated. No full regression or Patrol/device run is claimed.

Three existing HomeSavedFilmRail loading/animation assertions fail in both the working tree and the unchanged TestFlight 176 source: initial slot height (normal/reduced motion), and intermediate late-load animation (normal motion). Expected/actual heights are 1671/1756 and the intermediate animation is already at its final value. Source inputs for those tests, fixtures and Home rail are identical to released 176. All 3,687 frozen baseline source hashes remain unchanged. Assertions were retained. Logs and baseline comparison are in build/verification/watch-soon-classic-20261113/.

The available Dart Tooling Daemon had no development app connected, so hot reload was unavailable. Native simulator and TestFlight installation were not performed.

## Local fixtures

Existing guarded ../FlixieBE/scripts/seed-dev-watch-soon.ts provides fictional Alien/The Odyssey priorities and saved Spider-Man examples. No database write was needed for this presentation change. WatchSoonHomePreview exposes phone, tablet and large-text fixture previews; focused tests use fake services/accounts and honest offer variants. Render artwork comes from earlier conversation mockups, with illustrative provider availability; it makes no live provider claim.

Evidence: build/verification/watch-soon-classic-20261113/verification.json, focused logs, baseline comparison and PNG captures.


## Home refinements delivered — TestFlight 177, 13 November 2026

TestFlight **2.0.11 (177)** is verified **VALID / IN_BETA_TESTING**, build `e8885dea-33c1-414e-80ff-6cf5b796d7ab`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T22:01:39Z. This delivery supersedes the local-only status recorded during implementation above. Exact candidate checks, retained baseline failures and release artifacts: `build/releases/ios/2.0.11-177/`.
