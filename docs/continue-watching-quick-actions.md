# Continue Watching quick actions

## Calmer loading and actions — 8 December 2026

The user approved a focused action area: one prominent Watched action and quiet
episode-management controls. Pending legacy/detail reads show a small inline
Checking progress indicator, replacing the full-width loading line. Manage
episodes remains available during that read. Narrow screens and increased text
scaling stack the status and controls; the main and management buttons retain
at least 48 logical pixels of height. Saving uses a local spinner with a semantic label while
preserving button positions. The determinate season-completion meter, read/save
guards, catch-up, partial outcomes and Undo retain their existing behavior.

41 focused layout, loading, action and placement checks pass, including both
themes, phone/tablet, landscape and doubled text. Scoped analysis is clean.
Accepted native captures cover loading/ready on a dark phone and a light tablet
with doubled text, with no layout overflow or Flutter runtime exceptions. The
fixture was hot reloaded after correcting its light-theme background. The
debug-only `tool/preview_continue_watching_speed.dart` uses fictional progress
and blocks backend traffic. Check progress, Text size and Theme controls expose
representative states; the debug-only `ext.flixie.previewConfigure` extension
lets native capture tooling set and confirm those same values. This polish is local;
the faster-loading TestFlight 2.0.15 (191) was already frozen before this change.
Evidence: `build/verification/continue-watching-actions-20261208/`.

## Ready TV while Watch soon loads — 8 December 2026

Implemented locally at the user's request after the investigation below. A ready
fresh or cached Continue Watching summary appears in Home's personal slot while
the Watch soon lookup is pending. Empty or failed priority reads leave it there.
An actual Watch soon film still takes the first branch and top position; TV
moves to the existing lower rail, with one progress section and the same All
shows entry point. No library, diary or full-show read is added to this reveal.

Home shares a carousel GlobalKey between its two mutually exclusive placements.
Reparenting the existing cards preserves their episode controllers, so a priority
arriving during a save does not lose its completion or Undo. Cached cards remain
read-only; account changes, mutation guards, spoiler rules and explicit film
priority retain their existing behavior. Empty TV data still uses the existing
pending/fallback treatment. This changes frontend presentation only.

The new held-response regression uses the same four-second priority delay as the
investigation. Both fresh and cached TV render on the first frame at test-clock
0 ms, before the priority response, with zero catalogue reads. That removes the
controlled 4,000 ms dependency wait; it is not a production latency percentile.
The real Home journey also exercises a late priority during an episode save,
single-section relocation, successful completion/Undo and logout before a late
priority reply. Existing phone, tablet, landscape and large-text tests retain
their assertions. Runnable fictional fixtures:
`test/features/home/continue_watching_priority_loading_test.dart` and
`test/features/home/home_continue_watching_placement_test.dart`.

58 focused checks pass across loading/priority placement, cached/fresh summaries,
carousel access, save/catch-up/Undo, logout, personal fallbacks and startup
recovery. Strict analysis of the changed runtime/test targets is clean. Before/
after logs and controlled timing records are retained in
`build/verification/continue-watching-priority-fix-20261208/`.

No backend, database or deployment change. No running development app or booted
simulator was available for refresh/native inspection. The diagnostic benchmark
below is retained as historical evidence; its old blocking assertions are not
part of the regression suite for this fix.

## Home appearance investigation — 8 December 2026

The user requested a backend and frontend speed check and clarified that the
delay is **appearing on Home**, rather than episode logging or show details.
This historical investigation is superseded by the frontend implementation above.
Its backend recommendations remain unimplemented.

### Frontend

The summary request already starts before Home reveal/library hydration. Fresh
quick summaries need no full-show request to display the card, and disk copies
can supply a read-only card while its refresh runs. However,
`HomePersonalSection` withholds **both** fresh and cached TV cards until Watch
soon has either loaded or failed. The lower continuation rail also stays absent
while Watch soon has no returned items. Therefore a slow, separate
`GET /users/me/watch-soon` can hide a ready Continue Watching result entirely.

An isolated production-widget/controller benchmark reproduced this with fictional
Casey/The Newsroom, no database or external traffic. TV data was ready at 0 ms;
a deliberately held Watch soon response was released at 4,000 ms. The TV card
first appeared at 4,000 ms in both fresh and cached scenarios, with zero
catalogue reads. These are controlled test-clock timings, not observed production
latencies. The normal launch handoff is another bounded 580 ms visual transition;
it does not explain an indefinite wait for a priority request.

