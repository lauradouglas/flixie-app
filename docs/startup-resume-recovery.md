# Startup and resume recovery

## Home and recommendation optimisation — 8 December 2026

The user subsequently approved both follow-ups from the audit below. Home now
starts its independent recommendations, latest-diary and saved-membership reads
after `firstHomeReveal`, alongside coalesced background library hydration. A slow
or failed full library no longer holds or fails these sections. Each read retains
its own error/retry state. Account/load/recommendation generations, pending
watchlist edits, refreshed-profile reuse and Watch soon/Continue Watching priority
remain in their existing owners. Trending still paints independently.

Home's narrow membership read now returns film and TV IDs together, keeping
overlapping media IDs distinct. A partial film-only profile cannot replace that
read, and malformed/missing collections remain an error rather than an empty
saved list. Superseding requests have separate transport scopes so a refresh
after an edit cannot join the older in-flight membership GET. The result stays
in Home; it does not mark Auth's full library hydrated.

The backend has four additive concurrent ordering-index migrations for film
taste/exploration and TV established/recent queries, plus deterministic film-ID
ties. Real Prisma SQL on an isolated 60,000-film/20,000-series fixture returns
identical candidates, scores and reasons before/after indexing and uses every
new index. The actual Prisma runner also applies the migrations successfully on
a disposable native PostgreSQL 17 database; rerunning finds nothing pending.
See `../FlixieBE/docs/recommendation-query-performance.md` for local measurements,
compatibility and recovery notes. These are synthetic SQL benchmarks, not live
API or device boot savings.

All 68 focused Home controller/loading/priority/responsive cases pass, including
a held/failed full-library read, pending recommendation reads, account changes
and disposal before reveal. Focused analysis, backend typecheck/schema validation
and 14 focused recommendation/backend cases pass. The complete backend suite
passes all 1,034 tests, with no failures or skips. Validation is recorded in the
task evidence. No running development app was connected for hot reload.

**Release completed at the user's request:** Backend `f1ecf9e` is live, and all
four concurrent indexes are independently ready/valid. The guarded remote
migration backed up production first; the exact release passes 1,005 backend
checks. Representative production SQL execution took 48.142 ms for film
exploration and 56.975 ms for established TV, compared with the earlier bounded
2,302/1,525 ms plans. These exclude personal history and are not full HTTP or
device boot measurements. Full authenticated/device traces remain outstanding.

TestFlight **2.0.15 (191)** is VALID / IN_BETA_TESTING, with 182 focused candidate
checks and clean analysis. All 3,786 frozen inputs, signed bundles, source and
symbols are verified. Azure cancelled the first new startup and briefly served
503; the replacement worker started the exact new revision at 23:19:45 UTC and
health/Trending returned 200. Independent process evidence was necessary because
the existing deploy inspector did not find the marker in its bounded log suffix.
No rollback or additional runtime change was needed. Original local evidence is
in `build/verification/startup-optimisation-20261208/`; final release receipts are
in `build/releases/backend/20261208-recommendations/` and
`build/releases/ios/2.0.15-191/`.

## Startup API audit — 8 December 2026

The user requested deploying Watchlist, then finding slow startup API work and
further improvements. Watchlist release `cc5ce2a` is verified live; this audit
makes no further runtime/schema changes. The user tests through TestFlight, so
the newer local Flutter loading changes still need another mobile build.

Recommendations are the strongest measured backend target. Cumulative production
SQL variants for film taste/exploration candidates average 1,305.78/1,292.32 ms
(46 calls each); TV candidate variants average 970.74–973.99 ms (35 calls each).
These are SQL-only means since the statistics reset on 27 July, not current
HTTP percentiles. Bounded read-only representative plans on 8 December, without
personal account exclusions, took 2,302.288 ms for film exploration and
1,524.697 ms for established TV. Film selection scanned metadata and spilled its
sort to disk before returning 45 rows; TV scanned and sorted before returning
100. Existing indexes cover film affinity arrays and IDs but not popularity/
vote ordering; Show lacks vote/date ordering indexes. Benchmark appropriate
ordering indexes with the exact application queries before proposing a concurrent
production migration. No index was applied.

Three public Home Trending samples from this machine returned 200 in
135.5–347.4 ms, with 0.8–108.2 ms reported application time and a 3,591-byte
compressed response. These are small warm/public samples, excluding authenticated
country lookup and phone network conditions. They do not rule out cold upstream
or retry delays. The health control returned in 127.9–284.4 ms.

The audit identified a client dependency: `HomeController` waited for
`ensureLibraryLoaded()` before starting recommendations, latest-diary and
watchlist secondary reads. Recommendations and the latest-entry endpoint can be
investigated independently after the first Home reveal, retaining the account/
generation/priority guards. Trending, Watch soon, plans and Continue Watching
already have independent paths. The subsequent approved local implementation
is recorded above; these observations describe the pre-fix source.

