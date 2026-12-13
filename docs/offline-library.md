# Read-only saved library

Approved on 12 November 2026: browse saved data first. This feature does not queue
saves, viewing logs, ratings, reactions or any other offline writes.

## What is saved

The complete loaded film/show watchlist, its loaded genre names and full film-diary metadata are saved,
including dates (or their absence), ratings, private notes, cinema visits and
companion context. Companion avatars retain each person's own `profileBadges`.
There is no arbitrary month cutoff or invented viewing history. This is the
existing film diary, not a replacement for the separate overall ratings/history
collections. External companions' display names are preserved separately;
invitation and plan identifiers are omitted, and
credentials, email and access tokens are never serialized.

The metadata file has a 16 MiB ceiling. A failed or oversized replacement keeps
the previous valid file. Artwork is separate: at most 200 poster URLs are warmed
from up to 100 saved titles and 100 recent diary entries, with a dedicated cache
configured for 200 objects. Posters remain complete 2:3 portraits. The OS may
reclaim image cache files; missing artwork falls back without hiding the title.
The offline poster reader only reads existing files and does not start downloads.
Poster warming stops at a connection failure and when the account/app changes.

Provider information includes monetization types, country and save time. Failed
lookups retain old evidence; a confirmed empty result remains different from an
unknown lookup. Unknown offer types are not represented as included streaming.
Cached information is explicitly described as saved information that may have
changed. It is never used to claim current cinema or streaming availability.
Film and show IDs occupy separate keys even when their numbers collide.

## When it updates

`OfflineLibraryController` is registered beside AuthProvider and lives in the
`offline_library` feature. It restores the previous copy independently of backend
profile loading and never grants an authenticated session. Existing library
hydration continues to own its startup timing. Once a complete library is loaded,
a short debounced task captures it and refreshes the diary after activity or when
needed; it does not gate Home. Provider entries already loaded by the app are
captured only if their cached country matches the user's country.
The automatic refresh also prepares up to 20 missing/day-old provider records,
in batches of four. This gives a useful offline copy without starting a full
large-watchlist availability scan on every Home visit.

Settings → Offline library → Update saved copy explicitly prepares the full
watchlist/diary, selected services and film/show provider information in batches
of four. A failed provider batch stops the scan and keeps previous evidence.
Backgrounding and identity changes prevent further batches. No backend migration
or new endpoint is needed; the data service uses existing reads only.

## Offline entry and account boundaries

The saved library is available in Settings, Home's failed-refresh notice,
collection-load failure, and session-recovery splash when a valid copy exists.
This separate browsing screen has search, watchlist and film-diary views, storage
controls and timestamps. It has no save/log controls, online title/profile routes
or social actions. Retry remains available in session recovery. Small/landscape
and larger-text recovery layouts reflow and scroll to keep the offline entry
reachable.

A restored Firebase identity must match the cache identity. Files are scoped by
both that identity and API environment; local development copies cannot become
production copies. The cache never restores authentication, terms acceptance or
permissions. Logout, explicit authentication expiry and account switches hide the
copy and queue deletion. Generation guards reject late reads and writes. All file
operations share a serial queue, and replacements use a flushed pending file plus
rename, so logout/clear cannot be undone by an older save. Disposing an app
controller preserves its valid file for the next app process.

Clear saved copy removes metadata and the dedicated poster cache, suspends
automatic rebuilding for the current session, and allows an explicit refresh.
A later app launch can prepare a new copy while connected. Storage failures are
reported without replacing a valid saved file with an empty result.

## Local testing

Use the existing guarded fictional Casey return-journey/Home database fixtures
and `tool/run_return_journey_local.dart`. No additional database structure is
required. Open Home/Watchlist, then Settings → Offline library → Update saved copy.
The cache is isolated to the local API environment. Test a connection failure and
reopen the app with the same restored local identity. Session recovery should
expose Browse saved library without signing in or accepting terms from a cache.

Unit/widget fixtures use Alien, The Odyssey, Spider-Man and Alien: Earth, plus a
fictional cinema/companion diary memory, rent/included/empty offers and missing
artwork. File fixtures use isolated temporary directories and are removed after
the test. `patrol_test/offline_library_test.dart` exercises fresh-controller file
restoration, browse-only behavior with unavailable backend data and account
clearing on a dedicated test simulator. No production fixtures or test writes
are used.


## TestFlight delivery — 13 November 2026

TestFlight **2.0.11 (173)** is independently verified **VALID / IN_BETA_TESTING**, build `941d0cd3-5948-4b0a-b4e8-f5d6b62b11a6`, with COMPLETE upload and exact tester notes. Verified 2026-11-13T10:36:37Z. This is the browse-only saved-library rollout, alongside the completed Home refinements and Poster-led watchlist cards. Release evidence: `build/releases/ios/2.0.11-173/`.


## Classic split watchlist and date-led diary — 14 November 2026

