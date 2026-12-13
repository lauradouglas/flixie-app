# Watchlist improvements

Implemented against `design/watchlist-review/report.md`, `mockup.html` and `mockup-board.png`.

## Opening performance investigation — 8 December 2026

The user reports slow opening, rather than scrolling or filters. This audit
changes no application/backend behaviour. It found a blocking dependency and
additional background work to target:

- The router's `LibraryReadinessGate` waits for `User.hasLibrarySnapshot`: both
  saved lists, both watched collections and all four favourites collections.
  A real-router fixture with Watchlist's four collections already populated
  remains on “Loading your library…” throughout a held 4,000 ms favourites
  response. The gate releases after the favourites arrive. The four seconds
  are deliberately injected, not a measured production/device delay.
- Backend `UserService.getFullUserByExternalId` waits for all eight collections
  in `getUserLists`. With I/O replaced, holding only favourite genres prevents
  the full response returning although the other seven reads have completed.
  Watched films also use rich movie-watch-entry/diary relations for this shared
  profile load, rather than just watched IDs/status.
- The saved-title controller parses existing account data synchronously and
  makes the base list ready before enrichment. Row widgets are lazy; ordinary
  provider/friend enrichment begins with 20 titles. It is not necessary to
  wait for those requests to display saved titles.
- Opening also calls `WatchlistOpportunityController.sync` with every saved
  film. Its sequential batches of four inspect the whole list. The isolated
  100-film fixture produces 25 service requests and 27 controller notifications
  without scrolling. These checks do not gate base titles, but can compete for
  network/server/UI work. Their real endpoint records observations, so it was
  not invoked against production during this audit.
- Cold-cache TV metadata is fetched across the whole saved-show list in
  batches of 25. Runtime is a `needsDetails` condition and is absent from the
  full-profile saved-show select. The 100-show fixture makes four metadata
  requests with runtime omitted and none with it present; titles are ready
  immediately in both cases. A failed/omitting batch can additionally fall back
  to individual show reads.

Read-only production `pg_stat_statements` provides SQL timings, not complete
authenticated request timings. Cumulative main saved-film SQL statistics show
15,929 calls, 1.52 ms mean, 126.52 ms maximum; saved-show SQL shows 15,832 calls,
0.71 ms mean, 54.84 ms maximum. Rich film-watch-entry query variants average
1.49–5.55 ms and one variant has a 307.81 ms maximum. These historical means/maxima
do not establish current percentiles or exclude API/pool/network/payload costs.
The database advisor returned no performance warnings.

**Suggested next implementation, not yet requested:** Give Watchlist a narrow
owned startup read/readiness state for saved titles and watched status, allowing
favourites and full diary data to continue in the background. Keep pending and
confirmed-empty states distinct, with retry/offline recovery and account/mutation
guards. The existing opt-in detailed watchlists endpoint is a starting point,
but currently still loads rich watched-film data and omits show season count;
switching the frontend to it unchanged would leave avoidable work. Reuse needed
TV metadata and defer/cache full-list opportunity scans while preserving honest
shortcut counts and existing Watch soon rules. Merely removing the library gate
would risk false empty states and unsafe partial-library actions.

Evidence: `build/verification/watchlist-opening-audit-20261208/` contains five
production-code Flutter diagnostics, a backend held-collection diagnostic,
focused test logs, source hashes and the measurement limits. All five Flutter
diagnostics, 38 existing focused Flutter checks, five backend Watchlist checks
and the backend held-collection assertions pass. No production
data/schema, API contract, UI layout, paging behaviour or deployment changed.

## Independent opening and deferred availability — 8 December 2026

The user approved fixing the investigated wait. Watchlist now mounts without
the full-library interstitial. Its controller can use ready saved/watched
collections immediately, or fetch its existing detailed watchlists endpoint.
The new feature-local snapshot carries saved titles and watched flags; it never
fills Auth's missing diary/favourites with empty or skinny collections.
Favourites and full diary hydration keep running independently. Initial failures
offer local retry/offline-copy access rather than a false empty library; refresh
retains the existing titles on failure.

The backend starts saved film/show reads together and returns watched membership
using only active saved IDs and ID-only selects. It no longer reads rich diary
entries for this endpoint. Detailed TV metadata includes season/episode counts,
status and the existing episode-duration aggregate. Default response shapes,
opt-in details, watched semantics and existing access controls remain compatible;
there is no migration. Existing older detailed responses can still render titles
and use the existing metadata recovery.

