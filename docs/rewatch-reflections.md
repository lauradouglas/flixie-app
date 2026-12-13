# Rewatch reflections

Implemented locally following the approved Then & now mockup, 3 November 2026.

The existing watch form remains the source of date, rating, recommendation,
cinema setting, companions and diary notes. A committed new watch may then offer
an optional private reflection, using the nearest earlier dated watch of the same
film and owner. Same ratings use neutral copy; unrated entries show Not rated.
Unknown dates are not ordered into a fictional comparison. Skipping or failing a
reflection never logs the watch again or rolls it back. Rating a new watch no
longer reveals the previous numeric score first. Earlier diary notes are shown
only from the selected saved entry; no invented recollections or inferred tastes.

Film details and the profile watch-history action menu expose Then & now.
The timeline keeps all saved watch entries, cinema settings, notes and companions
with their own avatar borders, with private reflections alongside the appropriate
watch. Editing retains the original comparison entry rather than silently
switching it after an intervening watch is added. Removed earlier entries can no
longer be compared. Explicitly editing an old watch still edits that record;
this feature does not claim that historical user edits are immutable snapshots.

## Private API

- GET `/users/:userId/movie/:movieId/reflections` returns `{items: [...]}`.
- PUT `/users/:userId/movie/watches/:watchEntryId/reflection` accepts `body`
  (trimmed, 1–1,000 characters) and `previousWatchEntryId`.
- Both reads and writes resolve the verified Firebase identity and require the
  path user to be the owner. Writes validate that both nonremoved watches belong
  to this owner and film and that the comparison watch is earlier and dated.
- Reflection text is in its own table, never the public watch notes/review fields,
  feed selections, notifications, shares or analytics. Ordinary watch DTOs are
  unchanged. Deleting the owning watch cascades its reflection; soft-removed
  watches are excluded from private reads.
- Account changes immediately unmount the private UI. Late callbacks check the
  original viewer before opening another sheet or saving.

New logging continuations cover film details, Watchlist, profile watch history
and direct watch plans. Group plans can continue when the response supplies an
explicit own watchEntryId; older responses retain logging and history access.

## Development and rollout

Migration: `../FlixieBE/prisma/migrations/20261103223000_movie_watch_reflections/`.
Apply the compatible additive migration before deploying the API; an app release
is then required. No production migration, deployment or store build was made.
The existing local database has unrelated pending/missing migration history;
no bulk migration was applied as part of this feature. The new SQL is exercised
in isolated PGlite regression coverage.

Guarded, rerunnable local fixtures:
`../FlixieBE/scripts/seed-dev-rewatch-reflections.ts` creates only fictional
`dev_rewatch_reflections` data with Interstellar 6→8, cinema context, a private
reflection, Alien with an unrated earlier viewing, and an undated watch. It refuses
remote databases and identity collisions and preserves fixture edits on rerun.
Use `--dry-run` for preflight, then run after the local migration is available.

Immediate offline UI preview (no accounts, API or database):
`flutter run -t tool/preview_rewatch_reflections.dart -d <dedicated-device>`.
The preview retains the full watch form including fictional companions and cinema.

Focused regressions cover selection, save/retry, skip, same/unrated scores, large
text, private account switching, fixed comparison provenance, existing log
controls and an actual movie-detail-to-history journey. Dedicated Patrol target:
`patrol_test/rewatch_reflection_test.dart`.

## Verified 3 November 2026

- 30 focused Flutter checks pass, including the real detail-log journey with a
  companion, cinema and diary note, private reflection and reopened history.
- 2 backend route/migration checks pass; TypeScript checking passes.
- Targeted Dart analysis is clean, including the offline preview.
- iOS Patrol: 1 passed / 0 failed / 0 skipped on Flixie Profile Patrol.
  Result: `build/ios_results_1793747137120.xcresult`.
- Local fixture `--dry-run` preflight passes; no data seeded or migrations applied.
- DTD discovery found no connected development app; the dedicated native test
  rebuilt/reinstalled the app rather than hot reloading an existing dev session.

The full application regression suite was not run; checks stayed focused on the
affected logging, history, plan and privacy contracts. No existing golden baseline
was regenerated.