The saved-library route uses local search, film/show filtering and library/title/year sorting. Its watchlist cards preserve full portrait artwork and share the largest natural content height in the current projection. Missing posters do not fetch network data, and a parent refresh rechecks the local cache so newly warmed artwork appears. Provider summaries prefer a selected included service, retain explicit offer types and distinguish unknown, confirmed empty and wrong-region evidence. Local details include every cached offer and its dated region; they do not launch providers or online title pages.

The diary groups actual viewing dates by month/year, keeps undated records separate and opens full private notes in a scrollable local detail sheet. A known earlier viewing day in this copy establishes a rewatch; creation timestamps do not. Companion names remain on the compact card, and full details retain each user’s own avatar border. Cache/account/item changes re-resolve or dismiss an open detail. Saved-copy timestamps, refresh/progress and guarded confirmed clearing remain available through Saved copy details.

Presentation ownership: offline_library_selection.dart owns pure projection and labels; widgets/offline_library_cards.dart owns measured Classic split cards, date-led entries and cached posters; widgets/offline_library_sheets.dart owns bounded account-aware local sheets. The screen coordinates navigation/filter state. Existing stores, API routes, retention and read-only scope are unchanged.


## Redesign TestFlight delivery — 14 November 2026

TestFlight **2.0.11 (180)** is verified **VALID / IN_BETA_TESTING**, build `04b08cb3-3c81-444a-a70f-178f10fc0c02`, with a COMPLETE upload and exact tester notes. Verified 2026-11-14T15:32:42Z. Classic split and the date-led diary are available to internal testers. Existing saved copies remain compatible.49 focused checks and the release/source/native validation recorded above pass. Evidence: build/releases/ios/2.0.11-180/.

## Saved-service highlighting follow-up — 14 November 2026

The existing snapshot already stores the user's selected provider IDs, both from
the authenticated service cache and from explicit saved-copy refreshes. Those
choices survive disk restoration without profile/provider calls. Watchlist cards
now show **On your services** and every matching cached streaming/free/ad-supported
offer, preserving each offer's type. Repeated identical labels are collapsed.
The details sheet marks matching offers **Your service**. Selected services with
only rent/buy or unknown offers do not receive that highlight; unselected and
wrong-region offers cannot become matches. Offer dates and the saved-availability
caveat remain visible. Existing equal-height measurement includes the extra copy.

This follow-up is implemented locally and refreshed in the dedicated simulator;
it is not included in the already delivered build180. No cache-schema, retention,
API or backend change is needed.51 focused offline checks, scoped analysis and
five actual Flutter captures pass, with native watchlist/detail checks and no
runtime errors. Evidence: build/verification/offline-provider-highlights-20261114/.


## Shared wordmark correction — 14 November 2026

Offline library continues to use FlixieWordmark. That shared widget now reuses the unchanged approved Home/startup artwork for default and white branding, keeping the chosen optical ie position instead of typesetting the dark logo with platform fonts. Both theme artwork bounds retain their full proportions. iOS/Android component regressions guard this path; existing native/source artwork baseline checks remain. This correction is local and not in delivered build180. Evidence: build/verification/offline-wordmark-20261114/.

## Genre and film/show filters — 14 November 2026

The saved watchlist now has a genre picker alongside All, Films and Shows.
Genre, media type, title search and sorting combine locally. Clearing filters
restores the full collection; switching to the diary hides these watchlist
controls. Genre choices come from the saved titles, with case-insensitive
deduplication and the shared exclusion for TV Movie format labels. The bounded,
scrollable picker closes if the copy is cleared or its owner changes.

OfflineSavedTitle now retains loaded film/show genre names as an optional field
in the existing schema1 JSON. Old copies remain readable with empty genres;
they need an update while connected to retain loaded genre metadata. Missing
genres are not inferred and those titles remain visible under All genres. No
additional title/provider requests, backend changes or retention changes are
introduced. Existing loaded-library capture and saved-copy refresh own updates.

62 focused offline checks and scoped analysis pass, including disk restoration,
combined filters, cancel/reset, legacy copies, open-sheet clearing, phone,
landscape, tablet and doubled text. Five actual Flutter captures plus a selected
label contrast confirmation and native simulator actions were inspected, with
no runtime errors. This follow-up is local and not in delivered TestFlight180.
Evidence: build/verification/offline-genre-filters-20261114/.


## Provider, genre and wordmark follow-ups delivered — 14 November 2026

TestFlight **2.0.11 (181)** is verified **VALID / IN_BETA_TESTING**, build `2e2c82cb-1938-4db6-aadb-4c32089310ca`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T17:08:27Z. Selected-service included-offer highlights, genre/type filters and the approved-artwork shared wordmark are delivered. Optional genre names retain schema1 compatibility; older saved copies need an online update to populate them. Existing offline-library limits and browse-only behaviour remain. Source/artifact and focused/native validation: build/releases/ios/2.0.11-181/.
