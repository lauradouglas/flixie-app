# Personal Home loading — 14 November 2026

The owner approved Home speed improvements and TestFlight delivery together with
the completed offline provider, wordmark and genre follow-ups. The existing Home
layout and save/log flows are retained. No backend endpoint, schema, ranking
engine, dependency, notification campaign or analytics-consent change is needed.

Watch soon starts a narrow authenticated read when the root account proxy receives
the signed-in database user. Its local presentation copy loads in parallel; a
usable priority renders independently of diary and TV readiness. Empty priorities
retain the existing personal fallback rules. No priority, watched state or watch
availability is inferred from a cache.

`WatchSoonStore` owns the private account/API-environment-scoped saved copy. It
contains only ordered film IDs, titles, poster paths and release dates, saved at
most seven days ago; at most100 entries and64KiB are accepted. Oversized writes
clear the previous copy rather than retaining obsolete content. SharedPreferences
operations are serialized so logout clearing follows old saves. Damaged, mismatched,
expired or future-dated copies are ignored. Storage failure does not fail a save,
log or authentication. The copy is a convenience for an already authenticated
account and does not extend offline-library authentication or mutation behaviour.

The controller checks owner generations and mutation revisions before publishing
disk or network data. Fresh empty responses and permission denial defeat late
cache restoration. Transient refresh failure preserves an available saved card
and offers Retry. Logging and successful priority edits update or invalidate the
copy; authoritative watchlist membership prunes removed films. Pending reads
predating activity changes cannot restore a removed/logged film. Switching accounts
or signing out clears the previous owner's memory and saved copy. Cached cues do
not contain provider offers or social evidence.

Home watchlist enrichment retains the24-film bound, three concurrent lookups,
eight-second budget, existing metadata caches and actual selected-service/release
eligibility. Each successful qualifying lookup can publish a pick immediately;
the scan continues to rank up to three picks. Account, country, provider, saved-film
and active-surface guards still reject obsolete results. Paid-only, unknown and
unselected-service offers do not become included-service claims.

For you still reauthorizes the server feed and friend context on every settled
load. Optional onboarding taste lookups run alongside it. Ready ordering can be
applied to eligible server results; slower lookups warm the existing cache for a
later request. They never delay a ready feed, insert excluded titles or reshuffle
the currently displayed result asynchronously. Existing invalidation and request
coalescing are preserved.

Existing local `StartupTrace` spans distinguish Watch soon disk/network reads,
data readiness, the first completed Home frame for a priority, watchlist enrichment
and first qualifying picks, and recommendation read/data readiness. Span fields
contain bounded source labels only: no account IDs, titles, URLs, tokens or new
PostHog events. These developer timings are not production latency percentiles.

Focused tests cover actual retrieval/actions, serialization/expiration, slow and
failed reads, fresh-empty and denied responses, removal/logging, account switching,
progressive metadata and nonblocking recommendation results. Fictional local
Casey/Alien/Odyssey/Spider-Man fixtures and blocked network transports support
immediate simulator checks. Evidence and an identical controlled before/after
timing harness: `build/verification/home-speed-20261114/`. TestFlight181 preparation
is tracked independently in `build/releases/ios/2.0.11-181/`; this document does not
claim delivery before Apple processing and internal distribution are verified.


## TestFlight delivery

TestFlight **2.0.11 (181)** is verified **VALID / IN_BETA_TESTING**, build `2e2c82cb-1938-4db6-aadb-4c32089310ca`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T17:08:27Z.222 focused checks pass; the three unchanged baseline loading-layout failures remain documented. Controlled timings are50ms/100ms versus3000ms; no production-percentile claim. See release-readiness.md for complete evidence and limits.


## Watchlist loading layout correction — 14 November 2026

The three historical Home loading-layout failures are fixed locally after
TestFlight181. The original Home personal-section test file and its assertions
are unchanged: all12 cases now pass. Fixed-height title, availability and action
shimmers caused loading cards to reserve less space than scaled/wrapped live
copy. The resulting second size change could also interrupt the rail’s expansion.

HomeWatchlistFilmCard now measures representative loading copy with the same
theme typography, system text scaler and available row widths as the actual
card. Availability reserves the same icon/gap column; the action keeps the
same wrapping space and44px minimum. Only shimmer lines are drawn: sample
titles, availability and actions are excluded from accessibility and cannot
be tapped. This does not predict unknown long titles or providers; real cards
retain their natural height, equal rail heights, complete2:3 posters and compact
action spacing. No fixed final card height, truncation or extra network read.

71 focused checks pass across loading/ready geometry, semantics, reduced motion,
phone/tablet/landscape sizes, both themes and doubled text. Scoped fatal-info
analysis is clean. Eight actual Flutter captures keep the next-section position
identical for the representative loading/ready pair at each tested width/scale.
An isolated native component preview was restarted/refreshed and exercised with
fictional local artwork; its final runtime check is clean. No full regression,
Patrol, production data or backend change. Evidence:
`build/verification/home-loading-layout-20261114/`.

Status: local correction, not included in delivered TestFlight2.0.11 (181). The
immutable181 IPA/source/symbol artifacts and historical failure record remain
unchanged.

## Continue Watching follow-up — 14 November 2026

Implemented locally following explicit approval. Its summary starts at Home
account readiness, ahead of initial reveal/full-library hydration and optional
profile refresh. A ready TV cue does not wait for diary, while an unresolved
explicit Watch soon lookup retains priority. The narrow list refreshes on remount
and foreground resume without forcing unrelated sections to reload.

The additive backend summary supplies confirmed next regular episode identity,
release date, current-season counts and action capabilities. Fresh cards need no
full-show read before interaction; catch-up loads the catalogue lazily and saving
still performs a fresh progress preflight. Older backends retain their fallback.
A one-day, 20-card/96 KiB account/API-scoped summary copy supports return visits.
Cached rows stay read-only; mutation, removal and account guards reject stale
responses. Root activity clears the copy even when Home is unmounted.

Existing bounded StartupTrace now records continue-watching-cache/read,
continue-watching-data-ready and home-continue-watching-rendered with source
labels only, without new analytics events or personal fields. Controlled fixture
results: summary 3200→200 ms, card 3900→200 ms, actions 4300→200 ms, full-show
reads before interaction 1→0. This is not a production latency claim. 151 distinct
focused app checks, scoped analysis, backend SQL regression and TypeScript checks
pass. Native fictional catch-up/Undo/cached/large-text controls were verified.
Details and limits: `docs/continue-watching-quick-actions.md`.

Evidence: `build/verification/continue-watching-speed-20261114/`. Local only;
backend deployment and TestFlight remain unchanged at 2.0.11 (181).


## Speed and loading-layout delivery — TestFlight 182

TestFlight **2.0.11 (182)** is verified **VALID / IN_BETA_TESTING**, build `02574c53-54e2-46a3-94db-e9fdf627c256`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T19:18:17Z. Backend 034c7ff21b48b788f6b0ca6a7848338d250e5702 is deployed. All331 focused candidate checks and973 backend cases pass. This supersedes the local-only statuses above. Complete evidence and limits: build/releases/ios/2.0.11-182/release-readiness.md.