**Measurement limits:** Existing Azure console files did not contain successful
request-completion records, so a trustworthy full authenticated startup-API
ranking/p50/p95 could not be reconstructed. The error journal mainly showed slow
detail/credits failures, not representative boot timings. The deployment collector
recorded zero usable HTTP route summaries and retained only aggregates. Its
bounded suffix read also failed to read the startup journal; a separate full
bounded journal retrieval verified the running-process revision. Do not present
SQL means or representative plans as full API/device latency or exact cold-start
savings. Evidence, source identities, plans and limitations:
`build/verification/startup-api-audit-20261208/` and
`build/verification/watchlist-backend-release-20261208/`.

## F projection opening — 8 December 2026

The user approved the upright small-to-large F with a smooth projector sweep,
followed by the white/purple wordmark below. `StartupProjectionGate` owns this
once per app root above the real router. Its two-second choreography and 160 ms
exit run while the destination mounts and requests resolve underneath; there is
no extra data-ready gate. The steady final composition remains on session
recovery if authentication takes longer. Recovery errors and direct destinations
interrupt the cover immediately. Reduce Motion bypasses the intro; hidden or
backgrounded tickers pause, and a completed intro never replays on tab/account
updates or a return from the background.

The OS launch layer shows the same small F before Dart/bootstrap has completed:
88-point image bounds, centred horizontally and 45 points above the window
centre, on #151522. The first Flutter frame matches these pixels. iOS uses the
existing FlixieStartup storyboard with the new ProjectionLaunch imageset;
legacy Android uses projection_launch.png. Android 12 retains its system-owned
splash slot, with the same F inside the safe circle. Native launch screens are
static; the projector motion starts when Flutter can draw. This does not promise
an animation over the OS app-icon zoom or a new splash on a warm resume.

`tool/render_projection_launch_test.dart` intentionally exports these assets;
it does not alter the approved wordmark lettering or existing visual goldens.
`warmStartupWordmarks` now also decodes the F before `runApp`. Home's previous
580 ms wordmark flight is suppressed by `StartupProjectionScope`, so it cannot
create a second intro underneath the new cover. Its readiness callbacks still
mount independent Home sections. The old flight remains available for standalone
callers outside the app launch scope. The November notes below are historical
for the launch treatment; their independent data/recovery rules still apply.

## Seamless opening — 11 November 2026

The approved opening uses one static Flixie wordmark on charcoal from native
launch through session recovery. The native images and first Flutter frame use
identical 162×66 logical-pixel bounds. Branding is decoded before `runApp`, while
the OS launch remains visible. Android 12 retains its system-owned official F;
older Android launches use the matching wordmark. Startup system bars remain
legible. Saved light/dark/system appearance still applies inside the app.

Home no longer waits behind a second data-loading splash. Once its real header
has laid out, the same wordmark moves into that measured position over 580 ms.
The launch background reveals Home and, in light appearance, blends into its
surface. Reduced motion uses a 160 ms fade. A root deep link interrupts the
handoff; hidden branches cannot cover another destination. The transition is
one-time per mounted Home and does not replay on refresh, tab return or account
updates. Request generations still clear and isolate account-owned data.

Plans, trending and personal/library sections load independently after the first
Home layout. Neither a slow image nor a held plans/trending response blocks the
whole page. Personal priority/diary decisions initially use a portrait-card
placeholder; once resolved, refreshes retain useful content. Trending placeholders
adapt to phone/tablet layout and crossfade in place. Their outgoing layout retains
its natural height, so a shorter result cannot squeeze the placeholder and cause
overflow. Before initial library hydration, the saved-film rail reserves three
portrait slots and two title lines; real saved films replace that footprint, so
late data does not insert a new rail above Trending. Later empty/nonempty changes
can resize briefly; reduced motion bypasses section size transitions. Poster
images have bounded fades and contain fitting. Errors retain
Retry; session recovery pins Retry while long explanatory copy scrolls.

These durations describe motion, not minimum brand dwell, network deadlines or
measured startup speed. The existing token/profile timeouts, bounded recovery,
notification destinations, first-open Welcome and consent routing remain owned by
their existing services/router. The notes below describe the recovery foundations;
the old data-dependent Home/splash hold is superseded by this opening.

TestFlight 165 follow-up: the retained tab shell explicitly uses a
`NoTransitionPage`. Its implicit iOS slide previously moved the measured header
right during the handoff. The flight still measures the actual header, including
its navigation-bar padding and insets; it never targets the screen corner.
`tool/render_startup_brand_test.dart` preserves the original source lettering
and balances the suffix stem height/optical baseline before exporting the shared
Flutter and native artwork. See the real-router and pixel alignment regressions
under `test/features/home/` and `test/core/widgets/`.