Full-list opportunity scans are now on demand. Opening or an ordinary resume
makes no opportunity requests. Selecting a shortcut starts the existing bounded
four-film scan and progressively filters its matches; later shortcuts reuse it.
Unknown counts are omitted before the first check, not displayed as zero or a
failure. Known missing subscriptions still open setup. Previously requested
scans can recheck after resume or a saved-list/country/service change. Ordinary
visible-card provider/friend enrichment remains bounded; Watch soon keeps its
existing priority and hides only while a shortcut is active.

Account/activity/request guards reject obsolete reads. Separate transport scopes
prevent a post-edit read from joining a pre-edit in-flight GET. An edit during
full-library hydration now discards the old response and completes a fresh read,
so favourites/diary loading cannot be stranded. Removal/add/log actions use the
current complete saved list; incomplete watched data is never published as the
full diary. Favourite actions wait only for their own prerequisite, preserve
other favourites and recheck the account after waiting.

Focused evidence is recorded under
`build/verification/watchlist-opening-fix-20261208/`; the earlier audit directory
describes the before state. Existing guarded local database fixtures remain in
`../FlixieBE/scripts/seed-dev-watchlist-filters.ts`, while held-response tests use
fictional Casey, Alien and Spider-Man. No production seed, schema change or
deployment is part of this implementation.

**Focused verification:** 96 Watchlist/library/auth cases and eight existing
Home startup/priority cases pass, alongside seven backend Watchlist checks,
TypeScript checking and strict analysis. The phone/large-text/tablet router
fixture renders the list body on the next frame after saved data arrives while
full-library hydration remains held for four seconds, with zero opening
opportunity requests. This measures the fixture dependency, not production
device/API latency. All three native opening/paging/shortcut journeys pass on the
dedicated Flixie Profile Patrol simulator. Its result bundle and logs are recorded
in the evidence directory. No running development app was connected for hot
reload; the native checks used a fresh test build/install.

**Backend deployed, 8 December:** Isolated release
`cc5ce2a17145dabad30e08725bec9bfdf412b2a5` is live through
https://github.com/lauradouglas/FlixieBE/actions/runs/48165478096 . The clean
release was based on independently verified deployed revision `6497870`,
retaining the mobile-188 APIs and excluding unrelated shared-checkout edits.
Build/typecheck, all 1,000 backend release cases and two timing-tool checks pass.
This explicit code-only deployment skipped migrations, referral maintenance
and notifications. Health, deployed compiled methods and the running-process
startup marker (21:42:47 UTC) verify the revision. Azure briefly served the old
process after the files were installed; disk verification alone did not establish
activation. The new frontend opening behaviour still needs a new TestFlight build.

**Website filter follow-up:** The reported disabled Genre/year/rating/length/
release/watched controls were caused by the old API omitting `detailsIncluded`.
The website already requests `?includeDetails=true` and deliberately rejects an
unsupported response, retaining search and title sorting. This backend release
provides that flag and metadata. The user confirmed the live filters work after
activation. No website code change or bypass of unknown-data protection was
needed. Browser actions were stopped when the active page changed; the final
live filter result was confirmed by the user. Evidence:
`build/verification/watchlist-backend-release-20261208/`.

## Contextual Watchlist help — 29–30 November 2026

The app bar’s **Watchlist guide** (?) opens an on-demand help sheet with services,
Time/Genre/Pick one, Watch soon and film/episode logging guidance. Media/release,
friend, availability-shortcut and clear-filter explanations expand on request.
The shared prompt wrapper supplies root navigation, safe areas, bounded scrolling
and a 560px maximum reading width. It can be dismissed and reopened; no first-use
flag, automatic introduction or new analytics/storage/API is added.

The sheet returns a typed action before the page opens the existing provider,
Sort & Filter or add-film flow. Configured services activate existing included-
offer filtering; unconfigured services open the saved-provider selector. Opening
help never saves a preference or logs a watch. Handoffs recheck account identity.
Empty-library copy offers saving rather than suggesting existing matches.

13 new focused checks in `test/features/watchlist/watchlist_help_test.dart` and
18 existing screen/tablet/opportunity checks pass. Coverage includes replay,
included versus rental filtering, provider/filter handoffs, account changes,
empty state, light appearance, small/large phones, tablet, landscape and doubled
text. Actual iPhone hot reload/open/filter handoff/reopen was observed, with no
runtime errors. Other layout evidence is real-font Flutter widget rendering;
no native Android/tablet or screen-reader run, full regression, deployment or
release was performed. The subsequent compact filter and five guide implementations are detailed below.

## Compact controls and page guides, 30 November 2026

Sort & filter previews the same watchlist selection used by the page. Reset
edits only the draft. Show titles commits its sort, runtime, genre, minimum
TMDB average and year together while preserving search, media, services,
viewing status and opportunity filters. The count follows library updates
while the sheet is open. The root sheet caps width at 560 and its body scrolls.