The investigation recommended independent TV presentation while preserving
explicit film priority. The user subsequently approved the implementation above:
ready TV occupies the personal slot until an actual film priority arrives, then
moves below it. The original proposal to reserve an empty top slot was not needed.

### Backend

Read-only diagnostics on the active Flixie database found no performance-advisor
warnings. The currently recorded query variant containing `next_unwatched` and
`season_progress` had 611 calls, mean SQL execution 36.63 ms and maximum 681.62 ms.
The statistics reset date is 27 July 2026: these cumulative numbers are not a
recent time-window sample, percentiles or complete API/auth/network latency.

An EXPLAIN ANALYZE of the existing summary SQL, selecting the account with the
largest watched-episode history without returning identity or content, returned
10 cards in 292.463 ms, with 50.298 ms planning. Execution includes 21.319 ms
for the diagnostic account-selection CTE, which ordinary requests do not use.
The plan looked up and sorted episode candidates for 17 shows before the final
10-card limit. Production has an Episode `show_id` index, but no composite index
matching `(show_id, season_number, episode_number, id)` ordering. That is a
candidate to benchmark separately, not a demonstrated index speedup or an
applied migration. The service also performs a user/profile relationship lookup
before the summary query; a narrower existence check may remove unnecessary
work while retaining missing/deactivated-account semantics.

Firebase token verification, pool wait, Azure-to-database latency and the full
authenticated HTTP request were not timed. No development app was connected;
the local PostgreSQL server was not running. No production records, schema,
configuration or application code were changed.

18 focused Flutter cases pass, including both diagnostic cases and existing
summary/cache/action-readiness coverage. The backend regression executes the
actual summary SQL in isolated PGlite and passes its eligibility, gaps, owner,
season and response-contract assertions. Local evidence:
`build/verification/continue-watching-appearance-20261208/` (benchmark source,
frontend/backend logs and anonymised plan metrics). This diagnostic benchmark
documents current blocking behaviour; it is not a regression target for a
future loading fix.

Home starts its authenticated Continue Watching summary as soon as its signed-in
account is ready, independently of the initial reveal and full-library hydration.
It offers **Watched Sx Ey** for the next confirmed released regular episode and
**I've watched more** for Next 1/3/5 or an exact endpoint. A review sheet previews
the range and actual new episode count, skipping episodes already logged. Ranges
can cross seasons. Unknown or future releases block further quick logging;
specials are excluded. Up to 100 catalogue positions can be selected per action.
Manage episodes remains available for broader changes or incomplete metadata.

The watch date defaults to **Not recorded**. Today and Yesterday are explicit
choices. Episode titles and stills are not shown, preserving spoiler safety.
Writes are sequential, recheck current progress before saving, reject stale
account/show responses and stop further requests after an account change. Partial
failures keep confirmed saves and reconcile uncertain results. Undo lasts ten
seconds and affects only the acknowledged episodes from that action. It remains
usable after completing the show removes its card. The server compares each save
revision, so a later edit is preserved. Existing episode ratings are retained.

## Ownership

- `models/home_episode_progress.dart`: confirmed ordered selection, ranges and results.
- `data/home_continue_watching_data_service.dart`: authenticated reads, writes and conditional Undo.
- `data/continue_watching_store.dart`: bounded account/API-scoped presentation copies and clearing.
- `presentation/controllers/home_continue_watching_controller.dart`: account-scoped loading, saving and partial outcomes.
- `presentation/widgets/home_continue_watching_cue.dart`: Home card, options and feedback.
- `presentation/widgets/home_episode_catch_up_sheet.dart`: bounded root-navigator range/date sheet.

Show-detail episode management retains its existing route. The lower Home rail
now uses the same quick-action card as the leading cue: three mounted previews,
with remaining shows in a bounded, lazy, account-guarded sheet. The first personal
cue still follows Watch soon priority. See `home-inspiration-actions.md` for the
post-171 correction, direct Story reactions and preloaded inspiration sources.

## Compatible API extension

Full show responses expose `episodeProgressCapabilities: {undated: true,
conditionalUndo: true}`. Fresh summary responses can also supply the spoiler-free
`quickProgress` object described below. The corresponding capabilities enable
the card controls; every save still checks both flags on a fresh full-show read.
Without supported capabilities, Home offers Manage episodes.

The existing episode progress PATCH additionally accepts:

- `recordWatchDate: false` to store null. Omitted/true preserves legacy date behavior.
- `watched: false, expectedUpdatedAt: <acknowledged ISO revision>` for conditional
  Undo. It returns `applied: false` if the revision no longer matches.