Native preview: `tool/preview_startup_handoff.dart` uses the production router and
Home with a fictional account, held requests and bundled art served only on
loopback. It never initializes Firebase or writes to a real account/database.
`STARTUP_MODE=fast|slow|manual`, `STARTUP_LIGHT` and `STARTUP_REDUCED` control this
fixture only. The existing guarded local return-journey account remains available
for testing against local services. Native/device verification is recorded in
`docs/testing.md` and `output/startup-handoff-2026-11-11/`.

## Recovery foundations (historical implementation notes)

## Scope and confirmed findings

Both working trees were clean before this change. No production services, database changes or load tests were used.

The previous implementation fetched a token during sign-in, then forced another refresh before profile loading. Shared forced refresh had no deadline. `handleAppResumed` had no lifecycle caller; Home separately refreshed watch plans. Resume recorded freshness before success and started broad prefetching. Temporary initial profile failures could discard authenticated state. Prefetch and Home used different friends-feed limits (100 versus 200), preventing request sharing. Home secondary sections awaited one combined future. Backend Firebase verification classified transport failures as 401.

These are verified code paths; the reported physical-device freeze has not been reproduced.

## Behaviour

Essential startup data is a Firebase session/token, backend profile (including onboarding state), and Home trending/featured content. The existing splash and Home loading screen remain until these stages finish; essential failures expose Retry. Recommendations, friends activity, watchlist, continue-watching and watch plans are secondary. Their failures preserve existing content and expose a retry action.

Firebase's ordinary token lookup reuses a valid token and refreshes an expired one. HTTP 401 still invokes a shared forced refresh. Token waits are bounded to eight seconds, profile waits to ten seconds, HTTP requests retain their fifteen-second deadline and existing bounded retries. Backend verification has an eight-second deadline and returns 503 for temporary verification failures, preserving 401 for invalid credentials.

AuthProvider now owns lifecycle recovery. Content stays visible. Successful profile refreshes are throttled for two minutes; failed attempts do not advance freshness. Recovery attempts run after 5, 15 and 30 seconds while foregrounded; after that, Retry or another foreground event can recover. There is no continuous connectivity watcher or unlimited retry loop.

Session/request generations, token revisions and ownership checks prevent old token/profile/prefetch/Home results from updating newer state. Timeout does not cancel Firebase or HTTP operations: late completions are ignored rather than assumed cancelled. Profile refreshes and token refreshes coalesce; pending authenticated GETs are scoped to the session. Notification polling avoids overlapping ticks. Broad startup prefetch no longer runs on every resume/profile refresh. Startup prefetch prioritises trending and uses Home's friends-feed parameters so overlapping requests share work.

## Validation and measurements

- 26 Flutter tests passed across recovery, request sharing, actual Home loading/retry, onboarding, Home watch-plan projection, movie cache and search stale-response tests.
- Two backend middleware tests passed: credential/transport classification and hung verification with late completion.
- Flutter analysis of all twelve changed implementation/test files: no issues. Backend TypeScript check and both diff whitespace checks passed.
- Tests cover restored/sign-in sessions, missing initial auth event, repeated resume, hanging token retrieval, offline profile recovery, account switching/logout with pending work, late prefetch, essential Home gating and independent secondary failure/manual retry.

Controlled virtual-time comparison, using fixed mock delays: original forced-token/profile readiness **500 ms**, cached-token/profile readiness **210 ms** (token 300 versus 10 ms; profile 200 ms in both). This is not measured Flutter rendering or device performance.

Actual service calls through a mock HTTP client: overlapping friends prefetch/Home requests **2 → 1**; overlapping trending requests use **one** request. Hanging token recovery reaches a recoverable state after **8 seconds** in controlled tests, then a subsequent attempt succeeds; late completion cannot replace the newer token. Home widget tests prove useful content appears before held secondary requests complete. No numeric device time-to-Home or endpoint latency claim is made.

## Remaining evidence and manual validation

Real profile/release-mode timings and the reported device freeze remain unverified. No build was installed over the user's personal app. Use an isolated development build and DevTools timeline markers `Flixie.sign-in`, `Flixie.session-token`, `Flixie.profile`, `Flixie.usable-home-frame`, `Flixie.home-secondary-complete`, and `Flixie.resume-recovery` to measure authentication, profile, useful Home, complete secondary loading and recovery separately.

On that build, exercise cold sign-in/restoration, long background periods, airplane-mode resume followed by reconnection, Retry after the bounded automatic retry budget, notification deep links, onboarding and account switching. Native Firebase expiry/network behaviour and push-navigation integration still need device validation. Local tests do not establish those platform behaviours or real-world speedups.