The discovery feature supplies replayable guides for Diary, Lists, Watch Plans,
episode progress and Ratings & reviews. Their primary actions open the existing
film picker, list editor, plan composer, episode list or rating editor. In the
profile ratings collection and My Reviews, the viewer first chooses a title.
Lists also links to Watchlist from its streaming explanation. Examples use
bundled assets and fictional activity. For a populated local Watchlist, the
existing guarded backend fixture, relative to the app root, is
`../FlixieBE/scripts/seed-dev-watchlist-filters.ts`
(fictional account `dev_watchlist_filters`, including Alien).

Focused responsive journeys and optional captures live in
`test/features/watchlist/compact_filter_sheet_test.dart` and
`test/features/discovery/context_guide_test.dart`. Pass
`--dart-define=CAPTURE_CONTEXT_SHEETS=true` to save the Flutter renders in
`output/context-sheets/`.

## Behavior

- Compact saved-title count and one history link; search, media filters, sort, viewing-state filters, refresh and existing movie actions remain available.
- “On my services” matches explicit included offers on selected services, not rentals or unknown offer types. With no services selected it opens existing subscription preferences. “Friends watched” works for movies and shows. Clear filters recovers empty matches.
- Shared movie/show rows retain network posters, wrap titles and metadata, and move added dates/removal to overflow. TV watched management opens the existing show detail/progress controls instead of implicitly marking every episode watched.
- Friend summaries count explicit watched states separately from recommendations, exclude null ratings from averages, preserve profile badges and use `ProfileAvatarView`. Details show each friend’s name, watched state, rating scope, individual rating or “Not rated yet”.
- The backend movie query now retains unrated watches and excludes blocked/deactivated users. A bounded authenticated TV batch endpoint reuses that query for show-level ratings. Episode/season ratings are not mixed into show averages. Private custom-list activity is not queried.
- Provider offers retain names, offer types and source watch links. TV lookups no longer fall back to Taiwan when a country has no offers. Movie fallback requests preserve the selected country and parse the nested response correctly. Malformed responses and failed lookups remain errors, not confirmed empty results.
- Movie provider caching is reused. TV providers use a bounded country/title cache and batches of at most six concurrent lookups. Social requests use batches of 25 titles, with generation guards and partial-failure recovery. Subscription removal updates matching immediately.
- Watchlist sheets use the root navigator, safe areas, bounded viewport-relative heights and scrolling. Existing bottom navigation is unchanged.

## Validation

- Targeted Flutter analysis: no issues.
- TypeScript `tsc --noEmit`: passed.
- 32 Flutter tests passed across watchlist rows, screen states, batching, provider matching and movie cache regressions.
- 9 backend tests passed across viewing/rating semantics, privacy selection, badge preservation, movie batch regression, authenticated TV batching and regional offers.
- Responsive tests cover 320×568, 430×932, 834×1194 and 844×390 at 1× and 2× text scale. Full-screen shortcut tests require successful hit testing. Row/detail-sheet tests check overflow and scrollability.
- Local widget render captures inspected. They use fixture users/offers and poster fallbacks; these fixtures are confined to tests. Production uses API data and real poster URLs.
- Impeccable’s detector returned no findings, but it does not provide Dart coverage; Flutter tests provide the relevant layout checks.

Run:

```sh
flutter analyze lib/features/watchlist lib/features/movies/data/movie_service.dart lib/features/movies/data/show_service.dart lib/models/watch_provider.dart lib/models/friend_recommendation.dart test/watchlist_movie_row_test.dart test/watchlist_screen_states_test.dart test/watchlist_recommendation_batch_test.dart
flutter test test/watchlist_movie_row_test.dart test/watchlist_screen_states_test.dart test/watchlist_recommendation_batch_test.dart test/watch_provider_match_test.dart test/movie_detail_cache_test.dart
```

For optional local PNG captures, run the widget tests with `WATCHLIST_CAPTURE=1`; they write `/tmp/watchlist-*.png`.

## Integration limits

The app and backend changes must be released together for the new TV social endpoint. No deployment was performed.

TMDB supplies a title/country watch-options URL, not verified individual-provider deep links, current prices or plan entitlements. The sheet opens only the supplied HTTPS TMDB watch destination and labels it accordingly; absent destinations are explicitly unavailable. Channel subscriptions and separately paid rentals/purchases are explained without inventing prices or entitlement guarantees. Cached offers created before the backend update may lack links until refreshed.

TV watched status represents the explicit show-level watched record; it does not claim every episode is complete or infer progress from episode ratings. Episode/season progress remains in show details.

Live signed-in data, native device navigation and VoiceOver/TalkBack were not exercised. Flutter reports pre-existing Swift Package Manager compatibility warnings for three dependencies.