No migration is needed. The backend change must be deployed before distributing
a client expected to show these actions in TestFlight. This implementation does
not itself authorize production deployment or a TestFlight upload.

## Local fixture and checks

`flutter run -t tool/preview_continue_watching_speed.dart -d <dedicated-simulator>`
opens a debug-only fictional The Newsroom fixture, with cached/fresh toggles,
detail-read counters, catch-up, logging and Undo. API traffic is blocked. It needs
no account or database and does not seed or mutate any user's data.

The guarded existing `../FlixieBE/scripts/seed-dev-return-journey.ts` and
`seed-dev-home-composition.ts` provide fictional Casey and The Newsroom. They are
rerunnable and preserve existing fixture choices. The daily local simulator uses
`tool/run_return_journey_local.dart`. Its fictional progress can be used to try
next-episode, cross-season catch-up and Undo immediately.

`../FlixieBE/scripts/test-home-episode-quick-actions-local.ts` requires the local
seed safety checks and fictional identity. It logs the next released episode
without a date, rejects a stale Undo revision, restores the matching revision and
checks that ratings survive. Cleanup never deletes a user's history.

Focused Flutter tests cover range selection, gaps, unknown/future releases,
preflight changes, partial saves, duplicate taps, account changes, legacy servers,
API serialization, Home priority/fallback and phone/tablet/landscape at 1×/2× text.
The shared native journey is `patrol_test/continue_watching_quick_actions_test.dart`;
run it only on the dedicated Patrol simulator.


## TestFlight rollout completed — 12 November 2026

Released in **2.0.11 (171)**. Successful deployment workflow revision is `38f2fcdbddce657f6b8ebe5dafba11da2544e24e`; both new public show capability flags, health and authentication gates pass. All 971 backend checks and 106 focused candidate app checks pass, with dedicated native catch-up/Undo and Story-card navigation evidence retained. The optional private diagnostic-journal export was blocked by automatic approval review and omitted; no exact worker startup marker was inspected. No schema change or production fixture seeding. See `build/releases/ios/2.0.11-171/` and `build/releases/backend/2026-11-12-episode-quick-actions/`.


## Compact controls and title alignment - 13 November 2026

The user requested next-episode and catch-up buttons on one row, a closer season
summary, and an ellipsis aligned with the show title. EpisodeQuickActions measures
full labels with the shared typeface at the current system scale. Controls use
compact 14px labels, remain at least 48px high, and share a row when they fit.
Narrow cards and larger text stack them. Saving keeps the same widths and disables
both actions. ContinueWatchingHeader positions the full 44px menu target at the
first title line without imposing its height on title-to-summary spacing. The
summary follows the complete title by 4px. When details would be cramped, artwork
moves above them. Posters keep their full 2:3 shape and card padding stays 16px.

The shared card applies in the top cue, lower rail and all-shows sheet. Data,
logging, dates, catch-up, Undo, fallback and confirmed removal retain their existing
ownership. No backend/schema change or database write. 32 focused checks pass,
including standard-phone next/catch-up/Undo with the actual font, layout at phone,
tablet, landscape, both themes and doubled text, and stable pending-save controls.
Scoped analysis is clean. Actual Flutter renders were inspected in two bounded
passes; no golden baseline was regenerated. No live simulator, full-suite or Patrol
run is claimed. No development app was connected for hot reload. Local only; not
uploaded to TestFlight. Evidence: build/verification/continue-watching-inline-actions-20261113/.


## Home refinements delivered — TestFlight 177, 13 November 2026

TestFlight **2.0.11 (177)** is verified **VALID / IN_BETA_TESTING**, build `e8885dea-33c1-414e-80ff-6cf5b796d7ab`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T22:01:39Z. This delivery supersedes the local-only status recorded during implementation above. Exact candidate checks, retained baseline failures and release artifacts: `build/releases/ios/2.0.11-177/`.

## Home heading and section spacing — 13 November 2026

The top and lower Home placements pass their heading to ContinueWatchingCarousel.
When more shows exist than the preview displays, All (N) sits at the heading's
right with a 44px touch target and an explicit accessibility label. Full labels
are measured with current system text scaling; narrow/larger text can put the
action on a right-aligned second line. The old extra footer row is removed on
Home. Opening All uses the same lazy, bounded root/safe-area sheet, full show list
and viewer-change guard. Profile callers retain their existing external heading
and footer behavior. Home's continuation-to-diary outer gap is reduced; internal
card padding and episode actions are unchanged. For you also follows its visible
page height so hidden cards do not leave an extra gap above Continue Watching.
97 focused checks and scoped analysis pass. See
`build/verification/home-section-spacing-20261113/`. Implemented locally after
TestFlight 177; no new deployment was requested.


