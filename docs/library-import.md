# IMDb and Letterboxd library import

Entry point: **Settings → Import ratings & watchlist**.

## User flow

- Letterboxd: choose the account export ZIP, or ratings.csv and watchlist.csv.
- IMDb: choose ratings and/or watchlist CSV exports (multiple selection supported).
- Files are parsed on the device. Only normalised title lookup fields and selected rating/watchlist data reach Flixie. Profile, reviews and other ZIP contents are not uploaded.
- Matching produces a review before any user-library writes. Users can correct a match with title search, or skip it. Ready entries can be imported while unresolved entries remain for later.
- Existing Flixie ratings are preserved. Watchlist additions are upserts, including reactivation of removed entries. Repeated requests are safe.
- Leaving the screen keeps the import running in the signed-in app session. Pause lets the current batch finish. After an app restart, reopen Settings to resume from the last saved batch. A change of account stops further requests and hides the previous account’s preview.

## IDs and missing catalogue records

IMDb `Const` values are external IDs (e.g. `tt0133093`), **not** TMDB primary keys. The backend calls TMDB `/find/{imdbId}?external_source=imdb_id`, chooses movie or TV results as appropriate, and returns the TMDB ID. There is no title-search fallback for a missing external ID; the user can search explicitly.

Letterboxd title/year searches require one exact title or original-title match and exact year for automatic selection. Missing years, multiple matches, or imperfect matches need user confirmation.

Before saving **each** entry, `LibraryImportService.commit` calls `MovieService.ensureMovieExists` or checks `Show` and calls `ShowService.findShowAndAddToDb`. Missing catalogue data is imported through the existing catalogue services. Failed hydration prevents that entry's rating/watchlist transaction. Users can retry or skip it.

## Backend contract

Deploy migration `20260915170000_undated_import_watches` before the accompanying FlixieBE change. It allows a null movie watch date; existing viewing dates and normal logging defaults are retained.

- `POST /users/me/library-import/resolve`: title, optional year / IMDb ID, mediaType (`movie` or `show`). Returns `match` and `candidates` with TMDB IDs.
- `POST /users/me/library-import/commit`: selected TMDB id, mediaType, optional integer rating (1–10), optional ratingDate (ISO date), watchlist boolean. Returns separate rating/watchlist outcomes: `added`, `kept`, or null.
- `POST /users/me/library-import/resolve-batch` and `POST /users/me/library-import/commit-batch` accept `{userId, rows}` with 1–25 rows using the respective single-title fields. All rows are validated before work starts. The response contains a `results` array in input order. Each entry has the single-title response shape or is null if the row failed or was never started. A successful lookup with `match: null` still goes to manual review.
- Each request runs at most four operations concurrently. Repeated matches for the same media type and ID commit in input order to preserve the first rating. After a failure the API finishes that group of operations and returns the acknowledgements it has. The app saves those successes before offering retry. Per-title catalogue work and database transactions still occur on the server.
- All routes derive ownership from the authenticated Firebase user. The app also sends its checkpoint's userId through the existing ownership guard to reject an account switch during a request.
- User writes happen in a transaction. Unique constraints and createMany/skipDuplicates protect existing ratings. Movie community aggregates and recommendation invalidation are updated in that transaction. Imports do not submit votes to TMDB.

## Mobile checkpoints and rollout

On iOS and Android, `LibraryImportStore` writes a revision and initial preview to a temporary file in application support, then renames it into place. A separate file belongs to each account. Only after replacement succeeds does it remove a legacy `library_import_v1_` preference. Restore streams the journal in a worker isolate and drops an incomplete trailing record. A late response cannot append to a replacement preview. The Flutter web build keeps its preferences fallback.

Matching adds the changed rows’ matches and candidates. Committing records the selected categories before the first write and appends only outcomes for acknowledged rows after each batch. A retry after a lost response may report an existing item as kept. Clear removes the local preview and leaves saved library entries intact.

Deploy the additive FlixieBE routes first for the request savings. This batching change needs no new migration. Older apps keep their single-title endpoints. The updated app also uses them for manual searches, one or two rows, and servers that return HTTP 404 or 405 for the batch route. A timeout or invalid batch response pauses the import without automatically replaying the writes.

## Scope and limits

- Letterboxd half-stars multiply by two; IMDb scores remain unchanged.
- Ratings preserve valid original rating dates. Unknown/invalid rating dates use the date of import. Each rated movie also gets an undated watch entry (`watchedAt: null`) if no active watch already exists. The entry uses the retained Flixie rating when one already exists. Rated series get series-level watched status, without creating episode watches. Watchlist-only imports never mark a title watched. Re-imports do not add rewatches or replace existing viewing dates.
- IMDb film and series types are supported. Individual episodes and unsupported title types are reported and skipped.
- Maximum 20 MB of selected files, maximum 20 MB expanded ZIP, and 30,000 parsed rows. ZIP contents are never extracted to disk.
- Unrecognised files fail with an actionable message. Invalid rows and conflicting duplicate ratings are reported in the preview.
- Existing ratings cannot be overwritten by this first version. To import a deselected category later, start another import with the same export.
- Catalogue matching and native file pickers need a real-device/backend smoke test before release. Automated coverage uses representative synthetic exports and mocked backend dependencies, not private user exports or live database writes.

## Sources

- [Letterboxd account export](https://letterboxd.com/user/exportdata/)
- [IMDb ratings export help](https://help.imdb.com/article/imdb/track-movies-tv/faq-for-imdb-ratings/G67Y87TFYYP6TWAV)
- [IMDb list export help](https://help.imdb.com/article/imdb/track-movies-tv/faq-for-the-list-feature/GNQMN47VZSE7KW38)
- [TMDB external-ID lookup](https://developer.themoviedb.org/reference/find-by-id)

## Automated checks

Run the focused Flutter checks with synthetic IMDb exports and a temporary application-support directory.

```sh
flutter test --dart-define=IMPORT_MAX_ROWS=true test/features/library_import test/library_import_parser_test.dart test/library_import_controller_test.dart test/library_import_session_test.dart test/library_import_screen_test.dart
```

The 1,000-title CSV test expects 40 matching and 40 commit requests, down from 2,000 single-title requests. The optional 30,000-title case expects 2,400 requests and exercises twelve candidate entries per match. Both use the Flutter HTTP client with mocked responses, check that import data never goes to mobile preferences, then reopen the real journal and verify all rows completed. Device frame timing, catalogue latency and live database throughput require separate measurements.

Backend: `libraryImportMatching.test.ts`, `libraryImportService.test.ts`, plus the existing user ownership middleware tests. Coverage includes ID translation, strict matching, missing movie/show hydration, safe retries, account-scoped checkpoints, ZIP parsing, scale conversion, malformed data and responsive text layouts.