## Latest Home refinements delivered — TestFlight 178, 13 November 2026

TestFlight **2.0.11 (178)** is verified **VALID / IN_BETA_TESTING**, build `019585eb-eaef-4a83-bcfd-542512a73a9b`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T23:51:00Z. All local follow-ups recorded above are included, with the required third-friend backend deployed. This supersedes their earlier local-only status. Checks, retained baseline failures and immutable artifacts: `build/releases/ios/2.0.11-178/`.

## Faster summary and return visits — 14 November 2026

Approved by the user's “do it” following the feasibility review. Implemented
locally after TestFlight 181; this entry does not record a deployment.

The existing owner-authorized `GET /users/:userId/shows/continue-watching` keeps
all existing response fields. Each card adds:

```json
{
  "quickProgress": {
    "nextEpisode": {"id": 123, "seasonNumber": 1, "episodeNumber": 3, "airDate": "2020-01-01"},
    "seasonWatchedEpisodes": 2,
    "seasonTotalEpisodes": 10,
    "capabilities": {"undated": true, "conditionalUndo": true}
  }
}
```

The database selects the first genuinely unwatched regular episode, including
gaps and season changes, before checking release eligibility. Specials, invalid
episode numbers, future/unknown releases, removed progress, dismissal and stale
history retain their guards. Season counts run inside the same SQL query and
only for the limited result cards. No episode history, next title or still is
added to the response. The existing active-user lookup remains unchanged; no
production database timing or query-plan claim is made.

Fresh summaries render season counts, next code and quick controls without
mount-time full-show reads. The complete catalogue loads when catch-up opens or
as the fresh preflight for a save. Old servers still use the existing catalogue
fallback. New summary parsing validates positive regular episode identity,
season counts, canonical released dates and action capabilities. Writes, partial
results, undated default and revision-guarded Undo keep their existing behavior.

Home reads the summary independently of reveal, profile refresh and library/diary
hydration. A ready TV cue can render while the diary is pending. Explicit Watch
soon keeps priority, including waiting for its separate initial lookup to resolve.
Remount and foreground resume revalidate only this narrow list when appropriate.

The saved summary is at most 20 cards / 96 KiB and expires after one day. Its key
and envelope are scoped to backend URL and database account. Only presentation
metadata is saved; episode titles are omitted. Restored rows are read-only until
a fresh response, including when a refresh fails. Fresh empty/401/403 responses
beat late cache restores. Logout/account switches clear the previous copy; root
activity signals also purge copies while Home is unmounted. Logs and Undo
invalidate pending reads. Optimistic removal, confirmation/failure and request
generations prevent pre-mutation replies from restoring a removed card. Revision
request scopes also prevent a new GET sharing an in-flight pre-mutation response.

Verification: 152 distinct focused app checks pass across the main run and final
action subset; scoped analysis and backend TypeScript checking are clean. The
production SQL executes in an isolated PGlite regression covering gaps, seasons,
release eligibility, owner isolation, removed rows and legacy fields. The native
fictional preview was hot restarted and exercised through catch-up five, Undo,
cached/fresh states and larger text; final runtime errors are clear. No production
fixtures or private accounts were used, and the full regression/Patrol suites
were not run.

An identical deterministic slow-load fixture measures summary readiness
3200→200 ms, visible card 3900→200 ms, enabled actions 4300→200 ms and full-show
reads before interaction 1→0. These are 50 ms sampled test-clock measurements,
using fixed reveal/library/diary/network delays, not production percentiles.
Evidence: `build/verification/continue-watching-speed-20261114/`.

Rollout requires the additive backend code plus an app build for the complete
zero-mount-read benefit. No schema migration is required. Backend rollout and a
new TestFlight upload have not been requested or performed for this follow-up;
the last delivered build remains **2.0.11 (181)**.


## Speed and loading-layout delivery — TestFlight 182

TestFlight **2.0.11 (182)** is verified **VALID / IN_BETA_TESTING**, build `02574c53-54e2-46a3-94db-e9fdf627c256`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T19:18:17Z. Backend 034c7ff21b48b788f6b0ca6a7848338d250e5702 is deployed. All331 focused candidate checks and973 backend cases pass. This supersedes the local-only statuses above. Complete evidence and limits: build/releases/ios/2.0.11-182/release-readiness.md.
