# Regression testing

## Mark watched up to an episode across seasons — 22 December 2026

Open a show’s Episodes tab as a member. The full detail response must
advertise `episodeProgressCapabilities.catchUp`. Older servers retain the
original episode and season actions. The new row opens an unselected grid.
An episode’s detail shortcut preselects that episode. Neither action writes
until the viewer confirms the preview.

```sh
flutter test test/features/movies/episode_catch_up_test.dart test/features/movies/show_detail_screen_test.dart test/features/movies/show_detail_action_flow_test.dart
scripts/test-patrol.sh -d <dedicated-test-device> -t patrol_test/show_detail_test.dart
```

The tests use fictional viewer data. A jump from S1 to S22 E5 of Grey’s
Anatomy adds 453 undated watches with empty history. With E2 already marked,
only 452 are added and Undo preserves E2. Check that an individual checkbox
still saves immediately and Undo sits beside the count. A stale preview
reloads progress. Switching accounts dismisses the picker. Tests cover
spoilers, missing dates, specials, landscape, tablets and enlarged text.

For a local server and fictional Casey, see `docs/episode-catch-up.md` and
`scripts/seed-dev-episode-catch-up.ts` in FlixieBE. Patrol reinstalls the app
on its dedicated test device and uses an isolated HTTP fixture.

## Watched action in film swipes — 13 December 2026

The follow-up adds the standard watch editor to Tune your picks. The current
workspace passes 51 focused checks, including cancelling without a write,
watch-only saves with no assumed date, optional ratings, idempotent lost-response
retry, preserving watches during Undo swipe, serial saves, account changes and
preventing a stale sheet after its metadata request. Small phones, landscape and
tablets retain access at doubled text; the shared watch form scrolls as a whole
when enlarged content cannot fit around a fixed Save action. Strict scoped
analysis also passes. Both dedicated native journeys pass with one executed test,
zero failures and zero skips: iPhone/dark receipt
`build/ios_results_1797182131764.xcresult` and iPad/light at doubled text receipt
`build/ios_results_1797182351160.xcresult`. Eight actual simulator captures carry
embedded origins in `.impeccable/review/taste-watched/`. Finish review and build
204 are pending; build 203 below remains the prior completed release. Native
fixtures use fictional local HTTP data and bundled posters, with no production
account writes or Firebase calls.

## Private film-interest swipes — 13 December 2026

The isolated TestFlight 2.0.26 (203) candidate passes 73 focused checks across
private swipe persistence, lost-response retry, neutral Skip, revision-checked
Undo, optional Finish, system Back, account changes, reduced motion, Home
recommendation-only refresh and existing discovery/taste journeys. Compact phone,
landscape and tablet layouts retain scroll access at doubled text. Strict scoped
analysis, 22 release-harness tests / 123 assertions and the iOS guard pass. An
initial parallel candidate run was interrupted after four controller checks;
the serial 73-check run is the release gate. No full Flutter regression suite or
golden regeneration ran.

Both final dedicated native journeys pass with zero failures/skips: iPhone/dark
(including system Back after saved reactions), receipt
`build/ios_results_1797176596175.xcresult`, and iPad/light at doubled text, receipt
`build/ios_results_1797176140822.xcresult`. Eight actual simulator captures carry
embedded origins. The finish review’s one material finding, the doubled-text
stamp word break, was fixed and scored resolved; the verdict covers that fix.
The design comparison preserves DESIGN.md and .impeccable/design.json. These are
fictional local HTTP/bundled-art fixtures, not production users or a hardware
performance benchmark.

The API release passes 1,066 checks and build/type checking, including actual
Prisma queries/transactions against disposable PostgreSQL, strict actor/payload
validation, idempotent retries, CAS Undo, privacy constraints, profile staleness,
negative/positive affinity effects and detaching stale pending recommendations.
The two-schema rehearsal preserves watch rows and old column writers. The
compatible private migration and accurate Prisma journal records were applied
remotely before the requiring API. A full-export workflow was cancelled before
its backup step; the code-only deployment at
`7e76a95b3115f05b96bfcbafb3b40d46a0a42d4b` succeeded. Live source/health and anonymous
route denial are verified without production fixture writes.

Apple confirms build 203 is VALID / IN_BETA_TESTING with exact notes and the
existing internal group, retaining build 202. All 3,888 frozen inputs and artifact
hashes match after upload. Signed app/widget, production capabilities, Xcode 27.1
and approved artwork validate. Evidence: `build/releases/ios/2.0.26-203/`,
`build/releases/backend/20261213-taste-swipes/` and
`build/verification/taste-swipes-20261213/`.

## Activity swipe-back opacity — 13 December 2026

All 37 focused checks pass across `activity_back_transition_test.dart`, existing
`instant_swipe_page_test.dart`, activity tiles and Home people activity. Eight
new phone/tablet, dark/light and doubled-text cases exercise the actual Community
and Friends post pages on `InstantSwipePage.quick`. Rendered pixels cover the
contrasting fixture feed/canvas during partial swipes, button Back and completed
swipes; cancelling preserves the post and returning preserves feed position.
The pre-fix phone cases reproduce transparent content. The initial tablet probe
sampled translated text rather than the background; the final probe follows the
page's blank margin, preserving all opacity/navigation assertions. Initial
fixture/probe failures remain in evidence. Strict scoped analysis, final Dart
MCP analysis and the layout scan are clean.

All four dedicated native journeys pass: two on iPhone/dark and two on iPad/light
at doubled text, with zero failures/skips. Receipts:
`build/ios_results_1797159085296.xcresult` and
`build/ios_results_1797159322737.xcresult`. All four held-gesture captures were
inspected; the foreground covers the feed throughout its visible region.
Fresh native fixture launches verify the changed runtime; no relevant activity
development app was running for hot reload. Fixtures use fictional Robin/Alien
activity and mocked services, with no Firebase initialization or real accounts.
The red feed/canvas is an opacity witness; touch crosshairs and test labels remain
visible in the native captures as instrumentation. Production changes only supply
each Post scaffold's themed background. Source hashes remain unchanged after
the native checks. No global transition timings, golden baselines, full regression
suite, backend or TestFlight release are changed. Evidence:
`build/verification/activity-back-transition-20261213/`.

## Full-width episode descriptions — 13 December 2026

All 15 focused checks pass across `show_episode_card_layout_test.dart`,
`show_episode_updates_test.dart` and `show_episode_sheet_test.dart`. Six new
cases cover small and large phones, landscape, tablet, light/dark themes and
doubled text. They verify the full synopsis spans the card beneath the action,
its final line remains reachable and opens details, and the enlarged Watched
control keeps its independent action and at least a 50-pixel touch target. The
width checks fail on the previous layout. Existing save/retry, spoiler and
stable-progress behavior retain coverage. Scoped Dart analysis and the layout
scan are clean. Offline native phone/dark and iPad/light at doubled text were
inspected; both hot-reloaded without runtime errors. The fixture background was
corrected to supply the app's themed canvas beneath its transparent Scaffold;
the confirmation captures show readable copy and no overflow. Evidence:
`build/verification/episode-list-layout-20261213/`.

The fixture is `tool/preview_episode_list.dart`, with fictional episode copy and
fallback artwork, no account/API initialization or production writes. At the
user's subsequent TestFlight request, isolated 2.0.24 (201) reran all 15 focused
checks and passed strict scoped analysis, 22 release-harness cases/123 assertions
and the iOS guard. A test-only const lint was corrected without weakening any
assertions. The initial harness Ruby/Bundler environment errors are preserved;
the final supported-environment harness has zero errors/skips. TestFlight 201 is
available internally: Apple/group readback at 10:05:44 UTC confirms VALID /
IN_BETA_TESTING, COMPLETE without errors/warnings and exact tester notes. All
3,870 frozen inputs, signed app/widget, capabilities, artwork and source/symbol
artifacts validate. The local disk-space failure and post-acceptance resume-file
error are retained; clearing rebuildable caches and distribution-only recovery
completed delivery. No full regression suite, golden update or backend deployment
ran. Release evidence: `build/releases/ios/2.0.24-201/`.

## Home review body and alignment — 11 December 2026

66 focused checks pass across the new review-body/layout cases and existing
people-first activity, preview, action layout, tablet pairing and full-post
journeys. New checks verify the full body reaches the Text widget, three rendered
lines actually overflow to ellipsis, and title/score start at the body’s left
edge below the avatar row on phone, tablet and enlarged text. Spoilers, rating
privacy, avatar badges, reaction/comment actions and full-review/profile routes
retain coverage. One existing missing-braces lint in the touched presentation
model was fixed; fatal-info scoped analysis is clean.

Both dedicated native iPhone journeys pass (2 successful, 0 failed/skipped).
Receipt: `build/ios_results_1797029120003.xcresult`. The inspected native capture
is a fictional review component with fallback artwork and visible test-runner
instrumentation, not a real-account post. Evidence:
`build/verification/home-review-preview-20261211/`. The development app
hot-reloaded. At the user's subsequent request, isolated TestFlight 2.0.23 (200)
reran all 135 combined focused checks and passed strict analysis, 22 release-harness
cases/123 assertions and the iOS guard. Apple independently confirms VALID /
IN_BETA_TESTING, COMPLETE without errors/warnings and exact en-GB notes at
23:19:10 UTC; the existing internal group's access is verified at 23:19:11.
All 3,868 frozen inputs and release artifact hashes match. Receipt:
`build/releases/ios/2.0.23-200/`. No backend deployment, golden regeneration or
full regression suite ran.

## Season completion and saved-score clarity — 11 December 2026

69 focused checks pass across Home completion/placement, season score widgets,
controller/journey, reminder store/controller/widgets, completion hooks and the
independent overall-score flow. Six overlapping Home/journey cases pass after
adding the genuine-unrated overall response to the fictional Sharp Objects
fixture. The two original user reports have failing-before/passing-after
regressions: the saved completion card existed below discovery, and the personal
9/10 was obscured by an empty Community chart. Scoped analysis is clean and the
running development app hot-reloaded successfully.

Three native journeys pass across the final dedicated iPhone runs. Home completion
and the one-vote personal/community view pass in
`build/ios_results_1797028169058.xcresult`; save/retry/remove, preserved overall
score and account-change draft rejection pass in
`build/ios_results_1797028751976.xcresult`. Earlier combined runs retain the save
journey's failures: it used `ensureVisible` beneath pinned show tabs. The corrected
journey scrolls to hit-testable controls, asserts each sheet opens, and waits for
the independent overall-score result. Original behavioral assertions are retained.
No failed/skipped cases remain in those final focused journeys.

Four native captures were inspected in
`build/verification/season-feedback-20261211/`. They use fictional progress/scores
and image fallbacks, with the test-runner overlay visible. The Home capture is
aligned to the card for review after the test first asserts that Rate was already
visible at the completion position. Runtime changes are only Home placement and
the season-ratings presentation; backend and persistence policies are unchanged.
At the user's subsequent request, these fixes shipped with the review-preview
changes in internal TestFlight 2.0.23 (200), independently verified at 23:19:10 UTC.
Its exact candidate passes all 135 combined focused checks and release safeguards;
see the release receipt above. No full regression suite, golden replacement or
production account write was made.

## Video publication dates — 11 December 2026

20 focused checks pass across `title_videos_test.dart` (11),
`title_videos_loading_test.dart` (3) and the existing loaded-thumbnail render
tool (6). New British/US cases assert publisher/date copy, the spoken publication
date and first-tap playback. Checks run with `TZ=America/Los_Angeles` to catch a
midnight UTC publication shifting to the previous date. Layout coverage includes
small phones at 2x text, landscape and light-mode tablets. Component captures
were inspected at `build/verification/title-video-dates-20261211/`; they are not
native full-page or playback evidence. Scoped analysis is clean and the running
development app hot-reloaded successfully. At the user’s subsequent request,
the exact isolated candidate reran all 20 checks and passed release safeguards.
TestFlight 2.0.22 (199) is now available internally: Apple independently confirms
VALID / IN_BETA_TESTING, COMPLETE without errors/warnings, exact testing notes
and the existing internal group’s access at 22:02:51 UTC. All 3,861 source inputs
and signed artifact hashes match. Receipt: `build/releases/ios/2.0.22-199/`.

## Cast, favourites editing and shared-list profile links — 11 December 2026

TestFlight 2.0.21 (198) is delivered internally. Independent Apple readback at
18:24:42 UTC confirms VALID / IN_BETA_TESTING, COMPLETE without upload warnings
or errors, exact testing notes and access through the existing Flixie group.
The isolated candidate restores verified 197 plus only the scoped runtime and
fixture changes; its 52 focused checks, clean analysis, 22 release-harness cases
/123 assertions and iOS guard pass. Signed app/widget, production capabilities,
approved artwork, portable source, symbols and all 3,860 post-upload input hashes
are verified. The accepted upload's local resume-file error was completed with
distribution-only recovery; no binary re-upload or public release. Receipt:
`build/releases/ios/2.0.21-198/`.

52 focused checks pass across Cast routing/state, guest public paths, profile
removal/ranking, regional labels, TV metadata and existing list/member flows.
New cases cover Person -> Back with query/sort/scroll retained, ready-cast reuse,
direct-entry parent fallback, retry/empty search, favourite removal cancellation,
failure/retry, last-item Done, ranking after removal, account-switch rejection,
and member names/avatars returning to the filtered list. Small-phone, landscape
and tablet checks include doubled text. The editor heading and feedback now
scroll with its reorderable list so enlarged copy cannot overflow the sheet.

The final dedicated iPhone Patrol run passes all three journeys (3 successful,
0 failed/skipped), including the scrolling/body-typography adjustment. Receipt:
`build/ios_results_1797009312491.xcresult`; the earlier pass is retained at
`build/ios_results_1797008452428.xcresult`. Scoped analysis is clean. The final
body/removal and cast-fixture reruns pass nine and eight cases respectively;
these overlap the 52-case set rather than adding unique coverage.

Native Cast light-mode screenshots were inspected on the dedicated iPhone
iOS 27.0 and iPad iOS 26.5 simulators. These intentionally use fictional actors
and image fallbacks; they verify page/grid layout rather than real image-server
availability. The offline iPad app hot-reloaded successfully and reported no
runtime errors. Dark appearance and larger-text layout have focused widget
coverage; the native functional journeys also use the existing dark theme.
No full regression suite, golden replacement or deployment ran.

Offline previews: `flutter run -t tool/preview_feedback_navigation.dart -d
<dedicated-simulator>`. `--dart-define=FEEDBACK_SURFACE=films`, `shows` or
`members` selects the other fixtures; default `cast` uses the production router.
`FEEDBACK_SCALE=2` and `FEEDBACK_DARK=false` support text/light checks. Fictional
actors, favourite entries and list accounts use isolated HTTP/preferences;
member profile destinations in that fixture are labelled routing stubs. No
database seed or production account is needed for these navigation changes.
Evidence: `build/verification/feedback-navigation-20261211/`.

## Watchlist tab and contextual picking — 11 December 2026

TestFlight 2.0.20 (196) was distributed internally at 16:29:12 UTC. Independent
Apple readback at 16:30:15 confirms VALID / IN_BETA_TESTING, exact tester notes
and access through the existing Flixie internal group. The isolated release
candidate passes 200 focused checks, eight final Home/router checks after
mechanical lint cleanup, strict scoped analysis, 22 release-harness cases /
123 assertions and the iOS guard. These checks overlap the implementation
runs below. All 3,852 frozen inputs and signed release artifacts match after
upload. Public store state is unchanged. Receipt: `build/releases/ios/2.0.20-196/`.

Implemented Home / Search / Watchlist / Social / Profile in the retained shell,
native iOS bar and tablet sidebar. Focused checks cover Home's solo/shared
actions before discovery, Social's shared entry across scopes, current-group
preselection, valid audience/member counts, preserved Watchlist/Search queries,
film-detail return, direct-link Home fallback, account changes and dismissed
in-flight requests. Existing save feedback, profile/title library links,
notification exits, guest navigation, Watchlist opening/help and guided picker
behaviour retain their coverage.

Evidence: `build/verification/watchlist-navigation-20261211/`. The primary set
passed74 cases and the tab-entry/notification set passed77. Final changed UI
checks pass on their targeted reruns (`router-final.log`,
`social-entry-final.log`, and the passing navigation/Home/render cases in
`final-ui-tests.log`). Existing guided picker/selection cases passed in
`final-picker-tests.log`; its new direct-link case initially exposed a missing
async library method in NavigationAuth and passes with that fixture corrected
in `router-final.log`. These runs overlap; do not sum them as unique cases.
Official Dart MCP scoped analysis reports No errors (`analysis-mcp.json`).

The final `scripts/test-patrol.sh -d B49E1266-AB60-400F-B213-8AB3365CA331
-t patrol_test/pick_navigation_test.dart` run passed on the dedicated Flixie
Profile Patrol iOS27.0 simulator:1 successful,0 failed/skipped. It executes
friend and preselected-group recommendation requests with fictional transport,
checks exact submitted audience IDs, retains queries through native tab taps,
returns from film details with source attribution and survives background/resume.
Final native receipt: `build/ios_results_1797001687582.xcresult`;
`patrol-ios-final.log`. The earlier native pass is retained separately. Swift
symbols/labels were rebuilt. DTD found no development app for hot reload.

Inspected renders cover the implemented Home controls, Social, group detail and
Watchlist across phone,320px doubled text, landscape and tablet. An actual22px
Social overflow was fixed with a bounded scrolling header. Enlarged navigation
uses a full-width selected label rather than narrow fragments. Initial control
renders used an unregistered test fallback font; final renders register the real
font families and Home button styles retain theme typography. The new group
action is readable/reachable at large text; existing group activity shared-list
copy and group tabs still have cramped320px/2x presentation outside this scope.
No golden baseline was changed. Some fixtures intentionally log failed optional
reads; their assertions and API isolation remain. No full regression suite,
physical-device/Android native run, database seed or backend deployment was performed.

Local fixture preview: `flutter run -t tool/preview_pick_navigation.dart -d
<dedicated-simulator>`. Casey, Robin, Jo, Alien fans, Alien and Spider-Man use
only `test/support/pick_navigation_fixture.dart`; no production identity or
transport is used. The source manifest covers17 implementation files. The
saved starting-workspace patch covers15 of them; the result-card and discovery
entry owners were discovered later and have only final hashes.

## Paired backend completed — 11 December 2026

TestFlight 2.0.18 (194)'s complete backend is now deployed and live verified as
`2bf1a31e49a0fd2d4a77cecfd56d79524199b205` through
[48785451542](https://github.com/lauradouglas/FlixieBE/actions/runs/48785451542).
All 1,047 backend checks pass. Personal Continue Watching ordering is delivered;
the earlier Azure-blocked status is superseded. The extra check of the old API
before upload was removed; build/tests, backup and post-deployment checks remain.
No new app binary was needed. Receipt:
`build/releases/backend/20261211-remove-predeployment-check/release.json`.


## Season ratings and startup — TestFlight 2.0.18 (194), delivered 10 December 2026

Apple independently verified VALID / IN_BETA_TESTING and COMPLETE at 21:17 UTC.
The existing Flixie internal group includes 194 automatically and retains 193.
Includes the approved Back on Home season-completion reminder, optional separate
overall-show rating underneath, splash loading dots and bounded first-Home
preparation, preserving Rate & log from 193. 153 focused Flutter cases, clean
scoped analysis, 22 release-harness cases/123 assertions and both native startup
and season/overall journeys pass. Signed IPA, symbols and 3,843 source inputs are
archived in `build/releases/ios/2.0.18-194/`. Internal distribution only; public
store unchanged and release notifications disabled.

Backend watch-recency sorting remains unverified: Azure OneDeploy and publishing
service return 503; the separate management recovery credential has expired.
The user has no Azure access. The user subsequently requested all pending backend
changes, so the broader release is being reconciled against verified live source
and current main. Do not describe Continue Watching ordering as live until exact
backend revision verification succeeds. TestFlight notes omit that claim.


## Optional overall ratings and personal Continue Watching order — 10 December 2026

69 focused Flutter checks across 12 files pass, with strict scoped analysis clean.
The updated native season-reminder journey passes on the dedicated Flixie Profile
Patrol iOS 27.0 simulator (1 successful, 0 failed/skipped), covering separate
overall/season saves, failed-save retries, preserved season draft/recommendation
and persistent dismissal. Additional widget cases cover unloaded/failed reads,
overall-only saves, Cancel/discard, account switches during reads/saves, and
phone/320px doubled-text/landscape/tablet scrolling. Existing title/season editors,
show episode actions, quick logging/Undo and presentation caches retain checks.

Six focused backend cases and TypeScript pass. Real production SQL in isolated
PostgreSQL proves mixed dated/undated watch recency, within-show episode selection,
backdated edits, actor isolation, release-date independence and ordering before
LIMIT. A Flutter regression preserves server order through parsing/cache restore.
No new API field, schema, production fixture, full regression or golden update.

Evidence: `build/verification/season-overall-20261210/`; native bundle:
`build/ios_results_1796933825627.xcresult`. No development app was connected for
hot reload; native verification launched fresh. No backend or TestFlight release
was requested/performed. The ordering fix needs backend deployment for live users.

## Completed-season Home reminders — 10 December 2026

56 unique focused checks pass across completion selection, bounded local
persistence, account/read guards, Home presentation, real Home/show save hooks,
failed-save retry, concurrent episode completion, confirmed/rejected conditional
Undo and existing season/episode/quick-action regressions. Strict scoped source
and fixture analysis is clean. Four inspected renders use Manrope/Material icons
and cover phone, 320px phone at 2× text, landscape and tablet, with full 2:3 posters
and scroll access to controls. Initial optional-store queue/test-fixture failures
were fixed with existing assertions retained; no golden baseline changed.

`patrol_test/season_rating_reminder_test.dart` passes on the dedicated Flixie
Profile Patrol iOS 27.0 simulator: 1 successful, 0 failed/skipped. It uses only
fictional offline state and checks explicit sheet opening, retry, season-only
save, retirement and persistent Not now. The native build launches fresh;
DTD had no connected development app for hot reload. No full regression suite
or production/backend/TestFlight deployment ran. Feature/fixture instructions:
`docs/season-rating-reminders.md`; renders, focused logs, analysis and native
receipt: `build/verification/season-reminder-20261210/`.

## TestFlight 2.0.16 (192) — 9 December 2026

The user requested all current app changes in TestFlight. The exact frozen
candidate passes **347 focused Flutter checks** across 41 files, strict scoped
analysis, 22 release-tool cases/123 assertions and the iOS release guard.
Initial verification found five episode-detail failures: the cached preference
future created in setup's real async zone completed after widget assertions.
The toggle helper now drains that work before asserting and starting the next
test. Existing assertions remain, and the full focused set passes on rerun;
the correction changes only the test. No full regression or golden update ran.

The projection/startup journey also passed on dedicated iPhone (iOS 27.0) and
iPad (iOS 26.5) simulators and Android API 37.1, as recorded below. The signed
IPA verifies the native projection launch storyboard, official F and approved
wordmark, production capabilities, and strict app/widget signatures with matching
2.0.16 (192) versions. All 3,820 frozen inputs and current app inputs still match
after upload; the portable source, IPA and symbols are verified and hashed.

Apple independently confirms VALID / IN_BETA_TESTING at 03:51:12 UTC, a COMPLETE
upload without errors/warnings and exact en-GB testing notes. The local uploader
resume-file error occurred after acceptance; distribution-only recovery completed
the existing build. Public store versions remain unchanged. Release evidence:
`build/releases/ios/2.0.16-192/`; native receipts:
`build/verification/projection-splash-2026-12-08/`.

## Independent Watchlist opening — 8 December 2026

96 focused Watchlist/library/auth cases, eight Home startup/priority cases and
seven backend Watchlist cases pass. Strict Dart analysis and TypeScript checking
are clean. New feature tests cover narrow saved-title loading, honest unknown/
empty/error state, retained refresh content, read/write account races, actual
HTTP coalescing after edits and favourite prerequisites. The real router/Auth
fixture renders the saved list body on the next frame while full hydration is
held for four seconds, with no opening opportunity requests. These are fixture
dependency timings, not production device/API measurements.

All three dedicated native Patrol targets pass: `watchlist_opening_test.dart`,
`watchlist_paging_test.dart` and `watchlist_opportunities_test.dart`. The new
opening target shares the router fixture with the responsive widget tests;
the opportunity journey checks zero requests before selection and preserves
exact counts/filter/clear assertions after selection. Existing 400-title paging
and provider/friend batch bounds remain covered. Reproduction commands, logs,
source hashes and native result bundle are recorded in
`build/verification/watchlist-opening-fix-20261208/README.md`. No full regression
suite or golden regeneration ran.

## Continue Watching without the Watch soon wait — 8 December 2026

58 focused checks pass across immediate TV display, Watch soon priority,
existing summary/store loading, full-show read budgets, carousel access,
save/catch-up/Undo, personal fallbacks, responsive Home and startup recovery.
Six new fresh/cache × empty/film/failure cases fail before the fix and pass
after it: a ready card is visible at test-clock 0 ms while the priority response
is held for 4,000 ms, with zero catalogue reads. These controlled timings do not
measure production device/network latency.

The real Home regression holds both library hydration and priority lookup,
starts an episode save, then resolves a film priority. The same card element
moves below Watch soon, completes its save and offers working Undo. Both normal
and reduced motion pass. A separate logout-before-priority case rejects the
late response. Existing small/large phone, tablet, landscape and 1×/2× text checks
retain their assertions. A shared Home carousel GlobalKey preserves the episode
controllers across the two mutually exclusive placements.

Strict analysis is clean. No golden baseline was regenerated. No backend,
database, production fixture or deployment change; the full regression and
Patrol suites were not run. Dart tooling had no connected apps and Simulator
inventory had no booted devices, so no native refresh or visual inspection is
claimed. Local fictional fixtures, before/after logs and timing records:
`build/verification/continue-watching-priority-fix-20261208/`.

## Background profile loading and page readiness — 8 December 2026

157 focused checks pass across background auth/profile loading, own/friend
Profile controllers and screens, badge customisation/cache lifecycle, real-router
readiness, Home controller/opening handoff and Settings. Held requests prove that
startup can warm library/badges without Home, independent navigation stays usable,
opening Profile joins badge warming and role borders survive library hydration.
Tests also exercise optional badge failures, permission rechecks for friends,
account/activity/save races, Watchlist recovery and genre selection hydration
within its bounded root/safe-area sheet. Existing responsive checks cover small/
large phones, tablets, landscape, both themes and doubled text.

Initial verification found two pre-existing Home test failures expecting the old
TrendingCarouselSkeleton and “Pick for me” text. Both failures reproduced in an
isolated temporary source copy with this task's AuthProvider changes removed.
Focused passing
run: `/tmp/flixie-background-loading-verified.log`; baseline evidence:
`/tmp/flixie-home-existing-baseline.log`. These temporary logs are session evidence,
not release artifacts or performance measurements.

**Home test follow-up, requested 8 December:** Both startup/recovery tests now
match CompactTrendingCarousel/CompactTrendingSkeleton, the “Trending” source tab
and “Pick a film” shortcut. They retain held-library/held-trending timing,
single-flight hydration, independent recommendations, failure/manual recovery,
resume throttling and account-switch assertions. The recovery test also switches
between For you and Trending while both requests are pending and verifies the
loaded film remains available through recommendation failure and manual recovery.
Only tests and verification notes changed; no app refresh is needed for this
follow-up. Both focused cases pass; strict analysis is clean. Session evidence:
`/tmp/flixie-home-startup-fixes.log` and
`/tmp/flixie-home-startup-fixes-analysis.log`.

Dart tooling found no connected development apps, so hot restart/native visual
inspection was unavailable. No full regression suite, Patrol, backend write,
production fixture or deployment was performed. Existing guarded local badge
seed data remains suitable for manual testing.

## Home composition, watchlist labels and four-finger Pip — 12 November 2026

The main focused set passes **78 checks** across Home availability/controller
selection, personal priority, phone/tablet layout, discovery switching, finite Pip
motion, friend previews, full-source paging, actual router destinations, startup
handoff and the existing first/quiet save/log journey. A subsequent friend-post
check brings this to **79 distinct cases**: an open post clears immediately on
account change. The four friend checks pass together. After fixture improvements,
all nine Home-router/opening checks pass again; these are reruns, not nine extra
cases. TV-cue dismissal remains available and its two normal/doubled-text cases
pass after the final change.

Small/large phones, landscape and tablets are exercised at normal and doubled
text. Posters keep full portrait artwork. Cinema release and Check showtimes are
separate wrapping labels; service labels preserve their actual evidence. No
visual golden was replaced. Live iPhone review confirmed the corrected Pip,
completed popcorn stack, confirmed Newsroom progress and lower diary placement.
The development app was rebuilt for the new asset and refreshed after functional
edits; the last runtime-error query was clear. No frame-rate claim is made.

Scoped analysis passed for 19 changed implementation/journey files, the five
final privacy/fixture targets, and the three final TV/Home targets. The exact logs
are retained in `output/home-composition-2026-11-12/`. Full regression was not run.
The new native journey is `patrol_test/home_composition_test.dart`, sharing the
actual router journey with `test/features/home/support/home_composition_journey.dart`.
The first native build hit a full disk while compiling Firebase, before running
tests. Generated Flutter/index caches were cleared, recovering 4 GB. The retry
then passed **one isolated iOS journey with zero failures** on Flixie Profile
Patrol, covering the source tabs, full watchlist, rich film details/sheet dismissal
and picker. Result: `build/ios_results_1794480367619.xcresult`; the successful native
log is retained with the focused logs. The everyday development simulator was not
reinstalled by Patrol. The dedicated test simulator was shut down afterwards.

The guarded backend seed `scripts/seed-dev-home-composition.ts` was dry-run,
applied and rerun locally. Real friend and TV queries returned fictional Robin's
Alien activity and Casey's Newsroom S1 E1. No real user's activity/preferences were
overwritten. Existing startup/capture anchors now use A little inspiration, and
the startup fixture supplies explicit included/free-offer evidence for its saved
Alien card. Test logs may show existing fixture-rejected read-batch POSTs and
unavailable detail subsections; no account-write endpoint is permitted by that
fixture and the navigation assertions execute the actual screens.


## TestFlight 166 delivery verified — 11 November 2026

TestFlight **2.0.11 (166)** is independently verified **VALID / IN_BETA_TESTING**, build/receipt `70c43359-6746-4a3e-bbad-52cfc67d0902`, with exact tester notes and a COMPLETE upload receipt without errors/warnings. Accepted 2026-11-11T23:10:46Z, processed 2026-11-11T23:22:30Z, internally distributed 2026-11-11T23:22:32Z.

The final IPA contains the exact user-approved lettering bytes. All 3,591 source
inputs match through signing/upload; verified portable source and symbols are
retained. App/widget versions, strict signatures, production capabilities,
App Group and ZIP CRC pass. 62 approved-candidate focused checks pass and scoped
analysis is clean. Evidence: `build/releases/ios/2.0.11-166/`. See the correction
record below for the native recording limits and superseded lettering attempts.

## Opening alignment correction after build 165 — 11 November 2026

The real iOS root shell still had a default page slide, despite Home's own
NoTransitionPage. A new real-router regression reproduced centre x=215 → 348 on
a 430-point screen. The shell now uses an explicit NoTransitionPage, so the
existing handoff measures its stationary AppBar target. Eight iOS/Android cases
cover small/large phones, landscape and tablet, checking a leftward trajectory,
a last-moving-frame landing within 0.1 logical pixel of the settled wordmark,
and a padded location inside the actual AppBar. Existing deep-link interruption,
retained navigation, reduced-motion and signup behavior remain covered.

The final user-approved lettering is `wordmark-lowered-v2.png`, selected after
the user requested two further downward nudges. Its exact review/runtime hashes
are recorded in `lettering-approval.json`. Pixel assertions now protect that
chosen optical balance rather than forcing the visible ink onto one baseline.
All 62 checks pass again with the approved asset in the isolated candidate;
scoped analysis is clean. The initial signed IPA was not uploaded and is stored
separately from the final upload path. The earlier native recordings below
establish the flight geometry; their lettering is superseded by this choice.

The first whole-suffix upward correction looked too high to the user. The
artwork generator now balances the suffix stem height and subpixel optical
position from an unchanged original source, preserving the lettering. Nine
bitmap checks cover the Flutter asset, all three iOS scales and all five legacy
Android densities. The source/native artwork is intentionally regenerated;
no visual golden is updated. **All 62 focused checks pass on the isolated 166
candidate**, and scoped analysis reports no issues. Release guard passes.

Final native recordings: `phone-fresh.mp4` and `tablet-fresh.mp4`, under
`output/startup-left-handoff-2026-11-11/`. The tablet uses doubled text. Inspected
opening/moving/landed/ready frames show the corrected position and lettering.
Exception scans are clear, and all 175 phone / 167 tablet decoded frames have
zero >90%-near-white screens. These fixture recordings begin after debugger sync;
no cold-start latency, global smoothness or frame-rate claim is made. No new
Patrol run is counted. The earlier delayed phone capture includes a fixture
session timeout and is excluded from final opening evidence. Initial fixture
cleanup and last-frame sampling failures remain recorded with the final passes.

The everyday local app was rebuilt and confirmed at Casey's Home in
`development-final.png`. Missing local Auth/Storage emulators and the absent
fictional Auth login were restored using the guarded existing seed; the running
Firestore process and existing database data were preserved. The separate partial
emulator export retains the original saved snapshot. The optional local
foreground database error remains unchanged. The full one-command service
launcher was not verified with this partial emulator hub.

Build/source/signing and Apple receipts: `build/releases/ios/2.0.11-166/`.
The exact original 165 Xcode pre-action helper was restored after its omission
from the portable archive was detected. It is included in 166's 3,591-entry source
manifest, with an adjacent addendum for the unchanged 165 archive. App runtime
scope remains the router and opening artwork only. Full regression was not run.

## Internal TestFlight 2.0.11 (165) — 11 November 2026

The isolated production candidate passed **144 focused app checks**: 131 across
opening/Home/controller, diary/save/log guidance, routing and responsive behavior;
13 additional Home image/subscription checks. Logs are retained under
`build/releases/ios/2.0.11-165/`. The subscription fixture originally attempted a
page gesture while the real opening overlay owned input and then waited on a
repeating loading skeleton. It now advances the handoff before that gesture and
uses bounded frame pumps. Original friend-fetch/profile/badge/exception assertions
remain intact; the initial failure and final pass are both retained.

Full-library analysis reports no errors/warnings and 12 informational lints.
Fastlane harness: 22 runs, 123 assertions, no failures/errors/skips. Release guard
passes. Native opening evidence below applies to the exact frozen startup source;
no universal smoothness, cold-start latency or frame-rate claim is inferred.
The full regression suite was not requested or run.

Production main/API/Firebase settings, app/widget 2.0.11 (165), strict signatures,
production entitlements, App Group, IPA CRC and artifact checksums pass. All 3,582
portable source inputs remain unchanged through signing/upload; Fastlane's
generated report is retained separately. Source archive bytes were verified
against every manifest entry. Apple independently confirms **VALID /
IN_BETA_TESTING**, exact notes and a COMPLETE receipt without errors/warnings.
Internal distribution completed at 21:29:21 London, ID
`dbde9583-f7f3-49cf-9d27-1aa1d47d051d`. The accepted upload was completed through
distribute-only after the known local uploader resume-file error; no duplicate
binary upload. No backend, App Review, external beta, Android or production
fixture action. The earlier local-only status in the UI-validation record below
is superseded by this user-authorized internal TestFlight delivery.

## Seamless startup handoff — 11 November 2026

Implemented the approved native wordmark → session splash → measured Home header
handoff and independent Home loading. Native artwork is intentionally generated
by `flutter test tool/render_startup_brand_test.dart`; no visual golden was
regenerated. Native inspection caught a 47-pixel outgoing-placeholder overflow;
retaining its natural layout fixed it without weakening exception assertions.
The finish review also caught the late saved-film rail inserting above Trending.
A size-only entrance could already be settled at the sampled native frame, so
initial hydration now uses reserved portrait/title slots. Populated content has
the same rail height; later empty/nonempty changes may resize briefly. Reduced
motion bypasses these animations. Small-phone/doubled-text regressions verify
that the position below the initial rail remains identical through hydration.

Final focused checks: **77 passed** across handoff geometry, splash branding,
trending placeholders, Home controller/recovery/personal sections, shared-link
startup, watch-invite startup and first-open discovery routing. This includes the
four new rail/reduced-motion checks; earlier 73/45/22/75-case runs overlap and
are not additional distinct cases. Analysis of the final 16 runtime/test/fixture targets
reported no issues. The full regression suite was not run.

Dedicated native iPhone and iPad journeys each passed one test, zero failures and
zero skips. They use the real router, auth provider and Home with a fictional
identity, independently held session/library/trending/plans, bundled poster art
on loopback and a mock API rejecting writes. They cover usable Home with pending
data, subsequent placeholder replacement and retained navigation without replay.
Commands use `scripts/test-patrol.sh -d <dedicated-device> --target
patrol_test/startup_handoff_test.dart`. Receipts:
`build/ios_results_1794423874735.xcresult` and
`build/ios_results_1794426871429.xcresult`. The final iPhone run adds strict
initial/intermediate/settled rail-height equality with trending/plans still held:
`patrol-iphone-stable-final.log`, receipt
`build/ios_results_1794429690494.xcresult` (one passed, zero failed/skipped).
The earlier sampled-height failure is preserved in `patrol-iphone-motion.log`;
`patrol-iphone-stable-rail.log` discovered zero tests and is excluded. Optional
renderer PNGs existed inside the test sandbox (their paths are in exported
native diagnostics); Patrol removed that sandbox. Current retained visuals are
the separate native recording/frames, not those transient PNGs.

The final Android startup journey also passed. Its aggregate Gradle command
returned exit 1: XML records 14 instrumentation cases, 13 passed and the existing
`AuthSessionPersistenceTest.sessionSurvivesProcessDeath` requirement failed at
line 20 because ordinary Patrol supplies no `authPhase`. That fixture belongs to
`scripts/test-android-auth-session.sh` and its separate phase sequence. This is
the previously documented aggregate-run limitation, not a green aggregate run;
no assertion was skipped or weakened. XML is retained as
`output/startup-handoff-2026-11-11/android-native-test-results.xml`.

Final native phone/tablet recordings include the rail correction, with no runtime
exceptions. Every decoded frame was inspected for a >90%-near-white screen:
177 final phone-preview frames and 442 tablet frames, zero matching frames. Full-viewport
opening/loading/ready frames were also visually inspected. Light appearance and
reduced-motion native captures plus responsive/large-text widget checks cover
those adaptations. Recordings use controlled, deliberately held fixture data;
durations are not startup-speed or frame-rate benchmarks, and these checks do
not establish universal absence of jank or native Android visual fidelity.

Evidence: `output/startup-handoff-2026-11-11/`, including original source snapshots,
`final-77-focused-tests.log`, `final-analysis.log`, `stable-rail-analysis.log`,
native Patrol logs, `phone-motion-final.mp4`/`tablet-final.mp4` and their timing
JSON. `phone-stable-final-frames/inspection.json` audits the current phone preview;
`tablet-postfix-frames/inspection.json` audits the tablet. The final rail is below
the tablet capture's viewport, so its visible opening/loading appearance is
unchanged. `flixie-seamless-implemented.mp4` copies the current video-only phone
preview, recorded after debugger sync; `flixie-seamless-tablet.mp4` trims debugger
setup. Review aliases retain original filenames; current frame times are mapped
in `phone-stable-final-frames/review-aliases.json` and the tablet equivalent.
Earlier phone recordings precede the reserved rail and are not final Home-loading
visuals. Stale cached-layer screenshots and `patrol-current.png` (simulator home
screen) are also excluded.

Independent final finish review: **ship** for the two scored fixes (reserved
rail continuity and architecture documentation), with no new visible regression.
This is not a frame-rate or universal no-jank certification.

The original resource interruption was resolved after the user freed resources;
QA devices were then used sequentially. No production fixtures, release or
deployment were performed. The existing local fixture iPhone app was rebuilt (41.1-second Xcode build),
refreshed and visually confirmed at Home with Casey’s local diary/watchlist.
`development-refresh.log` records the initial native rebuild;
`development-final-refresh.log` and `development-final-home.png` retain the final
UI refresh. The
optional local `/foreground` endpoint still logs a Prisma P2010/500 also present
in earlier backend logs; it does not prevent Home loading and was not changed
for this UI work.

## App Store and Google Play review build 164 — 8 November 2026

Build 164 retains the verified TestFlight 163 feature set and adds the three-plan
Home carousel to signed-in portrait iPads. Eighteen focused Home/carousel,
navigation, responsiveness and locale checks pass; two store-fixture checks pass.
Scoped analysis reports no issues. The three critical Android native journeys
pass with zero failures or skips: retained Pick/navigation, multi-friend undated
planning/attendance, and early rating/logging with linked review plus save retry.
The signed iOS IPA passes entitlement validation; the Android AAB passes ZIP,
manifest and signature checks and matches the previously released upload key.

Thirty-two fresh native store captures cover en-GB/en-US on dedicated iPhone and
iPad simulators. Fictional accounts use their own avatar badges. Readiness checks
require decoded artwork, the requested locale, no runtime errors and no unexpected
API requests; all pass. The current Pick tab, unified Plan screen and review
option are visible. Approved Manrope/Pip framing is preserved and both complete
contact sheets were inspected. Capture binaries now compile an explicit region
per locale; runtime environment injection did not switch the iOS Dart locale.
The US assets were compiled with Flutter assemble and packaged into the identical
native simulator host, then recaptured and validated normally.

All 955 application/native source inputs match between the signed candidates.
Two screenshot-only tools changed after iOS signing; final and pre-signing hashes
are retained separately. Android post-signing differences are local build
properties and three fixture helpers; application/native inputs are unchanged.
Four newer unrelated auth/guest/Social runtime edits in the working tree remain
outside this release. Evidence, portable source, symbols, logs and store receipts:
`build/releases/ios/2.0.10-164/` and `build/releases/android/2.0.10-164/`.
Apple subsequently confirms WAITING_FOR_REVIEW with the exact build and 32
checksum-matched screenshots; Google accepted the normal-review commit and a
fresh API read confirms production 164. No full regression, golden regeneration
or production fixture writes.

## Watch Plan change and approval notifications — 8 November 2026

Focused client verification: `flutter test test/notification_delivery_matrix_test.dart test/notification_inbox_test.dart test/notification_deep_link_test.dart` — 87 passed. Seven new payload cases cover unified invitations, proposal, approval, keeping current details, first confirmation, rescheduling and cancellation. Each refreshes plans, displays a foreground banner and opens the exact `/plans/:id` destination. All six relevant notification runtime files match the retained source hashes from TestFlight 2.0.10 (162); no app runtime change or new binary is required.

Backend regression executes the actual unified service, transition policy and shared push transport, replacing only Prisma/Firebase boundaries. It covers venue/date/date-time/flexible proposals through approval and confirmation; pending/declined/blocked/departed audiences; preserving unanswered proposals; creation/reply deduplication; commit-before-push; and delivery failure isolation. Production build/type checking and 960 backend cases passed. GitHub deployment 42497417929 succeeded for commit 2763b5b98dccd27825fe20b126c45b324856c7b3; health/authentication checks passed. Main promotion remains pending explicit approval after automatic review rejected the default-branch push. Evidence: `build/releases/backend/2026-11-08-watch-plan-update-notifications/`. Firebase is mocked in tests; physical-device/APNs receipt remains for the tester after rollout, without sending synthetic production notifications.


## Watch Plan invitation sender — 8 November 2026

TestFlight 162 showed “Someone invited you” because unified-plan inbox rows
were missing the derived `senderUser`. Backend actor enrichment now resolves
canonical `data.senderId` for `MOVIE_WATCH_REQUEST` / `WATCH_PLAN` rows with a
`simplePlanId`, using the existing public profile selector and each user's badges.
Existing invitations are repaired at read time without changing stored rows.

All 942 backend release cases, build/type checking and 30 focused Flutter checks
pass. The backend regression first reproduced the missing lookup, then covered
existing invitations, actual responders, log prompts, deduplicated profile reads,
deleted users and malformed/unrelated metadata. Client checks cover the exact
“dougasaur invited you to a watch plan” headline, avatar/badge mapping and refresh
of a cached notification whose ID and timestamp have not changed.

Client commands: `flutter test test/notification_inbox_test.dart
test/notification_profile_badges_test.dart` (21 cases), and `flutter test
test/features/profile/notifications/controller_test.dart` (nine cases). App changes
for this fix are tests only; no development-app refresh or new binary is required.
No full app regression, golden regeneration, production fixture or real-account
notification test. Exact patch, before/after logs and deployment receipts:
`build/releases/backend/2026-11-08-watch-plan-sender/`.

## Guest Home authentication transition — 8 November 2026

The moving text logo is retained, as the user clarified. Guest Home and the auth
header now share the visible 24→30px wordmark. Inactive retained branches cannot
supply their 64px You logo. The flight follows a direct path and interpolates its
text size inside fitted bounds, avoiding clipped/wrapping glyphs during resizing.
Native page timings and interactive swipe behavior remain unchanged; reduced
motion skips the shared movement. This supersedes the initial static-logo fix.

38 focused checks pass across `guest_auth_transition_test.dart`,
`cinema_auth_navigation_test.dart`, `login_layout_test.dart`,
`social_auth_layout_test.dart` and `guest_home_header_test.dart`. The new
production-router regression visits You then Home and opens both forms on
portrait/landscape iPad and iPhone, with and without reduced motion. It checks
visible-logo geometry and size throughout both directions, plus a cancelled
swipe retaining the draft/header. Existing checks cover completed back swipes,
enlarged-text layouts and saved guest intent. Scoped Dart MCP analysis is clean.

Native iPad/iPhone debug fixture hosts were refreshed from the corrected Dart
source using hot restart/reload and visually checked. HTTP/auth state is isolated
from real accounts. Current evidence is in
`output/auth-transition-2026-11-08/moving-logo/`; earlier captures in its parent
folder document the superseded static-logo implementation. No full regression
suite, golden regeneration or release build was performed.

## Complete release correction 162 — 7 November 2026

409 focused checks and the seven-surface real-font render check passed. Both
native iOS journeys passed with zero failures/skips: actual Pick tab navigation
through Search/Social/Plans/detail/background/reset, and the new multi-friend
plan with own undated attendance/rating. The retained native receipt is
`build/releases/ios/2.0.10-162/native-tests.xcresult`. Phone/iPad captures were
inspected; large-text and landscape coverage comes from widget checks/renders.
Whole analysis has no errors/warnings and 20 infos. All current 830 lib runtime
files and 60 native Runner/widget inputs match the frozen snapshot, preventing
the scope omission reported in 161. Exact evidence: `scope-check.json` and
`release-readiness.md` in that release directory. No full regression or golden
regeneration; no production fixtures or live-account push test.

## Watch Plans release 161 — 7 November 2026

Frozen TestFlight 160 plus scoped Watch Plans changes passed 55 focused checks and
nine dedicated iOS Patrol journeys (zero failures/skips). This includes the migrated
composer journeys and eight responsive layouts at 2x text, save retries, film
selection, personal borders, attendance, account-switch disposal and late saves.
Broader analysis found old composer fixtures still using the retired wrapper API;
they now exercise the approved simplified controls. Analysis has no errors/warnings,
with 15 identical-baseline infos and five test-fixture style infos. Final native
receipt: `build/releases/ios/2.0.10-161/native-tests.xcresult`. Backend release
verification passed all 940 cases plus guarded real local HTTP/SQL scenarios.
Production backup/migrations/deployment and independent TestFlight availability
are confirmed; see `docs/fastlane.md` and the retained `release-readiness.md`.
No production fixtures, full app regression suite or golden regeneration.

## Unified Watch Plans and attendance — 7 November 2026

The simplified Film / People / Where / When composer and `/plans` hub/detail
use production widgets with fictional account/service fixtures. Focused command:

```sh
flutter test test/features/watch_plans/unified_watch_plans_test.dart \
  test/features/watch_plans/watch_plan_preview_test.dart \
  test/features/watch_plans/social_watch_plans_entry_test.dart \
  test/watch_plan_friends_loading_test.dart \
  test/app/router/pick_navigation_test.dart
```

The 31-case run passed in `design/watch-plans-2026-11-07/focused-tests.log`.
After the platform-specific schedule correction, the final 16-case unified-plan set
passed in `adaptive-tests.log`. These sets overlap; their counts are not additive.
They cover retained failed drafts, solo without a recipient/date, several
selected friends in one plan, existing groups, each person's badge border,
no final divider, flexible personal logging, explicit date-only/timed choices,
displayed-proposal consent, pending-invite edit guards, account changes,
reminder eligibility, preview/hub actions and retained Pick navigation.
Attendance coverage marks another person as unable to attend without changing
their RSVP or logging them. Android coverage asserts a Material calendar and
explicit numeric time in bounded bottom sheets; it is a widget regression, not
an Android device test. Responsive detail/action checks include 320px/doubled
text, a large phone, landscape/doubled text and tablet at 1.5 text scaling.
Scoped analysis is clean in `analysis.log`.

Run the dedicated native journey with:

```sh
scripts/test-patrol.sh -d <dedicated-simulator> -t patrol_test/unified_watch_plans_test.dart
```

The extended journey passed on Flixie Profile Patrol / iOS 27: one test, zero
failures and zero skips. Final receipt:
`build/ios_results_1794085501569.xcresult`; log:
`design/watch-plans-2026-11-07/patrol-attendance.log`. It creates one plan for
Jamie and Robin, inspects individual replies and an undated Log my watch action,
marks Jamie as unable to attend, and saves only the viewer's undated rating with
the attendance payload. The earlier multi-friend pass at
`build/ios_results_1794083609410.xcresult` is superseded by this extended run.
Its API/service boundaries are isolated fictional fixtures: it does not verify
backend prompt delivery or a complete native matrix of every audience/place/date.

Real-font native detail captures are
`design/watch-plans-2026-11-07/native-phone.png` and `native-ipad.png`.
These cover the iOS detail surface, not every composer/sheet state. No Android
native device was available. Development hot restart succeeded for the new
routes/cache initialization, and final hot reload succeeded. Both native detail
captures were rebuilt from the corrected source using `preview-build-final.log`,
then opened and validated: iPad at 21:09 and phone at 21:10 on 7 November.

The complementary backend verification is documented in
`../FlixieBE/docs/unified-watch-plans.md`: 14 focused policy/viewing/prompt/schedule
cases and type checking passed. The guarded real local HTTP/PostgreSQL journey
also passed, including solo/friend/multi-friend/group audiences, actor privacy,
stale replies, partial/all declines, independent idempotent personal logging,
automatic attendance exclusions and deduplication, concurrent same-film logs,
preserving another logger's non-attendance report, and a later rating through
the real Diary service using the exact linked viewing. An unrelated overall
film rating must not prompt another plan. The native fixture journey and the
real local HTTP/SQL journey provide different evidence; neither proves live
Firebase identity, OS notification delivery or production behavior.

Local database examples use the guarded, rerunnable
`../FlixieBE/scripts/seed-dev-unified-watch-plans.ts`: fictional Maya, Jamie,
Robin, Ellis and Film Club, with Alien, The Odyssey and Obsession, individual
avatar borders, overlapping friendships/group membership and mixed replies.
Only the two new additive migrations were applied to verified localhost;
unrelated migration-history differences were retained. No full regression suite,
production seed/migration, real-account message, deployment or store release
was performed for this feature.

## Account deletion navigation — 7 November 2026

`test/features/settings/delete_account_navigation_test.dart` exercises the
production AuthProvider/router with fictional Firebase and HTTP boundaries.
The pre-fix regression reproduced a deleted/signed-out account leaving Settings
visible in all four Android/iOS immediate/delayed-auth variants. The widget now
waits for confirmation/progress removal and explicitly replaces the originating
page with guest Home, preserving newer navigation.

The first native run found a Terms-entry race that also reproduced in a focused
widget regression: a stale `/terms-required` refresh after sign-out selected
`/auth/signup?entry=protected_route`. The router now sends signed-out Terms-gate
visits to Home. The public Terms document and deliberate signup links retain
their existing behavior. Native failures and the deterministic red log remain
in the evidence directory; no assertion was removed or weakened.

58 focused checks pass across deletion navigation, Terms deletion, Settings
logout, auth recovery and guest routing. Coverage includes password/password-free
confirmation, pending deletion blocking Back, no old Settings back stack, Terms
entry, cancellation, server failure, stale Terms refresh and late completion
after a signup link. Targeted analysis is clean; development hot reload
succeeded. Before/after logs and the runtime patches are in
`output/account-deletion-navigation-2026-11-07/`. The dedicated native entrypoint
is `patrol_test/settings_delete_account_test.dart`; all six cases pass on the
dedicated iPhone 17 Pro/iOS 27 simulator. Independently verified Xcode receipt
`build/ios_results_1794080406845.xcresult` has zero failures, skips and runtime
warnings; the summary and test tree are retained with the logs. Native checks
use the same fictional Auth/API boundaries, not live Firebase or backend
deletion. No full regression suite, real-account deletion, backend change or
new TestFlight build is part of this fix.

## Signup chooser heading and Explore button — 7 November 2026

Pip now sits beside the wrapping heading. The introduction explains building
taste and profile, and the shared full-width purple button says “I’ll explore
now”. The existing completion callback and four task/tick behaviors remain.
57 focused checks pass across purpose choices/progress, signup journeys,
router handoff and the offline render entrypoint. Responsive checks cover
small/large phones, tablet and landscape at normal and doubled text sizes;
all actions remain scroll-accessible. Targeted analysis is clean.

`tool/signup_purpose_layout_render_test.dart` renders the real signup page with
fictional account/API fixtures and bundled fonts/artwork. Captures and logs are
in `design/signup-purpose-2026-11-07/`; final phone and small-phone enlarged-text
renders were visually checked. These are widget renders, not native captures
or visual goldens. Development hot reload succeeded. No full regression suite,
real-account mutation or new TestFlight build was performed; this UI follow-up
is local and is not included in build 160.

## Pick navigation and Social Watch Plans — 7 November 2026

The approved destinations are Home / Search / Pick / Social / Profile, with
outline icons and an icon-only phone bar. Social's permanent next-plan preview
opens the featured direct/group plan or the independent full Plans hub. Search
opens with local history/guidance and no trending request. Home and feature
discovery select the retained Pick branch; explicit reset and account changes
are distinct from tab switches and movie-detail returns.

Focused verification: 216 unit/widget checks passed across the production-router
journey, preview selection/controller, Search history/query/modes/paging/privacy,
navigation and native-bar fallback, picker flows, consent/attribution, Home tablet
layout, plan back navigation and notification route matrices. Subsequent affected
sets passed after the real-font responsive fixes (18 including rendering), and
picker visibility-event checks (30); these overlap the 216 and are not additive.
The full `scripts/test-regression.sh` was not run.

Native iOS 27 journey on dedicated Flixie Profile Patrol
(`B49E1266-AB60-400F-B213-8AB3365CA331`) passed: 1 test, 0 failures and 0 skips.
Final receipt: `build/ios_results_1794067008452.xcresult`. This run exercises the
actual Swift bar with native accessibility taps: mood → pick → Search → Social
→ all Plans → featured plan → original pick → film details → background/resume
→ original pick → explicit reset. The production router uses fictional HTTP and
consent fixtures without real account writes. Assertions include no generation
on tab taps, no Search trending reads, preserved results and distinct picker
opens without retap duplication. Widget variants cover account/in-flight
isolation and consent-gated, controlled telemetry. Earlier successful receipts
`build/ios_results_1794066374379.xcresult` and
`build/ios_results_1794066805282.xcresult` are superseded by the final run.

`tool/navigation_preview_render_test.dart` renders current Flutter widgets with
Manrope and Material icons in `design/navigation-2026-11-07/`: phone,
320px/doubled text, landscape/doubled text, tablet, light theme, Search and Pick.
These are widget renders, not native captures. Real-font checking caught a
small-phone overflow; the responsive audience strip and bounded plan preview
fixed it. Final renders have no layout exceptions. Full preview text remains
scroll-accessible and See all remains available at enlarged sizes. Tablet's
companion retains people shortcuts without repeating the plan cards.

Native iPhone and iPad captures are `design/navigation-2026-11-07/native-phone.png`
and `native-ipad.png`, using the fresh, rebuilt debug fixture app. No development
app was connected at task start. The later Dart MCP hot-reload attempt returned
“No active debug session”; refresh evidence is the fresh native build/launch,
not a successful hot reload. Final focused CLI analysis is clean, including the
explicitly isolated fixture-only preferences used by Patrol and offline renders.

Re-run the native journey with `scripts/test-patrol.sh -d <dedicated-simulator>
-t patrol_test/pick_navigation_test.dart`. The debug target
`flutter run -t tool/preview_pick_navigation.dart -d <dedicated-simulator>` starts
on Social using the same fictional production-router fixture. It is a focused
navigation preview, not a live API or full-account test. Existing guarded local
database fixtures remain in the backend's `scripts/seed-dev-pick-journey.ts`,
`scripts/seed-dev-picker-groups.ts`, `scripts/seed-dev-watch-plan-dates.ts` and
`scripts/seed-dev-movie-opinions.ts`; no new data shape or seed write is needed.
No backend deployment, production migration, store build or upload was performed.

## Signup purpose completion — 7 November 2026

The purpose chooser includes optional avatar selection and independent circled
ticks after at least one confirmed Watchlist/Favourite/watch save or a saved
avatar. Completed choices remain usable. Progress uses successful journey
mutations plus active account records, excludes removed records, follows avatar
undo and does not carry into a different account. The existing shared avatar
editor retains its root navigator, safe area, bounded scrolling, saved-selection
error handling and user badge preview.

63 focused checks pass across `features/authentication/{signup_purpose_choices,
signup_purpose_progress,signup_journey,cinema_auth_navigation}_test.dart` and
`app/router/{signup_handoff,bookmark_signup}_test.dart`. Includes cancel/failure/
retry/undo, cancelled later log drafts, independent favourite/watchlist saves,
film/show snapshots, small/large phone, tablet/landscape and doubled text. Targeted
analysis is clean. Fictional fixtures require no real-account/database writes.
`patrol_test/signup_purpose_progress_test.dart` adds the combined native journey
and exports initial/completed captures to the dedicated test app's temp directory.
Native verification passed on dedicated Flixie Profile Patrol, iPhone 17 Pro /
iOS 27 (1/1, zero failures/skips); independently read Xcode receipt:
`build/ios_results_1794067359013.xcresult`. Captures copied to
`output/signup-purpose-2026-11-07/` and inspected for the four rows and ticks.
These are native-run widget captures: the first precedes Pip image decoding;
the completed state is scrolled and includes the save toast. Avatar media uses
the existing initials fallback to keep the fixture offline. Current font/spacing,
action wiring and completion behavior are covered; these are not visual goldens,
production Firebase tests or hardware frame-time measurements. No development
session was connected for hot reload; the dedicated test app rebuilt the source.
No full regression suite or production release is part of this change.

Same-day TestFlight delivery: the user explicitly requested these signup changes.
Frozen build **2.0.10 (159)** contains exactly the three signup runtime changes
above verified 158, excluding newer navigation/search/social work. Its 63 focused
checks and native journey passed again from the frozen source; Xcode receipt is
retained in `build/releases/ios/2.0.10-159/native-tests.xcresult`. All 2,311 source
inputs stayed unchanged through signing. Apple independently confirms VALID /
IN_BETA_TESTING, COMPLETE upload and exact tester notes (`apple-final.json`).
Internal distribution completed at 16:34:57 London. This supersedes local-only
delivery status for this feature; full app performance coverage remains partial.

Same-day continuation fixes after build 159: the retired six-step wizard and
unused supporting code are removed; unfinished cold starts recover the current
chooser. Saved watches/reviews use **Back to setup** and retain the chooser's
ticks and optional avatar. Only explicit Explore finishes optional setup.
107 focused checks passed across router resume/handoff/invite/shared links,
signup journeys/progress/layout, retained service/alert/catalogue APIs,
favourites persistence and private-taste recommendation retrieval. Both native
continuations passed (2/2, zero failures/skips), independently verified in
`build/ios_results_1794073373165.xcresult`. Logs, summary and inspected captures:
`output/signup-flow-cleanup-2026-11-07/`. Targeted analysis is clean; analysis of
`lib test patrol_test` has no errors/warnings and 15 existing unrelated infos.
The dedicated simulator rebuilt the current source; no development session was
connected for hot reload. Fictional fixtures verify cold auth/router recreation,
not OS process death or live Firebase restoration. No full suite, real-account
mutation or new release was performed; these fixes are not in TestFlight 159.

## Settings logout continuation — 7 November 2026

User reported that logout in TestFlight closes its confirmation sheet but leaves
Settings visible until Back. Normal production-router checks did not reproduce
the exact phone symptom. A controlled delayed completion did reproduce an old
logout overwriting a subsequently opened signup link. The sheet now ignores
removed routes, awaits its root dismissal before final Home navigation and
preserves a changed destination.

41 focused checks pass across `test/features/settings/logout_navigation_test.dart`,
`test/logout_sheet_test.dart` and `test/auth_recovery_test.dart`. These use the
real AuthProvider/router with fictional Auth/API boundaries, cover Android/iOS,
immediate/deferred and post-completion auth events, cancellation/failure and
responsive sheets. The new regression awaits the real logout Future rather
than allowing a pending native fixture to time out unnoticed. The red
signup-link case is retained in the release evidence.

Frozen build-160 verification passes 246 focused checks and all six dedicated
iPhone journeys: four logout cases plus signup cold recovery and the
watch → chooser → avatar/ticks journey. These counts overlap the local checks;
they are not additive. The independently verified Xcode receipt has zero
failures/skips/runtime warnings and is retained in
`build/releases/ios/2.0.10-160/native-tests.xcresult`. The development app hot reload
succeeded. No full regression suite or real-account native test was performed.
Retest the original symptom on the physical phone after installing the release.

TestFlight delivery completed at 19:08:31 London: **2.0.10 (160), VALID /
IN_BETA_TESTING**. Apple independently confirms the exact tester notes and a
COMPLETE receipt without errors/warnings. All 2,273 frozen inputs stayed
unchanged through signing; app/widget versions, signatures, production
entitlements and App Group pass. Release record:
`build/releases/ios/2.0.10-160/release-readiness.md`. This supersedes the earlier
local-only delivery status for the signup and unreferenced-widget follow-ups.

## Unreferenced widget cleanup — 7 November 2026

Removed the user-approved first batch of twenty unreferenced widgets (2,970
lines). Audit hashes and all surviving import/public-symbol references were
rechecked before deletion. All 802 runtime-reachable files and all 1,566
surviving Dart files are byte-identical; existing tests and preview tooling
remain intact, including the thirteen candidates needing coverage migration.
Exact removed working copies, source hashes and logs are retained in
`output/unused-code-cleanup-2026-11-07/`.

The same 105 focused checks passed before and after removal:

```sh
flutter test \
  test/features/home/recommendations_loading_card_test.dart \
  test/home_watch_plan_card_test.dart \
  test/features/movies/movie_friends_section_test.dart \
  test/features/movies/movie_watch_providers_section_test.dart \
  test/profile_favourites_library_test.dart \
  test/features/profile/profile_screen_test.dart \
  test/features/profile/friend_profile_screen_test.dart \
  test/notification_inbox_navigation_test.dart \
  test/features/authentication/signup_purpose_progress_test.dart \
  test/features/social/group_detail/page_test.dart \
  test/features/watch_plans/group_watch_plan_screen_test.dart \
  test/features/watch_plans/friend_plan_saved_actions_test.dart
```

`dart analyze lib test patrol_test tool` reports no errors; its nine warnings
are pre-existing preview-tool unused imports/names and test-only API usage.
Twenty-two informational findings remain. Those files are unchanged by this
batch. Connected **Flixie Screenshots iPhone Current** app hot reload succeeded,
with no runtime errors before or after. These checks do not measure a runtime
performance gain. No full regression suite, Patrol reinstall or release was
performed for this deletion-only batch.

## Watch soon — 7 November 2026

User approved the Watchlist priority section and small Home reminder. Local
implementation adds a private film-only priority with no date, companion, plan or
push. One-tap actions exist on saved film rows/details; Watchlist shows three
priorities initially with expansion and Home shows the newest. Both reuse the
existing full watch-log flows. Successful new watches and watchlist removal clear
the actor's priority; priority-only removal retains the saved film.

Verification: 62 focused Flutter checks pass across the new controller/widget/API
journey, current-widget visual render check, existing row/screen/action-flow,
Home tablet and movie detail loading tests. Includes stale reads, account changes,
failed writes, repeated taps, 320px/large phone/tablet/landscape and 2× text.
47 focused backend checks pass across the new actor-bound API/atomic cleanup,
solo/companion/direct/group watch completion, cinema, retry and existing user
controller/viewing-identity cases. TypeScript checking and targeted Flutter
analysis pass with no issues; whitespace checks pass. These counts include unique
checks across focused invocations, not a full regression-suite run.

Both native iPhone 17 Pro / iOS 27 simulator journeys pass with no failures or
skips: Watchlist save → Home reminder → remove priority → saved film retained,
and the existing 400-title watchlist paging journey. Final independently verified
receipt: `build/ios_results_1794052651989.xcresult`. The first invocation's CLI
summary did not enumerate successful cases; its actual Xcode receipt also shows
both passed (`build/ios_results_1794052208004.xcresult`). The final run confirms the
latest runtime changes. Fixtures are fictional and do not verify production
Firebase or real-account access. Existing full log journeys remain unchanged;
backend completion tests verify priority clearing while preserving their fields.

Both additive migrations were applied/recorded only on guarded localhost; its
unrelated restored migration-history drift was preserved. The rerunnable
`../FlixieBE/scripts/seed-dev-watch-soon.ts` supplies fictional dev_watch_soon
Alien/The Odyssey priorities and saved Spider-Man examples without production
writes. `scripts/test-watch-soon-local.ts` in the backend passes against the real
local database, including shared completion cleanup and backdated logging, then
restores the fixture's original state. This script uses an isolated local API
harness, not authentication bypass code in the running app/server. It does not
create a Firebase login.

Offline interactive Flutter Widget Previewer entries:
`lib/features/watchlist/presentation/widgets/watch_soon_previews.dart`.
Six rendered widget previews inspected under `design/watch-soon-2026-11-07/`
(phone, Home, tablet, landscape, large text and light mode); these are current
widgets rather than full-app native screenshots. No production migration,
backend deployment, store build, full regression run or real account mutation.

## Release 119 rollout — 16 October 2026

User authorised a new TestFlight build and website publication after the release
118 journey checks. TestFlight 2.0.4 (119) includes the game exit after signup,
shared-watch Home continuation cleanup and saved-viewing editor guard. Signed
app/widget versions, production capabilities and source integrity validated.
Production lib analysis, release guard and 19 Fastlane tests (106 assertions)
passed, alongside the focused/native evidence below. Apple accepted upload at
20:40 London and completed processing/notes at 20:44. Independent API confirms
VALID / IN_BETA_TESTING (`3bd692eb-fb6c-4379-b567-35f478b0fc37`).
Evidence: `build/releases/ios/2.0.4-119/`.

Website commit `fe7ccf95c37cf20eda2e4ced03044cfd06871579` deployed successfully
through https://github.com/lauradouglas/flixie-corp/actions/runs/38955118894.
Production browser verification confirms watch-invite landing content, exact
app-link token and phone layout without horizontal overflow. No App Store review,
Android rollout or backend deployment was performed. Earlier local/pending
statements describe the pre-rollout state and are superseded here.

## Release 118 guest and shared-watch verification — 16 October 2026

User requested testing both journeys and fixing reproduced issues. The paired
physical iPhone reports Flixie 2.0.4 (118). Live guest arcade entry, server-issued
Popcorn Catch play (130 points), cancellation and reopening of the account prompt
were exercised on that installed build. User completed authentication with
disposable gamer account. The same 130-point
run returned with Post still available; explicit posting succeeded and the live
leaderboard displayed gamer (you), 130, Round 1.

The 118 source manifest has 881 entries. Guest-game sources matched before the exit fix below; nine
shared-watch files have changed since the signed build. Therefore native Patrol
shared-watch results below cover the current working tree, not the immutable IPA.
Four native tests passed on dedicated Flixie Review Patrol (iOS 27.0): multi-select
companions, third participant logging exactly their own watch, creating/copying an
external invite, and an invited member rating/saving before optional onboarding.
Evidence: `build/ios_results_1792176747152.xcresult`.

Twenty focused guest/multi-companion/external-invite tests passed. Extended the
phone/tablet guest UI test beyond the simulated signup boundary to restore the
finished score, assert signup itself makes no claim/publication, explicitly post
once and verify pending score cleanup. Both extended cases pass, and targeted
analysis is clean. The original native continuation passed
(`build/ios_results_1792177067069.xcresult`). Added
`patrol_test/guest_score_continuation_test.dart` for the
same native journey. A subsequent physical-device finding exposed a missing
exit after signup: the game is the root route, so the header hid Close. Extended
phone/tablet regressions fail against the old code. The fix always shows Close,
popping an existing route or routing Home when no route can pop. Six guest/game
UI checks plus a separate pushed-route return check pass. First fixed native run failed before signup because its fixed pump count did
not wait for the native round to finish
(`build/ios_results_1792177363738.xcresult`). The native test now waits for
a finished round and resumes the existing frame-hitch pause state. Fixed native
continuation including Close returning Home passed on rerun
(`build/ios_results_1792177651823.xcresult`); build 118 itself remains unchanged. Authentication/API fixtures
use fictional accounts and cannot establish real Firebase or production write
behaviour. The exit defect is fixed locally and requires a new release build.

Live shared-watch owner flow also passed on installed 118 with disposable gamer:
Alien saved with fictional external companion Sophie; the post-save invite sheet
appeared and Copy confirmed Invite copied. Live second-account claim/logging also passed; see website section below. No messages or invites were sent to real members.

## Android Firebase session persistence

Android explicitly uses `firebase-auth:24.0.1`: FlutterFire 5.x otherwise resolves
23.2.1, which Firebase flags for a persistent-storage regression. This correction
is Android-only; it does not change Firebase projects or bypass authentication.
See [Firebase's Auth 23.2.1 warning](https://firebase.google.com/support/release-notes/android#auth_v23-2-1).

The native `AuthSessionPersistenceTest` uses a named demo Firebase app and the
local Auth emulator. It signs in anonymously, restores the same user across two
separate killed processes (including token refresh), then checks explicit logout
across another restart. It never uses production identities. This exercises the
shared native persistence layer, not live Google/Apple provider flows or a
Play-signed installation on an affected physical device.

Start the Auth emulator with Java 21:

```sh
firebase emulators:start --only auth --project demo-flixie-session --config scripts/auth-session-emulators.json
```

Boot **Flixie_Patrol** with hardware graphics (`-gpu host`), then build and run:

```sh
cd android
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest -PflixieWidgetTestRunner=androidx.test.runner.AndroidJUnitRunner
cd ..
bash scripts/test-android-auth-session.sh emulator-5554
```

The script reinstalls only on the guarded dedicated AVD. It invokes the native
runner directly because Orchestrator clears app data between tests, which would
invalidate a persistence test. Existing Patrol journeys keep their normal runner.
App-level checks: `flutter test test/auth_recovery_test.dart test/core/auth/auth_session_recovery_test.dart`.

11 October 2026 verification: all 34 app-level checks passed. Gradle's release
dependency report confirms Auth 24.0.1 replaces 23.2.1, and both debug APKs
compiled successfully. Native execution remains unverified: the dedicated AVD
stalled during installation, then during instrumentation even after a cold boot
with hardware graphics and ADB recovery. Do not count those attempts as passes.
The user's report concerns Play Store installs and all login providers; validate
an updated Play-signed build on the affected phone before declaring it resolved.

Flixie uses two layers:

- Flutter unit, widget and golden tests: models, state, API contracts, forms,
  search, watchlists, watch plans, chat, themes and responsive layout.
- Patrol native tests: real Flutter components running inside the installed app
  on iOS/Android, with native automation and isolated auth/API fixtures.

Patrol setup follows https://patrol.leancode.co/documentation.
Pinned versions: Flutter 3.44.0, Patrol 4.10.0, patrol_cli 4.8.0.

## Local commands

Install dependencies and the runner:

```sh
flutter pub get
dart pub global activate patrol_cli 4.8.0
```

Run the full local Flutter check for a PR, a merge or an explicit request.

```sh
scripts/test-regression.sh
```

Device check (use a dedicated simulator/emulator, never your regular development
installation: Patrol uninstalls the app):

```sh
scripts/test-patrol.sh -d <device-id>
scripts/test-patrol.sh -d <device-id> -t patrol_test/favourites_test.dart
```

The local iOS test simulator created during setup is named **Flixie Patrol**.
The script disables Patrol CLI analytics and applies a simulator-only host
architecture setting for Flutter 3.44. This does not alter release architectures.
Each run also supplies a unique build ID to prevent incremental native builds
from reusing an outdated Dart test bundle.

Android needs Android SDK/JDK 17 and a booted emulator; set ANDROID_HOME to your
SDK location. iOS needs Xcode, an installed simulator runtime and CocoaPods.

### Visual references on macOS 27.2

The seven text and icon screenshots for imports, activity replies, Watch Plan
cards and group recaps have a separate reviewed set in
`test/goldens/macos-27.2/`. These came from clean main at `ba68f68a` using
Flutter 3.44.0 on macOS 27.2.1. The corresponding PR renders matched that clean
checkout byte for byte. The original files in `test/goldens/` remain the
references for macOS 15 on GitHub and for every other host.

The comparator selects one file before comparing pixels. The rounding bounds,
dimension checks and alpha checks apply equally to both sets. A missing image
or mismatch fails the test. For intentional design changes, review both
renderings, including the large-text and tablet variants. Do not copy a failed
render into either set just to pass the suite.

## Watchlist reference cleanup

The feature ownership map is in [architecture](architecture.md). New controller,
action-flow and movie-search regressions live in `test/features/watchlist/`.
They use fictional Robin/Sam/Jules accounts and recognisable movie/show titles;
no live database or account is needed. Existing widget, API-batch and native
fixtures remain in their established locations.

```sh
flutter analyze lib/features/watchlist test/features/watchlist
flutter test test/features/watchlist test/watchlist_screen_states_test.dart \
  test/watchlist_recommendation_batch_test.dart test/watchlist_release_status_test.dart \
  test/watchlist_movie_row_test.dart test/tonight_filters_test.dart \
  test/watchlist_large_library_test.dart test/watchlist_widget_sync_test.dart \
  test/watchlist_navigation_button_test.dart test/appearance_test.dart
```

Use the dedicated-device command above with
`-t patrol_test/watchlist_paging_test.dart` for the 400-title scroll journey.
This covers the real widgets/controllers and serializers with isolated fixtures,
not live Firebase, production persistence or push delivery.

## Initial device coverage

- Large watchlist: 400 saved titles load providers/friends in 20-card pages,
  with additional pages requested while scrolling rather than all at once.
- Movie and show ranking: reorder, save API payload, confirmation toast, reopen
  with persisted order.
- Movie and show favourites at ten: replacement prompt, disabled submit before
  selection, cancellation preserves existing items, and confirmed replacement
  removes only the selected item without altering the other category.
- Failed ranking save: no false success or lost order, retry succeeds.
- Friend activity: navigating to a film dismisses its modal; returning from the
  native home screen preserves the destination.
- Favourite gallery: all ten entries are reachable at larger text size without
  layout exceptions.

The fixture app uses production components, themes, models and API serialization.
Native tests that start requests from frame callbacks use `useApiFixture` from
`test/support/api_fixture.dart`: those callbacks do not retain the zone used by
`http.runWithClient`. The helper restores normal networking in teardown.
Record requests inside the fixture callback and assert their methods, paths and
bodies from the test body. Calling `expect` inside a native frame's HTTP callback
can throw `OutsideTestException` before the request is recorded; a widget may
then handle that exception as a load failure, obscuring the fixture problem.
It does not start the full production bootstrap, Firebase login or a live backend.
These tests therefore do NOT prove that real login, push delivery, database
constraints, external providers, or live ranking persistence are healthy. Add a
separate staging-account suite for those; never run write tests against real users.
The earlier PostgreSQL locking error needs backend integration coverage, not
just a mocked mobile test.

## Pull requests

Run `scripts/test-regression.sh` locally before opening a PR or merging changes.
Record the revision, result and any failures in the PR. A passing run on the
same code covers both steps.

The GitHub regression workflow is manual-only to conserve Actions minutes.
Only dispatch it if the user specifically asks to run tests on GitHub. It
includes Flutter analysis and four test shards. The optional iOS simulator
job requires `run_patrol`. Android device checks run locally or on a device farm.

## Baseline cleanup during setup

The initial full Flutter run returned **616 passed / 12 failed**. Those failures
were investigated rather than skipped:

- Search expectations now exercise the actual 400 ms debounce and retain checks
  for cancelled submissions and stale responses.
- Watchlist refresh now opens the filter menu containing the control.
- Auth timeout asserts recovery state and a retained Firebase session.
- Three Watch Plan empty-message expectations use the current approved copy.
- Fixed a real list-update bug: unrelated edits no longer send `groupId: null`.
  Moving to PERSONAL still explicitly clears it; reassignment is also tested.
- Inspected the five golden differences: only the previously requested fallback
  avatar changes differed. Updated those specific baselines.

After cleanup, the full local gate passed: analysis clean and **630 Flutter tests passed**.
The native suite also passed on the dedicated iPhone 17 Pro / iOS 26.5 simulator:
**9 Patrol tests passed, 0 failed, 0 skipped** (19 September 2026).
No tests are excluded. The CI job fails on any failing assertion.

The large-watchlist follow-up passed a 635-test full run, 24 focused watchlist
checks, and the native 400-title paging test. The native fixture-client change
also passed its cross-zone test and existing API recovery tests. Search and
friends filters are checked against offscreen matches, not only the first page.

## Adding tests

Use stable keys/tooltips or visible labels, await meaningful UI state, and assert
persisted outcomes and error recovery. Avoid fixed sleeps, real user data, and
tests that only check that a screen exists. Keep fixture HTTP expectations strict.
For each bug, first write the failing user journey, then fix it and rerun the
smallest relevant suite. Add backend contract tests for database-only failures.

## GitHub runner parity

The project explicitly disables Flutter's automatic Swift Package Manager
migration in `pubspec.yaml`. RunnerUITests currently imports Patrol through
CocoaPods; clean runners must use the same integration as local builds. Migrate
both the app and native test target together before enabling SwiftPM.

Golden checks keep the committed reference images. The shared comparator allows
only sparse RGB rounding: at most 0.05% of pixels may differ, each RGB channel by
at most 2/255, with alpha and image dimensions unchanged. This covers the seven
reviewed failures from GitHub run 35461189419 (16–107 pixels, maximum channel
difference 2). A single larger colour difference, transparency change, resize,
or broader drift still fails and writes the usual comparison artifacts. Tests
exercise these rejection boundaries; do not increase tolerance to mask a new
visual change.


## Movie score privacy

Settings → Preferences → **Rate movies first** is off by default and saved per
account on the current device. It hides other users’ movie scores and public
averages until a confirmed personal rating exists. TV and the viewer’s own scores
remain visible. A failed eligibility load keeps unknown movie scores hidden and
provides a retry. Review prose, chat messages, recommendations and rating counts
are not censored.

`test/movie_rating_privacy_test.dart` covers persistence, account-switch races,
failed loads, immediate unlocks, chat movie/TV/ownership rules, and large text.
`patrol_test/movie_rating_privacy_test.dart` exercises the setting and a successful
rating save through the movie service on an isolated fixture account.


## First-time setup

Signup collects credentials, consent, required first and last names, and an avatar.
Both the form and backend reject missing or blank names. Country now lives with streaming
services in setup. Taste selection supports both media types and is optional;
selected titles become profile favourites in selection order, without adding
watches or ratings. Skipping adds no favourites. Account-scoped taste seeds
are stored on this device and can reorder server-eligible Home movie picks.
Explicit genre preferences and streaming services are saved to the account.

Setup offers library import, viewing preferences, real recommendations with
regional availability, watchlist actions, friend discovery and an optional tour.
Completion failures remain retryable. Notification permission is requested only
from an explicit contextual opt-in, not authentication.

`setup_flow_test.dart` covers country/provider saves, retry, movie/TV identity,
skipping, the search contract, watchlist addition and responsive layouts.
`patrol_test/setup_test.dart` exercises movie/TV picks and adding a show on a
fixture account. `notification_opt_in_test.dart` protects consent timing.

### Genre communities

Focused UI checks: `flutter test test/genre_communities_test.dart`.
Native join → review → leave journey (isolated fixtures):
`scripts/test-patrol.sh -d <dedicated-test-device> -t patrol_test/genre_communities_test.dart`.
The backend has a focused `src/routes/genreCommunities.test.ts` API test and a
local-only rollback verification script; see `../FlixieBE/docs/genre-communities.md`.
Verified 26 September 2026: genre join/read/leave passed on the dedicated
**Flixie Patrol** iOS simulator; focused genre widget tests and backend privacy,
pagination/aggregation integration checks passed. No golden baselines changed.

Anime extension: `test/genre_communities_test.dart` includes mixed movie/show IDs,
separate member averages and joining; seven widget tests pass. Backend Anime API
checks and rollback local integration cover exact keywords, joining/leaving,
private/nonmember exclusions, member scores and tied mixed-media pagination.
The dedicated Patrol community journey now runs for Horror and Anime series.
Anime verification completed: seven Flutter tests, clean focused analyzer, two
API tests, rollback database checks, 12 build-70 checks and both dedicated iOS
Patrol journeys pass. Production was not modified.

## Watch-plan native journeys

Run the focused suite on the dedicated simulator:

```sh
scripts/test-patrol.sh -d D4255A47-A9F1-4BFB-A770-557608119574 -t patrol_test/watch_plans_test.dart
```

`watch_plans_test.dart` exercises production creation sheets, the friend detail
screen, and the group V2 screen through the real API serializers. Its strict,
stateful `support/watch_plan_fixture.dart` uses fictional accounts and no live
network or database writes. Unexpected API paths fail the test.

The eleven journeys cover:

- Single-film invitation creation in date-only and timed modes, including a
  failed save, retry, and closing the sheet only after success.
- Exact calendar-date storage for date-only plans and exact local-to-UTC
  conversion for the chosen 19:30 time.
- Friend and group invitation responses with failed-save recovery.
- Date-only and timed schedule proposals, preserving the flag after native
  background/foreground transitions.
- Date-only agreement with a 9am-only reminder policy and all-day calendar data.
- Timed rescheduling: the original schedule remains until agreement, then the
  replacement survives a fresh detail load. Reminder and calendar data retain
  the exact agreed time.
- Multiple-film group picks followed by the creator's final-film selection,
  retaining the original options and other members' choices.
- The invited person adds Obsession to Alien/The Odyssey, existing films are
  filtered out of search results, their picks save without changing the creator's
  picks, and all three options survive a fresh detail load.
- A watch with a rating and review that still succeeds when secondary aggregate
  rating sync fails, without duplicate watch submissions on app resume.

These are native UI-to-API integration journeys, not live-server tests. They
validate reminder policy and calendar event data; they do not prove OS push
notification delivery, calendar permission handling, or PostgreSQL constraints.
The focused watch-plan model, lifecycle, calendar, reminder and backend service
regressions remain complementary checks. Patrol must not use production login
credentials or the everyday development simulator.

### Real local HTTP and PostgreSQL watch-plan journeys

From `../FlixieBE`, with the local database enabled and migrated:

```sh
npm run test:watch-plans:e2e:local
```

`scripts/test-watch-plans-e2e.ts` mounts the production Express routers on a
temporary loopback server and uses real authorization, services, transactions
and Prisma persistence. It refuses non-local database targets, creates fresh
fictional users and a private group, then removes their rows in `finally`.
Local metadata must include Alien, The Odyssey and Obsession.

It checks date-only creation/acceptance and fresh API state, exact timezone
conversion for timed plans (including older requests without the optional flag),
accepted and declined reschedules, agreed transitions between date-only and timed
plans, an invited person adding Obsession without
overwriting the creator's picks, creator-only final selection, outsiders and
identity spoofing, duplicate options, and invalid ratings before any diary write.
Direct and group ratings, notes and linked diary entries are read back from SQL;
repeated saves must retain one entry. A missed participant must have no diary
entry. Group date-only agreement, final completion and multiple-film creation,
member additions and creator selection are also checked.

Only Firebase identity verification and external chat transport are isolated.
Chat/Firestore delivery deliberately fails while real SQL writes and stored
notifications run, verifying that creation still reports success. This complements
the native fixture suite; neither suite verifies live Firebase authentication,
OS reminder delivery, calendar permissions or production deployment.

Verified locally on 4 October 2026: all 11 native journeys passed on Flixie
Patrol (iOS 26.5), and all six real HTTP/SQL journey groups passed. The final
native bundle was rerun without rebuilding after recovering a simulator launch
failure. Build-70 compatibility passed all 17 checks; focused error/policy tests
passed all 12, and Dart analysis plus backend/runner TypeScript checks passed.

### Four-member group Watch Plans

See [the complete scenario inventory](group-watch-plan-test-scenarios.md) for all
25 real HTTP/PostgreSQL scenarios, 13 shared native/widget journeys, run commands,
persistent four-member local fixtures, product fixes and verification boundaries.
The coverage includes partial declines and recipient filtering, date-only and timed
schedules, replacement proposals, individual votes, later film additions,
permissions, closed plans and idempotent independent watch logging.

### Foreground notification policy

`flutter test test/foreground_social_notice_test.dart test/foreground_watch_plan_notice_test.dart test/watch_plan_notice_preview_test.dart`

20 focused cases passed on 4 October 2026. Direct messages show a banner outside
their conversation; the open conversation stays quiet. Friend/group invitations
open the actionable inbox. Routine group chat, reactions, film votes and shortlist
additions remain quiet. Other Watch Plan lifecycle banners retain current-plan
navigation and delayed-event protection. Foreground FCM handling never falls back
to a system notification; background delivery remains unchanged. These tests cover
payload policy and real widgets, not live APNs/FCM delivery or Android scheduled
local-reminder presentation. Development app notification initialization was
hot-restarted after the change.

### Grouped community replies

Backend: `npm run test:community-replies:e2e:local` runs guarded local PostgreSQL
checks for 100 replies to a post and 100 to a discussion, in concurrent batches.
It verifies one inbox row per recipient/conversation, zero reply pushes, preserving
read state on immediate duplicate delivery, unread refresh on new replies, reopening
a dismissed digest, distinct conversations and preferences. Legacy individual reply
cards are closed on the next reply to that conversation. Fixtures are isolated and
cleaned up. Backend route/privacy and mention tests plus build-70 checks also pass.

Flutter: `flutter test test/notification_inbox_test.dart test/foreground_social_notice_test.dart test/notification_destination_test.dart`
verified 33 cases, including displaying the grouped discussion summary and no
community-reply banner. No production migration or deployment was performed.

## Focused notification suite

Run `scripts/test-notifications.sh` for notification delivery, banner, inbox,
permission-offer, reminder and routing regressions across the app and backend.
Use `scripts/test-notifications.sh --local-db` to also exercise isolated local
community-reply digests and friend/four-member group plan journeys. The detailed
scenario list and live-device verification boundaries are in
[notification-test-scenarios.md](notification-test-scenarios.md).

## Notification return navigation — 5 October 2026

Focused Flutter navigation checks: `flutter test test/notification_inbox_navigation_test.dart test/notification_navigation_matrix_test.dart test/notification_destination_exit_test.dart test/foreground_notification_navigation_test.dart test/chat_back_button_test.dart test/watch_plan_back_navigation_test.dart`. These exercise real inbox cards, the production foreground/tap handlers, actual destination loading/error states, preserved drafts, duplicate callbacks, and Home fallback.

Device checks: `scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/notification_navigation_test.dart`. Fictional fixtures cover banner → inbox → group invitation → Back → original draft, and cold community-post navigation → Home, both across native background/resume. They do not send a real APNs/FCM push or log into a production account.

Validation: 223 focused notification/navigation tests and 54 existing media/profile/community tests passed. The 38-case matrix also passed with modal and immediate-duplicate checks. The two dedicated Patrol journeys passed on both iOS and Android (four device cases, no skips). Final shared-navigation analysis is clean. The earlier repository-wide test failures are not resolved by these focused results.

## Movie Detail cleanup and baseline checks

Run the focused ownership/loading tests after changing Movie Detail sections:

```sh
flutter test test/features/movies/ test/movie_detail_loading_test.dart test/movie_detail_cache_test.dart test/movie_images_test.dart test/video_card_test.dart test/rewatch_log_sheet_test.dart
```

The 6 October extraction also passed the actual-screen notification destination
exit regressions. Request/concurrency budgets are covered by
`test/watchlist_large_library_test.dart`, and TV progressive loading by
`test/show_progressive_loading_test.dart`. See
[performance baselines](performance-baselines.md) for the frozen repository
snapshot, fixture observations and outstanding profile-device measurements.
Test wall-clock duration does not measure app performance.

Movie Detail's second extraction adds save-failure/retry, favourite membership,
late-viewer-save isolation and friend search/profile navigation checks. The focused
70-test set passed. Native favourites and social/navigation checks use the dedicated
Patrol simulator; `movie_detail_social_test.dart` checks the extracted friends sheet.

### Populated simulator runtime ledger

Startup/login/resume captures also use the native Firebase SDK against disposable
local Auth/Firestore emulators. From the backend checkout, in a separate terminal:

```sh
JAVA_HOME="$(/usr/libexec/java_home -v 21)" firebase emulators:start --only auth,firestore --project demo-flixie-review --config scripts/runtime-emulators.json
```

Keep the local PostgreSQL fixture API below running. Then, from this checkout:

```sh
python3 scripts/capture-lifecycle-baseline.py --device <dedicated-ios-simulator-id> --output docs/performance/<new-lifecycle-directory>
python3 scripts/capture-startup-baseline.py --device <dedicated-ios-simulator-id> --output docs/performance/<new-startup-directory>
```

Run these **sequentially**, with no other iOS builds in this checkout: each runner
temporarily replaces the native Firebase plist with a demo-only config during its
build/run and restores its exact original bytes in `finally`. It refuses to overwrite
concurrent plist edits. Original config contents are never exported. Both runners
seed only two fictional demo Auth identities, use localhost services and require a
dedicated simulator; they install/reinstall the app. The startup target is an
autonomous benchmark entrypoint and must never be distributed.

The lifecycle test measures fresh app/auth-root startup in one Patrol process,
real Login form submission and native home/openApp resumes. The original reference
records two profile reads on the first resume. The current regression asserts one
AuthProvider-owned profile read, reused by Home, and none on the next within the
production throttle. Manual refresh and action-triggered updates retain profile reads.
The startup runner separately terminates and launches fresh native processes and
Flutter engines, retaining the native Firebase session between launches. It measures
the host launch request to a completed Login/Home frame marker; polling/HTTP overhead
is included. Both use the actual FlixieApp/router/AuthProvider. App Check, FCM/APNs,
social-provider dialogs, production network latency and physical release performance
are outside the local fixture scope. Source snapshots, logs, raw samples and summaries
are saved only as successful baselines after complete captures.

Focused correctness checks:

```sh
flutter test test/auth_recovery_test.dart test/home_startup_recovery_test.dart test/auth_prefetch_overlap_test.dart
dart analyze patrol_test/runtime_lifecycle_baseline_test.dart tool/runtime_startup.dart lib/features/home/presentation/pages/home_screen.dart
```

Prepare the isolated database and start the fixture API in the backend checkout:

```sh
node scripts/prepare-runtime-database.cjs
node scripts/start-runtime-benchmark.cjs
```

These tools read only the **local** catalogue URL. They create the separately named
`flixie_runtime_fixture` database and copy catalogue data without account, rating,
review or group records. The seed refuses non-fixture accounts and is rerunnable.
Its 42 fictional users include 20/400-film libraries and privacy/spoiler cases.
The API binds to `127.0.0.1:3007`; Firebase identity verification is isolated in this
process, real routes/services/SQL run, and write routes are unavailable. Cached
provider availability is fictional; TMDB trending/detail transport reads the local
catalogue. External cast payloads are empty; catalogue image URLs remain present.
The real analytics controller runs with collection disabled for fixtures. This
harness does not start production background workers.

Capture from the Flutter checkout:

```sh
python3 scripts/capture-runtime-baseline.py --database --device <dedicated-ios-simulator-id> --output docs/performance/<new-dated-directory>
```

Patrol reinstalls the app. The benchmark exports each sample to the local collector
before simulator cleanup, records five selected-cache-reset/cached pairs for five
scenarios,
and produces a raw JSON ledger plus a summary. It does not enforce machine-dependent
speed gates. Run the backend harness type check with
`node node_modules/typescript/bin/tsc -p scripts/runtime-tsconfig.json`.

## Home loading ownership and subscription checks — 7 October 2026

Run the focused controllers and real-widget subscription/layout checks:

```sh
flutter test test/features/home/home_controller_test.dart test/features/home/home_watch_plans_controller_test.dart test/features/home/home_subscriptions_test.dart test/features/home/home_hero_card_test.dart
```

Controller checks cover late/account-switched responses, disposal, overlapping
refreshes, retained errors versus denied access, snapshot revalidation, independent
section loading and resume profile reuse. Subscription checks retain actual hero
Card identities across notification/profile/recommendation updates and verify
per-movie friend updates. Hero checks cover phone/tablet/landscape at text scales
1 and 2 with real action taps. The wider focused Home/auth/plan suite is listed in
[the cleanup record](performance/2026-10-07-home-cleanup.md); 79 checks passed.

Use the existing lifecycle capture runner for the same 20/400-library comparison.
Transport exceptions are recorded separately from HTTP status failures and missing
responses. Retain partial collectors and failed native logs; never report an
incomplete capture as a successful baseline or weaken the useful-title assertion.

## Reliable lifecycle capture transport

The isolated runtime API now keeps idle connections for 60 seconds, longer than
Dart's default idle pool lifetime. Restart an older fixture API process before
capturing; its manifest includes `transport.keep_alive_ms` and Node version.
`scripts/probe_runtime_transport.dart` issues 100 real manifest reads over five
bursts, with six-second idle gaps, and fails on any error. Run it before the native
capture so it does not interfere with measured windows.

Lifecycle captures reject missing/extra responses, HTTP failures and recorded
transport exceptions, retaining `native.json` and `transport-audit.json` for
investigation. A visible useful title alone is insufficient for a reliable baseline.
See [the reliability record](performance/2026-10-07-reliable-login.md) for evidence.

## TV Detail checks — 7 October 2026

```sh
flutter test test/show_progressive_loading_test.dart test/show_episode_progress_test.dart test/features/movies/show_detail_controller_test.dart test/features/movies/show_detail_action_flow_test.dart test/features/movies/show_detail_screen_test.dart
scripts/test-patrol.sh -d <dedicated-ios-simulator-id> -t patrol_test/show_detail_test.dart
```

The 45 focused checks cover progressive loading, independent retry, account and
refresh guards, disposal, rating metadata, episode progress, partial season saves,
Undo, spoiler visibility and future episodes. Real screen layout checks cover
small/large phones, tablet and landscape with text scales 1 and 2. The native
journey also checks Watchlist remains available when all ten favourite slots are
occupied. Its fictional Alien: Earth fixture uses mocked writes, released and
future episodes; it cannot alter real accounts. The runtime capture runner automatically uses the
demo configuration wrapper in `scripts/runtime_ios_fixture.py`, which restores
both native plist files afterwards. Evidence and benchmark boundaries are in
[the TV cleanup record](performance/2026-10-07-tv-detail-cleanup.md).

For a TV-only mounted runtime reference using the populated local PostgreSQL API:

```sh
python3 scripts/capture-runtime-baseline.py --database --scenario tv_detail --device <dedicated-ios-simulator-id> --output docs/performance/<new-tv-directory>
python3 -m unittest discover -s scripts/tests -p test_runtime_capture_scope.py
```

This requires exactly ten unique TV samples: five reset/cached pairs. Omitting
`--scenario` retains the existing 50-sample full ledger. The runner rejects
incomplete or unexpected scenario/cache/repetition sets. Transport exceptions
are captured separately from HTTP failures; the TV report retains the isolated
provider-refresh failure rather than treating it as a healthy service.

## Own Profile cleanup checks — 7 October 2026

```sh
flutter test test/features/profile/profile_controller_test.dart test/features/profile/profile_action_flow_test.dart test/features/profile/profile_screen_test.dart test/profile_lazy_stats_test.dart test/profile_tab_scroll_test.dart test/profile_favourites_library_test.dart test/profile_combined_activity_test.dart test/profile_stats_insights_test.dart test/profile_library_totals_test.dart test/favourite_editing_test.dart test/favourite_limits_test.dart test/profile_header_layout_test.dart test/ratings_sheet_test.dart test/profile_avatar_size_test.dart test/profile_avatar_test.dart
scripts/test-patrol.sh -d <dedicated-ios-simulator-id> -t patrol_test/profile_screen_test.dart -t patrol_test/profile_gallery_test.dart -t patrol_test/profile_library_totals_test.dart -t patrol_test/favourites_test.dart
python3 scripts/capture-runtime-baseline.py --database --scenario profile --device <dedicated-ios-simulator-id> --output docs/performance/<new-profile-directory>
```

The 52 focused checks cover own Profile's loading, account/disposal guards,
filters/paging, lazy/coalesced Stats, notification rebuild scope, Continue
Watching save/Undo/failure, gallery/ranking/totals wiring, avatar behavior and
ratings navigation. Whole-screen checks use 320×800, 390×850, 1024×800 and
844×390 at text scales 1 and 2. The native actual Profile journey additionally
opens all ten fictional favourite movies and returns between all three tabs.

`--scenario profile` is opt-in and requires ten unique samples; default captures
remain the original five screens / 50 samples. Profile measures a mounted page
with a preloaded fictional user, Library completion and Activity/Stats/Library/
cached-Stats switches. Raw `profile_tabs` retains elapsed time and reads for each
switch. The native capture asserts no eager reviews/wrapped reads and no reads
when returning to loaded Stats. It uses the existing populated local PostgreSQL
fixture with fictional 20-film account; this is separate from login/OS startup.
Use the demo native configuration wrapper for manually invoked native journeys;
the runtime capture runner applies/restores it automatically.

## Friend Profile cleanup checks — 7 October 2026

```sh
flutter test test/features/profile/friend_profile_controller_test.dart test/features/profile/friend_profile_action_flow_test.dart test/features/profile/friend_profile_screen_test.dart test/friend_profile_milestones_test.dart test/friend_rating_privacy_surfaces_test.dart test/list_profile_privacy_test.dart test/movie_rating_privacy_test.dart test/notification_destination_exit_test.dart
scripts/test-patrol.sh -d <dedicated-ios-simulator-id> -t patrol_test/friend_profile_test.dart
python3 scripts/capture-runtime-baseline.py --database --scenario friend_profile --device <dedicated-ios-simulator-id> --output docs/performance/<new-friend-profile-directory>
```

The 74 focused checks cover the controller's viewer/subject/disposal generations,
refresh/paging races, compatibility agreement and active favourites, no reads for
notification-only changes, unavailable profiles, retries, real friendship writes,
overlap/failure/stale confirmations and stale open comparison sheets. Actual
screen checks cover badge borders, preview/privacy and incoming Accept/Decline,
same-route subject changes, and all three tabs at four phone/tablet/landscape
sizes with text scales 1 and 2. A 40-row activity check protects lazy rendering
and verifies the last row is reachable without a duplicate fetch. Existing milestone, rating/list privacy and
notification Back/Home regressions remain part of this focused selection.

The native fixtures are fictional, use a mocked transport and cannot change real
accounts. They cover the actual Friend Profile ten-film gallery and tab returns,
and accepting an incoming request in preview mode. Use the temporary demo native
configuration wrapper described above when invoking them manually.

The new `friend_profile` runtime scenario is opt-in, with ten samples; default
captures remain 50. It mounts `runtime-fixture-2` (150-film library, 100 ratings,
ten reviews) as seen by fictional 20-film viewer `runtime-fixture-0` through the
real local PostgreSQL/API. Useful content means the fetched profile's totals,
not preloaded own Profile, app startup or login. Samples include five Overview
flings and Activity/Reviews/Overview/cached-Reviews visits; tab times and reads
are saved in `profile_tabs`. Returning to Reviews asserts zero new reads. Both
runs use the same scenario and native scroll navigation. See
[the cleanup record](performance/2026-10-07-friend-profile-cleanup.md) for results
and limitations.

## Account lifecycle runtime capture

With the existing isolated runtime PostgreSQL API on port 3007 and demo Firebase
Auth/Firestore emulators running, capture logout and the subsequent account's
login on the dedicated Patrol simulator:

```sh
python3 scripts/capture-lifecycle-baseline.py --scope accounts \
  --device D4255A47-A9F1-4BFB-A770-557608119574 \
  --output docs/performance/<new-account-capture-directory>
python3 -m unittest scripts/tests/test_lifecycle_transport_audit.py
```

This opt-in scope records 20 timings and 40 service-GC allocation observations.
It alternates the fictional 20/400-film accounts using production auth/session
logic and real native emulator email sign-in. Logout and target login are separate
legs; form entry and GC are outside timing. The reporter requires every condition,
clean HTTP accounting and advancing GC timestamps. The default scope still records
50 startup/login/resume samples. Push registration is disabled; production push
token cleanup latency cannot be inferred from this demo project.

For the separate auth retaining-path investigation, add `--retaining-paths` to
`--scope accounts`. It records 60 service-GC observations, including one after
each per-cycle async function returns and an account-free text-input replacement
control. Retaining paths contain class/reference labels only. Paths are collected
with a 1,000-element limit and must be complete; `getInstances` counts are recorded
separately because additional allocations/collection can occur after the allocation
profile. The control asserts zero surviving `_LifecycleAuth` instances after the
neutral field is removed. It changes the diagnostic environment outside timed
windows, so its timings must not be presented as an app performance improvement.


## Auth account-cache ownership

Focused owner and facade regression checks:

```sh
flutter analyze lib/core/auth/auth_account_cache.dart lib/core/auth/auth_provider.dart \
  test/core/auth/auth_account_cache_test.dart test/auth_recovery_test.dart
flutter test test/core/auth/auth_account_cache_test.dart test/auth_recovery_test.dart \
  test/auth_prefetch_overlap_test.dart test/notification_account_identity_test.dart \
  test/notification_inbox_test.dart test/notification_visibility_test.dart
flutter test test/watchlist_screen_states_test.dart \
  test/watchlist_recommendation_batch_test.dart test/activity_tabs_test.dart
```

The existing lifecycle capture command measures startup/login/resume. Use its
`--scope accounts --retaining-paths` option for logout, subsequent account login
and memory controls. Existing isolated local fixtures remain sufficient: this
ownership extraction adds no feature or database mutation.


## Session recovery ownership checks

Focused virtual-time checks cover shared profile/resume work, forced Retry versus
throttle, capped retries, background cancellation, token revision ordering,
expired sessions, timeouts and account/disposal guards. The facade cases protect
startup restoration and the activity marker consumed by Home.

```sh
flutter test test/core/auth/auth_session_recovery_test.dart test/auth_recovery_test.dart \
  test/home_startup_recovery_test.dart test/auth_prefetch_overlap_test.dart
flutter analyze lib/core/auth/auth_session_recovery.dart lib/core/auth/auth_provider.dart \
  test/core/auth/auth_session_recovery_test.dart test/auth_recovery_test.dart
```

Use the existing populated lifecycle runner for startup/login/resume, and its
`--scope accounts --retaining-paths` mode for logout/switch/disposal controls.
Source fingerprints include the recovery owner. Allocation counters for the owner
are observations, not a separate live-instance or retaining-path diagnosis.
See [the recovery record](performance/2026-10-07-session-recovery.md) for matched
references, results and validation limitations.


## Person Detail cleanup checks

```sh
flutter test test/features/movies/person_detail_controller_test.dart \
  test/features/movies/person_filmography_selection_test.dart \
  test/features/movies/person_detail_screen_test.dart test/person_image_test.dart
flutter test test/notification_destination_exit_test.dart --plain-name 'person actual screen'
scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/person_detail_test.dart
python3 -m unittest scripts.tests.test_runtime_capture_scope
python3 scripts/capture-runtime-baseline.py --database --scenario person_detail \
  --device <dedicated-device> --output docs/performance/<fresh-person-capture>
```

Controller tests cover invalid IDs, retries, image fallback, late responses,
disposal, duplicate favourite taps and account changes. Widget checks cover
favourite outcomes, all-year reset, search/media filters, sheet navigation,
account guards, photos and narrow/large/landscape layouts at up to 2× text.
Patrol uses strict fictional fixtures for favourite writes; it never saves to a
real account. The populated capture uses the guarded local PostgreSQL/API runtime
fixture: Casey Runtime (`990000001`), 120 catalogue movie credits, one TV credit,
overlapped crew jobs and three catalogue poster substitutes for photos. It adds
full-credit browsing, Alien search and TV filter stages with per-stage request
counts. Person Detail is opt-in; the default 50-sample capture remains unchanged.
See [the cleanup record](performance/2026-10-08-person-detail-cleanup.md) for
recorded results and the distinction between debug observations and release gains.


## Controlled Person Detail memory investigation

Use the isolated populated runtime API on localhost:3007 and a dedicated simulator
whose name contains Patrol or Memory. The runner reinstalls that simulator's app.

```sh
python3 scripts/capture-person-memory.py --device <dedicated-device> \
  --order no_images_first --output docs/performance/<fresh-person-memory-1>
python3 scripts/capture-person-memory.py --device <dedicated-device> \
  --order images_first --output docs/performance/<fresh-person-memory-2>
python3 -m unittest scripts.tests.test_person_memory_capture
```

Both archived and current screens run in the same native debug binary, with
controlled locally cached images and an image-free condition. Each fresh process
records 20 visits and 100 GC checkpoints; the second reverses condition order.
Allocation census counters, direct instance counts and retaining paths are
separate observations. A neutral text field replaces the framework's last-input
reference before the final checkpoints. No production writes are made. The
runner audits request/response accounting, GC timestamps, image controls and
unchanged source, and restores temporary native demo configuration. See
[the investigation record](performance/2026-10-08-person-memory.md) for results
and limits; this is not a release/physical-device benchmark.


## Controlled Group Watch Plan memory investigation

Use the isolated populated API on localhost:3007 and a dedicated Patrol/Memory
simulator. This reinstalls that simulator's app. Run both orders with unchanged
source and database fixtures:

```sh
python3 scripts/capture-group-memory.py --device <dedicated-device> \
  --order no_images_first --output docs/performance/<fresh-group-memory-1>
python3 scripts/capture-group-memory.py --device <dedicated-device> \
  --order images_first --output docs/performance/<fresh-group-memory-2>
python3 -m unittest scripts.tests.test_group_memory_capture
```

Each process warms both archived/current pages, then records 20 visits and 100
GC checkpoints. The four-group/twelve-plan fixture supplies real database reads;
only poster/backdrop URLs change to deterministic locally cached PNGs (342×513
and 1280×720), or null for the image-free control. The journey scrolls, switches
Past/Active, refreshes singly and jointly, opens a detail and returns. Refresh
signals after close must cause no reads. The collector checks exact 40-before/
36-current request budgets, responses, increasing GC timestamps, image controls,
direct owner counts and unchanged source. It records retaining paths separately
from allocation counters. Neutral input removes framework last-interaction roots
before the final image-cache-cleared observation. This is a debug simulator
investigation, not a release-device performance claim. See the
[9 October findings and residuals](performance/2026-10-09-group-memory.md).

## Group Watch Plan cleanup checks

```sh
flutter test test/features/watch_plans test/group_watch_plan_journeys_test.dart \
  test/watch_plan_foreground_refresh_test.dart test/group_watch_plan_tab_test.dart \
  test/watch_plan_back_navigation_test.dart test/group_watch_plan_completion_test.dart
scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/group_watch_plans_test.dart
python3 -m unittest scripts.tests.test_runtime_capture_scope scripts.tests.test_group_plan_capture
python3 scripts/capture-runtime-baseline.py --database --scenario group_watch_plan \
  --device <dedicated-device> --output docs/performance/<fresh-group-plan-capture>
python3 scripts/audit-group-plan-baseline.py docs/performance/<fresh-group-plan-capture>
```

Use the existing guarded runtime PostgreSQL/API fixture on localhost:3007 for the
read-only benchmark: four four-member groups and 12 plans, using fictional accounts
and catalogue titles. The current budget is nine reads on load, refresh, combined
refresh signals and detail opening; Past/Active/back add none. The audit's
`--before` option is only for the preserved original 13-read refresh-burst reference.
Save actions use the four-member in-memory fixture shared by widget and native
journeys. Test account/route changes, delayed reads, duplicate writes, subscription
disposal, narrow/large/landscape layouts and increased text size.
See [the cleanup record](performance/2026-10-08-group-watch-plan-cleanup.md).

## Watch Request composer checks

```sh
flutter test test/features/movies/watch_composer test/watch_plan_friends_loading_test.dart \
  test/group_provider_match_test.dart test/watch_plan_date_only_test.dart
scripts/test-patrol.sh -d <dedicated-device> \
  -t patrol_test/watch_composer_test.dart -t patrol_test/watch_plans_test.dart
python3 -m unittest scripts.tests.test_composer_capture scripts.tests.test_runtime_capture_scope
python3 scripts/capture-runtime-baseline.py --database --scenario watch_composer \
  --device <dedicated-device> --output docs/performance/<fresh-composer-capture>
python3 scripts/audit-composer-baseline.py docs/performance/<fresh-composer-capture>
```

Use the existing isolated populated runtime fixture on localhost:3007. The measured
viewer has 40 friends and four overlapping groups. The benchmark selects actual
recipient tiles, centres them within nested scroll views and verifies their checked
state. Current expected reads: four cold/three warm on load; one per new friend;
two for each of the first two groups; one to revisit the first group; none when
revisiting the friend. Mode switches add no reads. The audit's `--before` flag is
only for the archived original's repeated provider lookups.

Shared native/widget journeys cover friend/group save retries, cinema browsing,
search, account-switch sheet removal, provider reuse and analytics failure after a
confirmed save. Unit checks cover stale replies, disposal, in-flight sharing,
request bodies, candidate limits and date-only encoding. Responsive checks cover
small/large phones, landscape and tablets with 2× text. All fixtures are fictional;
the populated timing capture is read-only and does not benchmark SQL send latency.
See [the composer record](performance/2026-10-08-watch-composer-cleanup.md).

## Group Insights cleanup checks

```sh
flutter test test/features/social/group_insights test/group_insights_loading_test.dart
scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/group_insights_test.dart
python3 -m unittest scripts.tests.test_insights_capture scripts.tests.test_runtime_capture_scope
python3 scripts/capture-runtime-baseline.py --database --scenario group_insights \
  --device <dedicated-device> --output docs/performance/<fresh-insights-capture>
python3 scripts/audit-insights-baseline.py docs/performance/<fresh-insights-capture>
```

The populated read-only capture uses the existing isolated PostgreSQL/API fixture
on localhost:3007: `runtime-plan-group-0` has ten watched/rated titles, ten reviews,
three discussion titles and four contributors in both tested periods. No additional
seed or production credentials are required. Five cold/warm pairs measure opening,
five flings, All time, repeated All time, This month, refresh and simultaneous
refresh callbacks. The exact budget is five HTTP reads per visit in both versions;
reselecting the active period adds none. The shared API client already merges the
simultaneous identical GETs. Auditing checks query periods as well as endpoint counts.

Focused tests cover account/group/period changes, stale failures and results,
disposal, fresh reads after completion, sync/async failure retries, empty-group
handling, rating privacy, badge mappings, spoiler reset, movie/profile navigation
and narrow/large/landscape/tablet layouts at 1×/2× text. Six journeys share their
implementation between widget and native Patrol execution. All mocked identities
are fictional. The native action suite uses isolated HTTP fixtures; the timing
capture uses populated SQL reads. See the
[cleanup report](performance/2026-10-09-group-insights-cleanup.md) for results and limits.

### Controlled Group Insights memory check

`patrol_test/group_insights_memory_test.dart` compares the frozen pre-cleanup tab
with the current tab in the same process, using real isolated database reads and
controlled poster images. This is separate from the six Insights correctness
journeys and the timing ledger. Run both fresh-process image orders on a dedicated
simulator (Patrol reinstalls the app):

```sh
python3 -m unittest discover -s scripts/tests -p 'test_insights_memory_capture.py'
python3 scripts/capture-insights-memory.py --device <dedicated-simulator> --order no_images_first --output docs/performance/<date>-insights-memory-no-images-first
python3 scripts/capture-insights-memory.py --device <dedicated-simulator> --order images_first --output docs/performance/<date>-insights-memory-images-first
```

Use a fresh output folder each time. The local API on port 3007 must expose the
`flixie_runtime_fixture` manifest and populated Insights for `runtime-plan-group-0`.
Each run validates 20 visits, 100 distinct GC observations, five exact period reads
per visit, HTTP 200 accounting, pending-image state and unchanged sources. The
archive test verifies the before source hash and class-renaming-only adaptation.
No production instrumentation or new seed is required. See the
[Insights memory investigation](performance/2026-10-09-insights-memory.md).

## Search cleanup checks

Search logic tests live in `test/features/movies/search/controller_test.dart`.
Shared user journeys in `patrol_test/support/search_journeys.dart` run as both
widget checks and native Patrol tests: history, paging failure/retry, failed
refresh, collections retry, detail destinations, notification/focus updates and
superseded queries. Layout checks cover 320/430-pixel phones, landscape and a
1024-pixel tablet at normal and 2× text. Rating privacy covers result and trending
cards. Keep the existing Search service, ranking, debounce, history and deep-link
focus checks alongside these.

```sh
flutter test test/features/movies/search test/search_concurrency_test.dart test/search_screen_requests_test.dart test/search_screen_updates_test.dart test/search_widget_focus_test.dart test/search_popularity_ranking_test.dart
scripts/test-patrol.sh -d <dedicated-simulator> -t patrol_test/search_test.dart
```

For the controlled local native setup, `docs/performance/2026-10-09-search-validation/run-native.py`
uses the existing temporary demo Firebase configuration and restores it afterward.
Patrol reinstalls the app; never use the daily development simulator.

Search is an opt-in runtime scenario; the default five-screen capture is unchanged:

```sh
python3 scripts/capture-runtime-baseline.py --database --device <dedicated-simulator> --scenario search --output <new-directory>
python3 scripts/audit-search-baseline.py <new-directory>
```

The isolated backend's `scripts/runtime-search-fixture.ts` supplies a populated
PostgreSQL catalogue snapshot at the TMDB transport boundary. API controllers and
services still run, but these timings exclude external TMDB latency and per-query
SQL work. The audit requires ten distinct cold/warm samples, exact query/page/mode
sequences, matching HTTP 200 counts and no transport errors. The capture fingerprints
all production Dart and its harness/backend inputs. See the
[dated Search report](performance/2026-10-09-search-cleanup.md) for results and limits.

### Controlled Search memory comparison

`patrol_test/search_memory_test.dart` mounts the frozen pre-cleanup Search reference
and current implementation in one app. The reference is byte-verified against the
archived baseline apart from class names. Two fresh native processes reverse image
condition order and alternate version order; each performs 20 measured visits and
100 GC checkpoints after warming both variants. The populated local Search fixture
remains required. Only image fields are replaced with null or deterministic cached
PNG paths; service/cache behaviour stays real. The full exercised image inventory
is precached before mounted GC and its exact RGBA bytes asserted, preventing lazy
scroll boundaries from changing the paired image control.

```sh
python3 scripts/capture-search-memory.py --device <dedicated-Patrol-simulator> --order no_images_first --output <new-directory>
python3 scripts/capture-search-memory.py --device <dedicated-Patrol-simulator> --order images_first --output <another-new-directory>
python3 -m unittest discover -s scripts/tests -p 'test_search_memory_capture.py'
```

The runner audits query budgets, HTTP responses, GC checkpoints, mounted owner
counts, image controls and source fingerprints. Direct live counts are separate
from allocation census. Post-close retaining paths distinguish the test binding's
last input from shared Trending caching and surviving Search owners. Compare both
neutral-input and cache-cleared phases; raw RSS alone cannot establish a leak.
See the [dated investigation](performance/2026-10-09-search-memory.md) for results
and limits. These captures reinstall the dedicated app and temporarily substitute
demo iOS Firebase configuration, which is restored afterward.

### Signup ownership and continuation checks

The old six-step wizard and its dedicated UI/controller tests and capture runner
were retired on 7 November 2026. Retained country/services/alerts checks are now
`signup_services_controller_test.dart`, `signup_services_details_test.dart` and
`signup_alert_choices_test.dart` under `test/features/authentication/`. Catalogue,
watchlist/favourite API and legacy private-taste retrieval checks remain active.

Run the current chooser and restart regressions with:

```sh
flutter test test/app/router/signup_resume_test.dart test/app/router/signup_handoff_test.dart test/features/authentication/signup_journey_test.dart test/features/authentication/signup_purpose_progress_test.dart test/features/authentication/signup_services_controller_test.dart test/features/authentication/signup_services_details_test.dart test/features/authentication/signup_alert_choices_test.dart
scripts/test-patrol.sh -d <dedicated-simulator> -t patrol_test/signup_resume_test.dart -t patrol_test/signup_purpose_progress_test.dart
```

The native fixtures cover cold auth/router recreation, saved ticks and logging
returning to the chooser before avatar selection. They use fictional in-memory
accounts/API responses, not real Firebase identities or production writes. They
do not simulate OS process-death restoration of Firebase credentials. Existing
local/live signup journeys also explicitly finish through the chooser; their
server-side assertions remain intact. The former mounted six-step benchmark
[report](performance/2026-10-09-onboarding-cleanup.md) remains historical evidence;
its deleted capture runner is not a current app verification command.

### Notification legacy-card cleanup — 9 October 2026

The unused `NotificationRequestCard` was removed; the live `NotificationInboxCard`
and notification screen remain unchanged. The same 107 focused inbox, badges,
acceptance, navigation-matrix and foreground-navigation checks passed before and
after removal. Both existing iOS Patrol notification navigation/resume journeys
passed (zero failures/skips). Focused analysis is clean and development hot reload
succeeded. See [the report](performance/2026-10-09-notification-cleanup.md) for
commands, preserved source, fingerprints and logs. No runtime gain is inferred.

### Settings cleanup — 9 October 2026

`test/features/settings/` covers cancellable username checks, stale responses,
disposal, matched obsolete-request counts, scoped page rebuilds, account changes
during saving and editor scrollability at double text size on phone/landscape/tablet.
Run with existing `settings_country_test.dart`, `settings_tile_description_test.dart`
and `username_reservation_availability_test.dart`: 16 cases pass. The isolated
`patrol_test/settings_editor_test.dart` verifies one fictional bio save, one country
read and return to the original page on the dedicated iOS simulator. See the
[report](performance/2026-10-09-settings-cleanup.md) for commands and evidence.

### Movie Lists overview/editor — 9 October 2026

`test/features/movies/movie_lists/` covers immediate personal-editor opening,
lazy/coalesced relationship reads, retries, late responses, group scope locks,
member deltas, account-switch write guards, duplicate submissions, failed-draft
retention and responsive Save controls. The badge test checks each collaborator's
own border data. Run alongside `list_creation_feedback_test.dart` and
`movie_list_models_test.dart` (18 focused cases). The shared fictional journey
has 40 lists, 12 friends and 3 available groups and is reused by
`patrol_test/movie_lists_editor_test.dart`. Full commands and results are in
[the report](performance/2026-10-09-movie-lists-cleanup.md).

### Community Discussion cleanup — 9 October 2026

Run `test/community_space_test.dart` with `test/features/social/discussion/`:
33 cases cover existing community behaviour plus deterministic loading/focus
baselines, request coalescing, forced post-write refresh, paging deduplication,
retry, disposal and stale moderation/focus responses. Existing enlarged-text
phone/landscape/tablet cases continue to pass. Dedicated native journeys remain
in `patrol_test/community_space_test.dart` (mention/parent reply, and join/reveal/
post/background-resume). See [the report](performance/2026-10-09-community-discussion-cleanup.md)
for final native results and evidence.

### Pick for Us focused checks

Run `flutter test test/pick_for_us_test.dart test/features/pick_for_us` for picker
options, responsive layouts, request budgets, retries and account/disposal guards.
The dedicated native journey is `patrol_test/pick_for_us_test.dart`, using fictional
service fixtures. Evidence and limitations: [Pick for Us cleanup](performance/2026-10-09-pick-for-us-cleanup.md).

### Add to List

Run `flutter test test/features/movies/add_to_list test/features/movies/movie_lists/relationships_test.dart`.
The isolated fixture covers 40 lists, 12 friends, lazy reads, collaborator retry,
creation/selection, saving and undo. Each case has a separate fictional account
to avoid sharing the existing list cache. Native journey:
`patrol_test/add_to_list_test.dart`, on the dedicated Patrol simulator.
Evidence: [Add to List cleanup](performance/2026-10-09-add-to-list-cleanup.md).

### Batch movie membership

Run `flutter test test/features/movies/list_membership test/features/movies/add_to_list`
for ID response contracts, failure-versus-empty semantics, the request budget, account
reset and picker workflows. `patrol_test/add_to_list_test.dart` now includes membership
failure/retry before creation, save and undo. Backend router and real PostgreSQL
benchmark commands and limitations are recorded in
[the batch membership report](performance/2026-10-09-list-membership-batch.md).

### TV lists, overview and Friend Watch Plan

Both list entry points use `add_to_list/media_list_picker.dart`. Focused checks:
`flutter test test/friend_watch_plan_flow_test.dart test/features/movies/add_to_list test/features/movies/list_membership test/features/movies/movie_lists/relationships_test.dart`.
Dedicated native cases are in `patrol_test/lists_and_friend_plan_test.dart`.
Backend tests: `src/controllers/listMembershipController.test.ts` and
`src/services/listOverview.test.ts`. The guarded PostgreSQL comparison is
`FlixieBE/scripts/benchmark-list-overview-tv-local.cjs`; the three performance
reports describe its fixed-order samples, archived mapper and fixture cleanup.

## Group Chat and Review Card cleanup

`test/features/social/group_chat/` covers stable subscriptions, duplicate loading,
account/group rebinding, retry, send failures, stream recovery, pending disposal
and reply-sheet layouts at 320×640, 844×390 and 1024×1366 with doubled text.
The isolated fixture supplies 50 messages and fictional Odyssey/Alien fans.
`test/features/movies/review/` exercises failed optimistic reactions, retry,
card/sheet synchronization and removal. Existing review safety, blocking, spoiler,
privacy and watch-request card/golden tests remain part of focused validation.

```sh
flutter test test/features/social/group_chat test/features/movies/review \
  test/review_detail_safety_test.dart test/review_blocking_test.dart \
  test/media_reviews_test.dart test/watch_request_chat_card_test.dart
scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/group_chat_review_test.dart
python3 scripts/capture-group-chat-before.py
```

The baseline script temporarily adapts the archived widget's data calls to the
same fixture, preserving its original build/loading logic, and removes generated
test files in `finally`. It performs no live database or Firebase writes. Native
journeys also use isolated service/HTTP fixtures; they do not measure live
Firestore transport, authentication, backend latency or production memory.

## Notification inbox lifecycle

```sh
flutter test test/features/profile/notifications \
  test/notification_acceptance_test.dart test/notification_inbox_test.dart \
  test/notification_inbox_navigation_test.dart test/notification_visibility_test.dart \
  test/notification_profile_badges_test.dart
python3 scripts/capture-notification-inbox-before.py
scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/notification_inbox_lifecycle_test.dart
```

The 100-item HTTP fixture and fictional accounts live under
`test/features/profile/notifications/`. Widget-clock tests measure covered-route
and background polling without waiting real minutes. The native target includes
the existing notification Back/Home/resume journeys plus actual app
background/foreground refresh checks and a failed-swipe/retry journey. Its source
imports those existing journeys; run this target alone to avoid duplicate work.
No real account or database writes occur. See the
[baseline report](performance/2026-10-09-notification-inbox-lifecycle.md).

Media sharing: run `flutter test test/features/sharing test/media_chat_share_payload_test.dart test/media_share_card_layout_test.dart`.
The fixture supplies 100 fictional friends/groups, empty-cache request baselines,
account-change guards, send retry, dismiss-during-send and 2× text layouts.
`patrol_test/media_sharing_test.dart` reuses the three critical journeys on the
dedicated simulator through `scripts/test-patrol.sh`; use the demo configuration
wrapper in `scripts/runtime_ios_fixture.py`. No real accounts or live messages.

### Controlled poster memory and scroll frames

`patrol_test/poster_scroll_test.dart` measures Home, the 400-title Watchlist and
Search against the isolated localhost:3007 fixture. Run
`python3 scripts/capture-poster-scroll.py --variant before --output <new-folder>`
(and `--variant after` after the intended source change). The runner is fixed to
the dedicated Patrol simulator and temporarily uses demo Firebase configuration.
It records one warmup plus five measured visits per screen, real scroll offsets,
frame timings, decoded image-cache bytes and API status accounting. Synthetic
local images control decoding dimensions and avoid CDN variability. Results are
debug-simulator diagnostics, not physical-device frame-rate or network benchmarks.
Do not edit production/harness sources during a capture; hashes must match.
See `docs/performance/2026-10-09-poster-scroll/README.md` for limits and evidence.

### Tablet layout review

Focused tablet actions and reflow checks:

```sh
flutter test test/app/router/tablet_navigation_test.dart \
  test/features/home/tablet_trending_gallery_test.dart \
  test/features/watchlist/tablet_watchlist_test.dart \
  test/features/movies/tablet_movie_detail_test.dart \
  test/features/profile/tablet_profile_test.dart \
  test/features/social/tablet_social_companion_test.dart
python3 scripts/capture-tablet-layout.py --device <dedicated-ipad-id> --kind tablet
python3 scripts/capture-tablet-layout.py --device <dedicated-phone-id> --kind phone --regressions
```

The capture runner only accepts booted simulators named `Flixie … Patrol`.
It invokes `scripts/test-patrol.sh` and reinstalls their test app. Fictional Alex
and Jamie fixtures supply Alien, Interstellar and The Odyssey; no live account
or database writes occur. Captures are native Simulator PNGs under
`output/tablet-mockups/implemented/`. The optional `--regressions` adds only the
existing watchlist paging and large-text favourites device targets.

For tablet captures, rotate the dedicated Simulator to landscape before running.
After the five landscape captures, rotate it to portrait within the test's
60-second wait. iPad multitasking can ignore programmatic orientation locks;
keep the Mac unlocked to use Device Hub's rotation control. `--landscape-only`
explicitly omits this manual rotation check and captures five pages. It does not
verify native portrait rotation. The standalone Patrol target defaults to phone
mode, so ordinary device-suite runs do not require manual tablet rotation.

### Populated Watch Plans tablet preview

Run `flutter run --no-pub -t tool/preview_watch_plans.dart -d <dedicated-simulator>`
using Flixie Tablet Patrol. This debug-only sandbox uses fictional accounts and
in-memory plan responses; it never sends plan mutations to the backend. Friends
contains scheduled nights, an invitation and a plan still being arranged; Groups
contains two scheduled nights and one film-selection plan. Relaunch to reset.
The normal app still uses the normal account/API. Local database equivalents are
provided by the backend's guarded `seed-dev-group-watch-plans.ts` and
`seed-dev-watch-plan-dates.ts` scripts.


## Feed conversation indicators and friend search — 12 October 2026

Focused coverage includes `test/features/social/friend_selection_test.dart`,
`test/features/guest/guest_community_feed_test.dart`,
`test/features/sharing/widget_test.dart`,
`test/features/social/discussion/controller_test.dart`, `test/community_space_test.dart`,
`test/social_activity_view_test.dart`, `test/compact_activity_post_test.dart`,
`test/activity_tile_test.dart` and guest-router/movie-friends regressions.
Checks cover public rating-only browsing and paging without account requests,
comment counts, avatar badges, default Around Flixie scope, stable starred order,
name/username filters and retained recipients, spoiler-gated read markers,
account changes, retry, narrow/landscape/tablet layouts and doubled text.

Backend checks: `src/services/guestCommunityFeed.test.ts`,
`src/services/activityStateService.test.ts`, `src/routes/community.test.ts`,
`src/routes/communitySpaces.test.ts` and `src/routes/guest.test.ts`.
Run with `npm test -- <paths>` from FlixieBE; TypeScript checking also passed.
The development-only `20261012120000_conversation_visibility` migration is
applied locally. Rerunnable fixtures and a real local HTTP/database check:

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-feed-discovery.ts
```

The script guards local PostgreSQL and only changes fictional
`dev-movie-opinions:` accounts with `@example.invalid` email addresses. It leaves
Alien rated 9 with one community comment and an Anime thread with three visible
replies, one new for Ellis (own replies excluded), and starred Robin for Ellis.
It verifies opening marks loaded replies read, then restores the unread fixture.

Four native journeys passed on dedicated Flixie Polls Patrol:

```sh
scripts/test-patrol.sh -d 6155C494-EA8D-44D2-965D-ECEF4FDA1A91 -t patrol_test/activity_navigation_test.dart -t patrol_test/media_sharing_test.dart
```

The ordinary iPhone development app was hot restarted for routing/default state,
then reloaded. Native Around Flixie shows rating-only Alien and Jujutsu Kaisen
posts and the correct one/zero comment labels. No runtime errors reported.
Guest paging and unread transitions are verified in widget/API/database tests;
no native guest sign-out or physical Android execution was performed. No full
regression suite or production deployment was run.


Threaded-reply fixture follow-up: `communityReplies.routes.ts` now accepts
bounded opaque parent IDs, matching existing comment reads and stored IDs,
while keeping UUID validation for new replies and all target/access/deletion
checks. `src/routes/community.test.ts` covers successful opaque-parent posting,
missing-parent rejection and empty-parent validation. The public-replies case in
`test/community_expansion_test.dart` verifies retained drafts, successful retry,
spoiler protection and removal of the misleading disabled-replies explanation.
Both focused tests and widget analysis pass; the running app was hot reloaded.

## Pip on native Home Screen widgets — 12 October 2026

Both native Search and Watchlist layouts include decorative static popcorn Pip
using 160px bundled artwork. iOS extension build and artwork-bundle verification
passed with `xcodebuild -project ios/Runner.xcodeproj -target FlixieSearchWidget
-configuration Debug -sdk iphonesimulator ARCHS=arm64 ONLY_ACTIVE_ARCH=YES
CODE_SIGNING_ALLOWED=NO CONFIGURATION_BUILD_DIR=/private/tmp/flixie-pip-widget-build build`.

Android debug app and instrumentation builds passed. All ten tests in
`com.flixie.app.FlixieWidgetsTest` passed on dedicated Flixie Screenshots
emulator-5554, including the added Pip visibility/wordmark/accessibility check,
compact/wide layouts, enlarged text, account isolation, real poster replacement
and actual widget taps launching the correct Search/Watchlist link. Run from
`android/` with `ANDROID_SERIAL=emulator-5554 ./gradlew
:app:connectedDebugAndroidTest
-Pandroid.testInstrumentationRunnerArguments.class=com.flixie.app.FlixieWidgetsTest`.
An initial adb property timeout during emulator startup resolved; no test was
skipped or weakened. Native widgets require an app build/install, so Flutter
hot reload does not apply. No database fixtures, full Flutter regression suite,
production migration or deployment was needed.

Native Android capture also passed via the existing isolated
`captureNativeWidgetPreviewWhenRequested` case with `captureWidgets=true`.
The real RemoteViews preview was pulled to `/private/tmp/flixie-widgets-pip.png`
and inspected: Pip is visible in all three presented sizes, branding/actions
remain legible, and the wide Watchlist retains four posters. Gradle removes its
test runner after connected tests, so the runner was reinstalled solely on the
dedicated emulator before this capture. iOS Home Screen gallery/physical-device
visual verification remains outstanding; the extension compiles and contains its
Pip resource. No ordinary development iPhone install or account state was changed.

## Recent Profile Stats trophy shields — 12 October 2026

`flutter test test/features/profile/recent_milestones_test.dart
test/features/profile/recent_milestones_controller_test.dart
test/features/profile/profile_controller_test.dart
test/features/profile/tablet_profile_test.dart` — 21 checks pass. Covers newest
three earned milestones, actual localized dates, locked/older exclusion, narrow
phone/tablet/landscape widths, doubled text, empty versus failure, actionable retry,
retained content, disposal and account changes. Focused analysis is clean.
Phone/tablet captures in `output/profile-milestones/` inspected with app fonts.
Interactive fictional previews: `tool/preview_recent_milestones.dart`. Existing
guarded movie-opinion seed provides fictional reviews/watches for milestone API
calculation; no database/schema changes needed. No goldens regenerated.
Dart MCP connection timed out; CLI attach to the previously advertised iPhone VM
service did not connect, so running-app refresh/native presentation are unverified.

## Home Screen Pip simulator refresh — 12 October 2026

At the user’s request, rebuilt and installed the ordinary development app on the
iPhone 17 Pro simulator. Runtime inspection identified a named-image lookup failure
for the standalone widget PNG. Changed the shared artwork view to decode that
bundled file through UIImage; the corrected full app/extension build passes.
Visually verified Pip beside the wordmark in the existing Home Screen Search
widget. Physical-device rendering remains unverified. No production deployment.

Simulator refresh follow-up: user requested reload; stopped the stuck development
runner/debugger and successfully rebuilt/launched `lib/main.dart` on the existing
iPhone 17 Pro simulator. The app is running with the latest source.

Milestones-page trophy follow-up: 11 focused checks pass across
`test/profile_milestones_test.dart`,
`test/features/profile/milestones_trophy_test.dart` and recent-milestone tests.
Earned versus unearned artwork, Next up/Earned actions, progress, privacy and
responsive cases pass. Owner/friend page captures inspected; focused analysis
clean. Synced and hot reloaded on the running iPhone 17 Pro simulator.

## External media sharing and automatic store fallback — 12 October 2026

29 focused Flutter checks pass across external sharing, sharing widgets/session and
internal chat payloads. Final HTTPS payload recheck passes for member/guest movie/show
sharing. Native share method is intercepted; these checks do not send real messages
or prove the OS share sheet/browser association. Focused static analysis is clean.
Website build, TypeScript, SEO and HTTP route/association checks pass; device-store
selection checks include iPhone/iPad, iPad desktop mode, Android and desktop.
Movie/show landing pages inspected at desktop and phone width in the local browser.
The development iPhone simulator hot reload succeeded. No website publication or
app release. See `docs/sharing/external-media-links.md` for rollout and device checks.

Dedicated native follow-up: `scripts/test-patrol.sh -d
6155C494-EA8D-44D2-965D-ECEF4FDA1A91 -t patrol_test/media_sharing_test.dart`
with `demo_firebase_plist` passed all four journeys (external movie/show guest/member
payloads, existing friend/group send retry, dismiss during pending creation).
Native share method intercepted; no real messages sent. First attempt rejected a
slash in a test description and ran zero tests; corrected rerun passes.
Temporary native Firebase config restored. Result:
`build/ios_results_1791832493459.xcresult`. No production/browser store launch claim.

## In-app trailers

Fullscreen route checks include landscape requests and restoring orientation/system UI on close.

Focused checks: `flutter test test/features/movies/trailers/trailer_player_sheet_test.dart test/video_card_test.dart test/launch_video_fixture_test.dart test/features/home/home_hero_card_test.dart`.

Native smoke journey: `scripts/test-patrol.sh -d <dedicated-test-device> -t patrol_test/trailer_player_test.dart`. Uses a public YouTube API demo video and isolated metadata, with no sign-in/database. Verifies native player construction and dismissal; it does not prove network playback. Manually verify a real trailer plays, fullscreen/back restores layout, backgrounding pauses audio, sheet dismissal stops audio, and restricted/offline videos offer YouTube recovery on Android and iOS. Adding the WebView dependency requires a native rebuild, rather than hot reload alone.

### Pip’s Popcorn Catch

Run `flutter test test/features/popcorn_catch` for deterministic scoring vectors,
account-bound posting, offline practice, interruption/pause, full-screen bottom
finger dragging, keyboard movement, leaderboard posting/sheet navigation, and
phone/landscape/tablet layouts at increased text scale. Native journey:
`scripts/test-patrol.sh -d <dedicated-simulator> --target patrol_test/popcorn_catch_test.dart`
It uses fictional in-memory accounts,
never real leaderboard entries. Preview with `flutter run -t tool/preview_popcorn_catch.dart`.
Backend focused tests and the guarded local database check are in
`../FlixieBE/src/routes/popcornCatch.test.ts` and
`../FlixieBE/scripts/test-popcorn-catch-local.ts`; fictional local leaderboard
fixtures use `scripts/seed-dev-popcorn-catch.ts` in that repository.

Popcorn Catch levels refinement: 16 focused Flutter tests now include early
three-life endings, version-1/v2 vectors, five-level difficulty, motion anxiety,
blink/catch/burn frames, Reduced Motion, capped actual bucket contents/reset,
explicit posting and leaderboard navigation. Responsive checks exercise ready,
playing and paused states on narrow phone, landscape and tablet at 2× text.
Four backend API/simulation tests cover both protocols; the real local DB check
also verifies early-score timing, unfinished replay rejection, concurrent v2
posting, old/new board isolation and removal. The additive v2 migration and
fictional fixture scores were applied to localhost only. New-rules native Patrol
rerun, native Android/tablet appearance and physical-device profiling remain open.


Popcorn Catch performance and friend challenges: 24 focused Flutter tests and
five backend tests pass, with scoped Flutter analysis and backend typecheck clean.
The real local SQL checks `scripts/test-popcorn-catch-local.ts` and
`scripts/test-popcorn-challenges-local.ts` pass in FlixieBE.
`scripts/test-popcorn-firestore-local.ts` also passes against the isolated
Firestore emulator on 127.0.0.1:8185 using Java 21 and demo-flixie-popcorn: actual
conversation creation, typed invite, linked first-result reply, duplicate retry
idempotency, unread counts and no automatic public leaderboard posting. It
requires the guarded local database target and exact emulator host, creates only
fictional accounts and cleans them up. No live messages were sent.
Native iOS phone result/card captures were reviewed; the performance video is
`output/popcorn-catch/pip-victory-performance.mp4`. The new native journey is
`patrol_test/popcorn_challenge_test.dart`; it is added and analyzes cleanly but
has not been run. Native Android/tablet appearance and physical-device frame
pacing remain unverified. No full regression suite or deployment was performed.


Round-run protocol v3 (15 October): 30 focused Flutter tests pass, including actual
swipes over Pip, round completion/next-round actions, refill/cumulative score,
one-second burnt recovery and Dart/server replay vectors. Seven focused backend
tests cover v1/v2/v3 route compatibility, private verification, public posting,
round metadata and delivery. Both v2/v3 guarded real localhost challenge checks
pass; fixtures are fictional and external message delivery is replaced. Migration
`20261015110000_popcorn_round_runs` and v3 local leaderboard fixtures are applied
only to localhost. Native `popcorn_catch_test.dart` includes a v3 journey; not run.
Leaderboard design remains an image mockup pending user review.


Leaderboard mockup implementation: 31 focused Flutter tests now pass. The new
leaderboard test verifies actual score/round data, long names, each user's own
avatar badges and safe-area Play/Remove actions at small-phone, portrait,
landscape and tablet widths with 1×/2× text. Feature/test/preview/Patrol analysis
is clean. Actual iPhone native leaderboard reviewed after hot restart, with a
fictional highlighted own row and no live network score writes. Native Android,
iPad and Patrol journey execution remain outstanding. This supersedes the
mockup-only status immediately above; no deployment performed.

## Pip Pairs — 15 October 2026

`flutter test --no-pub test/features/pip_pairs` covers matching/completion/replay,
manual versus 1.5s/0.5s mismatch deadlines, reset cancellation, all 24 bundled
outfit assets, Home navigation to both games, screen-reader semantic activation,
and small-phone/landscape/tablet reflow at doubled text scaling. Final focused
run: 14 passed. The existing Popcorn Catch screen checks also passed in the
combined 17-check run before the additional semantics regression was added.

`patrol_test/pip_pairs_test.dart` provides an offline, seeded outfit-matching
journey through completion and replay, with no account or database dependency.
Run only on a dedicated simulator with `scripts/test-patrol.sh -d <device-id>
-t patrol_test/pip_pairs_test.dart`. The dedicated simulator created for this work was **Flixie Pairs Patrol**, UUID
`97142326-79A4-4550-B0D7-7BC576E2BF7B`. It was removed during the user-requested
disk cleanup on 15 October 2026. Create or select another dedicated test simulator
before rerunning Patrol; never use the everyday development installation.
Native test build succeeded, but simulator startup stalled: interrupted after
5m42s with zero tests executed. Not a device pass. Result bundle:
`build/ios_results_1792059657595.xcresult`. Final focused analysis is clean.
Native initial phone/tablet and mid-round tablet preview captures were reviewed;
Android and device interactions remain unverified.
See [Pip Pairs](pip-pairs.md) for behaviour and artwork provenance.


Pip Pairs follow-up: 12-pair cards use a compact responsive grid; regressions
verify every card remains inside standard 390×844 and 440×956 phone viewports
and retains at least 48px touch targets. Home now routes through `/play`, owned
by `features/pip_games`, with both game routes verified. A chooser layout test
covers a 320px phone at doubled text. These are widget checks; the earlier native
captures predate the compact-grid/chooser changes.


Arcade chooser/exit fix follow-up: all 19 focused game tests passed, and the four
chooser navigation/large-text/exit checks passed again after the typography
adjustment. Root/direct Pairs entry closes to `/play`; pushed entry pops back to
the chooser. The offline preview now uses these same GoRouter routes. Final
focused analysis is clean. Fresh normal-text native iPhone/iPad arcade chooser
captures are in `output/pip-pairs/arcade-phone-final.png` and
`arcade-tablet-final.png`; independently reviewed with the title-hierarchy finding
resolved. The new explicit-exit Patrol journey is present in
`patrol_test/pip_pairs_test.dart`, but has not been rerun after the earlier native
startup stall. Do not infer a device interaction pass from the screenshots.


## Space Premiere — 15 October 2026

Run `flutter test test/features/space_premiere
 test/features/pip_pairs/pip_pairs_entry_test.dart` (on one line). All 18 focused
checks pass: collisions, shields/lives/recovery, invasion/practice, wave bonus and
progress, fixed-step consistency, steering, pause/resume/backgrounding,
chooser entry/exit including direct-root entry, assets and responsive large-text
layouts. Focused analysis is clean. No full regression run requested or performed.

`patrol_test/space_premiere_test.dart` adds a dedicated-device start/steer/pause
journey; it has not been executed, and the previous Patrol startup stall is not
counted as a pass. `tool/preview_space_premiere.dart` is a local offline preview:
live by default, or deterministic/frozen at 1.2s with
`--dart-define=SPACE_CAPTURE=true`. The native iPad fixture capture was reviewed
at `output/space-premiere/tablet-gameplay.png`; it establishes layout only.
Phone captures show an OS open-link confirmation and are invalid game evidence.
See [Space Premiere](space-premiere.md) for gameplay and artwork provenance.


### Shared viewings without a permanent group

New retrospective logs with multiple friends create one Request with explicit
membership. Focused checks:

```sh
flutter test test/friend_watch_plan_flow_test.dart test/features/movies/watch_companion_log_test.dart test/features/movies/watch_companion_activity_test.dart test/home_watch_plan_state_test.dart test/watch_plan_display_state_test.dart
scripts/test-patrol.sh -d <dedicated-test-device> -t patrol_test/shared_viewing_test.dart
```

The backend regression `src/routes/sharedViewing.test.ts` exercises the real HTTP
state/confirmation routes for the third participant, independent watch creation,
blocked/outsider rejection, missed responses and all-participant completion.
`src/services/watchTogetherService.test.ts` checks one shared request, duplicate
selection/retry handling and adding people to that same viewing.

After applying the additive backend migration locally, run from FlixieBE:

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-shared-viewing.ts --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-shared-viewing.ts
```

The seed requires existing fictional `dev_movie_casey`, `dev_movie_robin` and
`dev_movie_ellis` accounts from the movie-opinions seed, plus Alien (348). It
creates one shared Alien viewing owned by Casey, with only Casey's initial watch;
Robin and Ellis can each log independently. Reruns preserve their responses. It
refuses remote databases, creates no permanent group and sends no notifications.
Migration must precede backend rollout; the client update is also required for the
full participant card/recap. Existing historical separate plans remain separate.

Verification on 16 October 2026: 57 focused Flutter checks and 14 backend checks
passed; changed-source analysis and backend TypeScript checking passed. A real
localhost PostgreSQL read verified that Ellis receives one shared viewing with
three members and only Casey's initial confirmation. Development hot reload passed.
A separate `watch_request_model_test.dart` run retains two existing failures:
“parses direct scheduling lifecycle fields” and “copies top-level confirmation
flag onto parsed request” omit requester/recipient IDs while expecting a
participant-only confirmation action to be available. Those fixtures/assertions
were not weakened as part of this change.

The dedicated iPhone native regression passed on Flixie Companion iPhone (iOS
26.5): third-member access, all participants in the editor and only that viewer's
watch saved back to the same viewing. Report:
`build/ios_results_1792171556087.xcresult`. Initial test launch stalled before any
tests ran; one bounded retry completed successfully. The daily development app
was not reinstalled.


Shared-viewing persistence E2E (16 October 2026): run from FlixieBE with
`NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/test-shared-viewing-e2e.ts`.
The script refuses remote databases, creates fresh fictional accounts, calls real
HTTP routes/services and PostgreSQL, and cleans up its UUID-scoped data afterwards.
Only Firebase identity at the test HTTP boundary and external chat transport are
isolated; persistence and notification creation are real. Six scenarios passed:
multiple companion selection creates one viewing with only the actor's initial
watch/review; duplicate selection and retry; same-viewing list/state access for all
three members with badges and outsider denial; concurrent independent watches,
ratings and spoiler-aware reviews; adding a fourth person and an explicit missed
response; and rejection of a block between companions without partial writes.
The native companion picker and third-participant journeys run separately against
isolated API fixtures, rather than claiming a single simulator-to-SQL test.

Native rerun for this E2E request passed all four journeys (zero failures/skips)
on Flixie Companion iPhone, iOS 26.5, using
`-t patrol_test/shared_viewing_test.dart -t patrol_test/watch_together_test.dart`.
Includes selecting two companions and saving, third-participant shared-viewing
logging, external invite sharing and invite-first rating continuation.
Evidence: `build/ios_results_1792171893282.xcresult`.
Backend TypeScript checking also passed. No production data or daily development
installation was changed.


Shared-viewing screenshots: `flutter test tool/render_shared_viewing_screenshots_test.dart`
renders ten actual Flutter screen states at 390×844 and 3× resolution, with
fictional people and the existing local Alien poster fixture. Output is under
`output/shared-viewing-screenshots/`, including gallery, PNGs, provenance manifest
and ZIP. Covers three selected companions plus the viewer, the editor, one shared
card, one rating, all ratings, the missed-attendance action and completed recap.
The missed response must produce “Everyone who watched has rated” and “Everyone
has responded”, without a watch entry or a rating for the absent person.
29 focused page/recap checks and the render journey passed. The native screenshot
attempt built successfully but its test runner exited 65 before any capture tests
launched; these delivered images are widget renders, not native simulator captures.
The optional native capture harness remains `scripts/capture-shared-viewing.py`.

## Website fallback defect — release 118

A fresh external-watch invite opened in Safari displayed “This invite link isn’t
valid”. The website's `InviteView.tsx` only reads `?code=` referrals and treats
`?watch=` as missing input. Isolated source checkout:
`/tmp/flixie-release118-website` (lauradouglas/flixie-corp).
Prepared a focused fix preserving referral behavior and adding a watch-invite
landing state with explicit Open in Flixie, exact token preservation, iOS scheme
and Android intent/store fallback, and install/reopen guidance. The app remains
the authority for expiry, ownership and claim eligibility. No automatic claim or
watch creation. TypeScript, production build, SEO/HTTP/media-share and new token
regressions pass. Browser checks pass for valid watch, existing referral and malformed watch
states. Inspected 375px phone and 1280px desktop screenshots; no horizontal
overflow. Mechanical design detector has no findings. Durable website patch and
screenshots: `output/release-118-verification/`. Existing website dependency audit
reports 9 advisories (5 moderate, 3 high, 1 critical); dependencies unchanged.
Direct app handoff of the same live token shows the correct guest preview
“gamer says you watched Alien together”, confirming the token itself is valid.
Live second-account authentication/claim/logging passed after direct app
handoff: Alien resumed with gamer linked; recipient independently selected 8/10
and saved. Confirmation and recap show two watched, one rating, recipient 8/10
and gamer unrated (the owner was deliberately saved without a score). Website is not published; installed build 118 is not replaced.

## Shared-watch recap Home loop — 16 October 2026

User reproduced Home returning to the same recap on installed build 118 after
recipient signup/save. The router's pending invited-viewing marker redirects `/`
back to the viewing. Focused standalone-viewing Home now clears that marker and
guest continuation before routing Home (completed account) or the established
setup flow (incomplete account). An already-saved invited viewing also no longer auto-opens its log editor
over the recap; unlogged recipients still get the editor. A focused regression
reproduced this obstruction before the guard was added. Pushed Back behavior
remains unchanged. Original account and mounted checks guard asynchronous navigation. Both exit tests and the
real invite-router startup test pass; focused analysis is clean. Native
`patrol_test/watch_together_test.dart` now covers saved confirmation -> View my
watch -> recap -> Home -> setup and verifies the marker is cleared. The first native rerun was interrupted before any tests ran after the
additional editor obstruction was reproduced in a widget test; final native
rerun passed all three journeys, including saved recap -> Home -> setup.
Evidence: `build/ios_results_1792178527684.xcresult`. Installed 118 still has this defect; no new release uploaded.


### Watch-entry cinema checkbox — 17 October 2026

Focused client coverage: `flutter test test/features/movies/watch_entry_cinema_test.dart test/rewatch_log_sheet_test.dart test/movie_watch_entry_contract_test.dart test/features/movies/watch_log_contract_test.dart test/features/movies/watch_log_keyboard_test.dart` (19 tests). Covers independent date/cinema controls, edit prefill/clear, optional API field, responsive layouts and existing keyboard/review flow. No full regression suite required for this optional metadata addition.

Backend focused checks: `npm test -- src/services/watchCinema.test.ts src/services/watchTogetherService.test.ts src/services/watchPlanViewing.test.ts src/services/messagingService.completion.test.ts`; also `npm run typecheck`. Local fixture script: `NODE_ENV=development node --env-file=.env.local -r ts-node/register -e 'process.env.DATABASE_URL = process.env.LOCAL_DATABASE_URL; require("./scripts/seed-dev-cinema-watches.ts");'` from FlixieBE. The script requires both URLs to be identical loopback PostgreSQL, refuses identity collisions, writes only fictional `dev_cinema_diary` and preserves its edits on rerun. Requires local cinema migration first. Two Alien entries distinguish cinema and unspecified rewatch. No production database or account changes.

### Weekly profile film diary — 17 October 2026

`flutter test test/features/profile/diary/diary_test.dart`: 10 passing tests cover
calendar/DST grouping, same-day rewatches, group companion borders, stale account
responses, retry/refresh, calendar week selection, undated watches and logout.
Responsive checks include 360px enlarged text, phone, tablet and landscape;
a separate long-title/long-username case uses 2x text. Targeted analysis is clean.
The earlier cinema batch remains 19 passing tests; profile controller coverage
also passes. No full regression or Patrol suite was run for this new diary.
Backend watchCinema now has four passing checks including own-watch group
attendee projection, watched/missed filtering and public badge fields; TypeScript
check passes. The guarded cinema seed now supplies five fictional entries,
Sophie/Robin companion overlaps, distinct borders and a spoiler-marked review.
No production data was seeded. Group companion projection and cinema storage
require a separately authorised backend rollout.


Native diary rendering evidence: `output/diary-mockups/native-weekly-phone.png`,
`native-calendar-phone.png`, `native-calendar-year-phone.png`,
`native-empty-phone.png` and `native-weekly-tablet.png` are valid iOS 27 simulator
captures of production widgets hosted by the isolated fictional
`tool/diary_mockups/native_diary_preview.dart` harness. Phone is portrait; tablet
uses its existing enlarged system text/date reflow. A compatible installed native
debug shell and Flutter-synced Dart kernel were used after the Xcode build stalled;
this is not proof of a fresh native build or authenticated API/persistence flow.
No physical-device, Android or native-landscape verification is claimed. After
the user-requested divider-gap adjustment, diary’s 10 tests passed again and
targeted analysis remained clean. Final finish-review verdict is pending.

Independent Impeccable finish review accepted the native phone/calendar/year/empty/tablet packet with no material findings at that scope.

## Contextual signup suite — 24 October 2026

Run `scripts/test-signup-patrol-local.sh <dedicated-patrol-simulator-id>` for the
focused contracts plus real local registration journeys. See
[signup testing](signup-testing.md) for the coverage matrix, emulator boundaries,
controlled failure cases and remaining release/provider checks. The initial
standalone bookmark journey passed 1/1 in
`build/ios_results_1792852711938.xcresult`; expanded suite results are recorded
below once verified. This does not imply native coverage of live Apple/Google
provider pickers or Android release builds.

The first completed expanded run passed 18/23 with no skips
(`build/ios_results_1792854921007.xcresult`). Five test-driver failures exposed
an extra submission via the keyboard Done action, an incorrect Home assumption
after sign-out (two referral cases), a scrolling finder that threw before the TV
review tab mounted, and a country search field mistaken for its result row.
Corrected the interactions while retaining backend persistence assertions;
the full corrected run is recorded below. Earlier interrupted diagnostic runs
are not counted as completed suites.

The corrected full suite passed **23/23, zero failures and zero skips** on the
dedicated Flixie Review Patrol iOS simulator, with real local Firebase Auth and
the local development API. Evidence:
`build/ios_results_1792856048725.xcresult` (11m 6s native execution).
The guarded runner also passed all **53 focused signup/auth/router tests**.
The TV guest Rate fix passed all 14 focused show-detail/responsive widget tests;
targeted static analysis is clean. Successful native cases independently verify
saved titles, ratings, favourites, reviews, watches, episodes, provider choices
and canonical referrals. Controlled fault cases verify retained drafts, the same
Firebase identity on profile retry, and no duplicate saved records.

Apple/Google native Firebase credential cases and cancellation/network recovery
passed against the emulator; their external account pickers remain replaced by
explicit test credentials. Live OAuth, physical devices, Android release builds,
process-death recovery and every secondary feature handoff are not established
by this 23-case run. No production accounts were used and nothing was deployed.

### Live email signup and cleanup — 24 October 2026

At the user's explicit request, ran the separately gated
`patrol_test/bookmark_signup_live_test.dart` against real Firebase Auth and the
production API on the dedicated Patrol simulator. **2/2 passed, zero failures or
skips**, report `build/ios_results_1792865751535.xcresult` (2m 8s native execution).
Alien and Breaking Bad each used a fresh fictional email account with a securely
generated runtime password, normal signup/avatar UI and the actual bookmark
continuation. Server reads verified exactly one original title before optional
setup, then confirmed persistence after sign-out/sign-in. Both accounts and
associated data were removed through normal account deletion; username checks
returned false and Firebase rejected the deleted credentials. No existing user
accounts were modified. New live tests are excluded by default unless
`ALLOW_LIVE_SIGNUP_TEST=true`; they are not in the local aggregate.

The user also reported successful live Google sign-in with their existing account.
Fresh Apple/Google signup and email delivery/inbox verification remain separate.
Nothing was deployed.

### Signup screen-detail coverage — 24 October 2026

User asked whether all journey screens display their required details, especially
the existing provider selector with logos. Confirmed that production signup
reuses `OnboardingServicesStep`. Added three focused tests for the existing
country sheet, provider names, image URL wiring and successful image decoding,
36px logos, missing-artwork fallback, selection, search and no-results text on
320px phone/1024px tablet layouts at 2x text scaling. All three passed, together
with all 16 existing signup-journey tests (19/19). Decoding uses deterministic
fixture bytes and does not verify every live CDN logo. Native journey/persistence
coverage and these component checks do not imply exhaustive visual coverage of
all states. The local signup runner includes the new details tests.


### Native signup visual review — 24 October 2026

`patrol_test/signup_screens_review_test.dart` captures actual production widgets
on dedicated iOS simulators with isolated fixture state and locally cached real
posters, avatar artwork and streaming-service logos. No accounts or activity are
created. It skips unless explicitly supplied a screenshot host. The capture server
is `tool/signup_review/capture_server.py`; use Patrol `--no-label` for clean images.

The clean iPhone run passed 1/1 native tests (zero failures/skips), producing 124
screenshots: `build/ios_results_1792867609173.xcresult`. Ten routes cover film/TV
watchlist, film/TV rating, film/TV review, watch logging, episode watched, Home and
Profile. Each includes account/referral/avatar screens and relevant editors,
optional follow-ups, poster search, providers/country/selection and companion
invitation controls. Overlapping scroll captures expose content below the fold.
Gallery: `output/signup-screen-review/index.html`; detailed findings in
`output/signup-screen-review/review.html`. These are visual fixture captures,
not an additional live authentication test or exhaustive accessibility proof.
Focused analysis of the capture target passed.


The pre-refinement visual audit also completed on iPad (92 captures), with
`build/signup_review_tablet.xcresult` reporting a successful native capture test.
The original 216 phone/iPad images are preserved under
`output/signup-screen-review/before/`.

The first refinement native run (`build/ios_results_1792868860654.xcresult`)
was superseded after two automation issues: a review retry tapped behind its
error toast, and a generic Continue finder could match the previous signup
form during transition. The test now uses the visible Retry action and scopes
Continue to SignupJourneyPage. That interrupted run is not counted as a pass.
The corrected full signup suite and screenshots share
`patrol_test/signup_review_and_regression_test.dart`.


24 October 2026 refinement verification: **24/24 native tests passed, zero
failures/skips** in `build/ios_results_1792869609313.xcresult`. This is the full
23-case local signup suite plus the revised iPhone screen-capture test (128
screens across 11 routes). Registration uses initials; explicit avatar artwork
is optional after the first action. Movie/TV saves, scores, reviews, exact episode
progress, provider persistence, referrals, cancellation, profile-create retry,
review Retry and idempotent watch retry passed. Apple/Google callback credentials
are emulated; native Firebase SDK and local API persistence remain real.

Focused Flutter verification passed 69/69. Subsequent targeted companion/invite
checks passed 16/16, guest/router checks 5/5, and final journey/referral layout
checks 28/28 (these sets overlap; do not sum them as independent coverage).
The companion empty-state regression also preserves an existing selected friend
when the friend response is empty. Home → film picker → log ID/save is covered
by a widget regression and native visual interaction; native API persistence is
covered through the shared film-log journey. External provider consent UI and
fresh live provider/production email registration were not rerun for this change.

The first revised iPad visual run stopped at the TV provider country picker:
a keyboard transition supplied a negative bottom inset, causing invalid padding
(and secondary framework/key errors). It is recorded as failed, not passed, in
`build/signup_refinement_tablet.xcresult` / local capture log. Country selection,
journey scrolling and the shared review/log/companion editors now clamp keyboard
insets to non-negative values. A forced -80px inset country-picker regression
passes. The iPad scan also prompted aligning poster context with the existing
560px review and 640px rating editor columns; alignment is asserted across phone,
landscape and tablet sizes. The focused post-fix set passed 47/47.
A single focused native iPad confirmation updates the four editor contexts and
completes the TV/provider pages; unaffected earlier captures remain in the gallery.

Final native iPad confirmation passed 1/1, completing all 11 iPad routes and
refreshing the centred editor contexts/provider country selection after the fixes.
The gallery contains 225 unique native screenshots: 128 phone + 97 tablet.
Every manifest image exists and every route has captures on both devices.
No further UI changes followed the final visual confirmation.

Final iPad confirmation report: `build/ios_results_1792872346251.xcresult`,
1/1 passed, zero failures/skips (95s capture body). This focused confirmation
covered the corrected film/TV rating/review contexts and the TV watchlist
country/provider selection that had failed in the initial iPad scan.


Curated list focused checks: `flutter test test/features/curated_lists`. Includes account-switch isolation, completion reconciliation, reward ownership, full diary-log-to-explicit-Pip-selection journey, and 320/768/1180-width layouts with 1.7 text scaling. The same isolated fictional journey is covered by `scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/curated_lists_test.dart`; no real accounts or production credentials are used.

28 October 2026: curated-list Patrol journey passed on dedicated Flixie Profile Patrol simulator B49E1266-AB60-400F-B213-8AB3365CA331 (one test). Result bundle: `build/ios_results_1793209811084.xcresult`. Focused Flutter checks passed (37 tests including signup handoff); Dart analysis clean. Development iPad hot reload succeeded with no recorded runtime errors.

Watch-and-rate refinement: nine curated-list checks and six ordinary diary-sheet checks passed, including refusing an unrated challenge log before any diary write. Backend progression regression asserts the rated-entry query and no reward for an unrated watched film; type checks and admin build passed. Dedicated native Patrol journey passed again: `build/ios_results_1793210745647.xcresult`.

29 October 2026: guest diary drafts now use the approved empty state and compact portrait-poster cards, with a centred page title. Focused guest diary/store/continuation and large-text checks passed (12 tests). `scripts/seed-guest-diary-simulator.py <dedicated-simulator-id>` adds Alien and Jurassic Park device-only examples on booted Patrol/Screenshots simulators, preserving existing drafts; it never seeds app users or production.

29 October 2026: approved A diary-paper preview now includes full portrait artwork, formatted watch dates, optional score/recommendation, note and inline edit action. Draft library cards share the lilac paper palette. Preview reflows at 320/390/768 widths with 2x text; focused diary checks pass (15 tests), including account continuation and owner isolation. Phone and iPad hot reload succeeded.

29 October 2026: reviews now use the approved guest signup invite, first-review empty state, compact populated cards and bounded opened-review sheet. Film/show context and full 2:3 artwork propagate into opened sheets; author-specific borders, score privacy, spoiler reveal and Pip reactions are preserved. Safety actions moved to the review menu; delete confirmation uses the shared root/safe-area prompt sheet. Focused review/actions/safety tests pass (26); rendered four-state board inspected at /tmp/flixie-review-states-implemented.png. Narrow 2x text invitations, guest content exclusion, signup callbacks, owner-only deletion and cancellation covered.

Friend/public profile presentation (29 October 2026):
`test/features/profile/friend_profile_favourites_test.dart` covers saved rank order,
removed entries, explicitly chosen people, missing/cleared highlights, correct
film/show/person routes and responsive layouts at 1×/2× text. The shared screen
fixture includes fictional highlights and show rankings. The friend-profile
Patrol journey opens the shared ranked gallery and returns between tabs.
`test/list_preview_cache_test.dart` now opens a list and returns to verify that
refreshing the preview does not return a Future from `setState`.

Quick social-profile returns reuse `InstantSwipePage.quick`; focused navigation
checks cover back-button completion, completed edge swipe and cancelled swipe.

Review posting flow (30 October 2026): `test/features/movies/companion_review_flow_test.dart` runs successful post and rejected-post/retry journeys using the real movie logging action, companion picker, review editor/API and Watch Plan recap. The shared fixture/journey is `patrol_test/support/companion_review_journey.dart`; the native wrapper is `patrol_test/companion_review_test.dart` (tag `companion-review`). Fictional Robin and Pan's Labyrinth are isolated from production. Assertions cover exactly one watch/review, linked watch ID, rating, title, spoiler preservation, visible retry feedback and retained draft, review-only recap without a diary note, and direct review edit. The existing `review-continuation` Patrol case additionally covers a real note alongside a review and a secondary rating-sync failure. Repeated Edit review taps are covered by the widget continuation test.

Focused native command: `scripts/test-patrol.sh -d <dedicated-simulator> --target patrol_test/watch_plans_test.dart --target patrol_test/companion_review_test.dart --tags 'review-continuation || companion-review' --no-record-video`. Do not use a real signed-in account or the user's active device; Patrol reinstalls the app. The 22 focused widget/contract checks pass against the isolated 148 app source.

Final native verification: both selected Patrol cases passed (2 passed, 0 failed, 0 skipped) on dedicated Flixie Profile Patrol simulator B49E1266-AB60-400F-B213-8AB3365CA331, including keyboard entry and background/return. Evidence: `output/aso-2026-10-30/patrol-review-verified.log` and `build/ios_results_1793395913041.xcresult`. All 22 focused widget/contract tests passed; targeted analysis reports no issues. No full regression suite was run.

Android verification of the same two review journeys also passed on dedicated Flixie_Patrol emulator-5554, including native keyboard text entry and background/return. Evidence: `output/aso-2026-10-30/patrol-review-android.log`. The pinned Android runner also executes the existing native widget instrumentation checks; those are not substitutes for the two named Dart journeys.

Android aggregate-run limitation: the runner returned exit 1 despite the two review journeys passing. Its XML records 15 instrumentation cases, 14 passed and one unrelated `AuthSessionPersistenceTest.sessionSurvivesProcessDeath` failure at line 20 because the general Patrol invocation supplied no required `authPhase` argument. That test belongs to `scripts/test-android-auth-session.sh` and requires its dedicated Firebase-emulator phase sequence. Its assertion was preserved; no test was skipped or weakened. Exact result archived at `build/releases/android/2.0.7-148/native-test-results.xml`. Do not describe the aggregate Android command as fully green.

## Release readiness audit — 31 October 2026

User confirmed all current app changes as the candidate scope: picker, title data,
signup attribution and startup/assets. iOS build 148 is the comparison baseline.
Full backend type checking and 845 tests passed. All 145 focused candidate tests,
30 separately approved release-mode foreground/account notification tests, and
8 native Watch Plan composer journeys passed. The three previous native composer
pumpAndSettle timeouts did not reproduce in the isolated checkout; no timeout
limit was increased. Static analysis across lib/test/patrol_test is clean.

The initial complete Flutter run had 2,684 passes and 148 failures across 50 files.
Several stale tests/fixtures were repaired and passed focused rechecks while that
run continued, so this is not a final immutable-candidate gate result. Do not call
the release ready. Remaining failures include notification environment assumptions,
visual baselines, stale profile/title/guest fixtures and behavior requiring triage.
No goldens were regenerated. Signed release artifact smoke checks are deferred
until the app-wide gate passes. No deployment or submission was performed by this
audit. A concurrent release build belongs to another chat and is not certified by
these results.

Evidence and the complete failure inventory:
`output/release-readiness-2026-10-31/release-readiness.md`.
Native result: `/private/tmp/flixie-readiness-candidate/build/ios_results_1793484832857.xcresult`.
The regression script keeps the two user-approved foreground/account notification
files in a separate release-setting invocation, with their coverage in
`coverage/lcov-notifications.info`; the normal tests retain emulator defaults.


## Release audit follow-up fixes — 31 October 2026

Supersedes the initial HOLD assessment above for the source test gate. The final
normal `scripts/test-regression.sh` run passed static analysis across lib/test/
patrol_test and all **2,832 tests with coverage** (9m20s). Backend's final CI gate
passed **846/846 tests**. No inventoried app source changed during the final run;
backend inputs were checked for drift after its gate.

Fixed guest actions opened from root sheets/imperative routes, local notification
account/navigation setup in emulator mode and accessible artwork-choice sizing.
Repaired isolated fixtures/current interaction assertions and reviewed seven
intended golden changes. The regression script is restored to its normal single
test invocation with emulator defaults; the temporary separate release-Firebase
notification invocation described above is no longer used. No tests were skipped.

Four native guest-diary and notification journeys passed in the isolated checkout
on the dedicated simulator. Earlier native Watch Plan composer coverage passed
eight journeys. Fastlane passed 22 tests/123 assertions and the iOS entry-point
guard passed. These results do not certify the concurrently produced signed
release binary; signed artifact/device smoke validation remains. No deployment
or store submission was performed.

Root causes, resolutions and evidence:
`output/release-readiness-2026-10-31/fix-report.md`. The original 148-case discovery
inventory is retained separately from the final passing logs.


## Rewatch reflections — 3 November 2026

Then & now adds an optional private step after the full watch form commits.
Focused validation: 30 Flutter checks, two backend owner/migration checks and
TypeScript/targeted Dart analysis passed. The shared native/widget journey in
`patrol_test/support/companion_review_journey.dart` uses actual movie detail
logging, companion selection, cinema, diary note, private reflection API and
reopened history against isolated fictional HTTP fixtures. It asserts one watch
write, separate reflection text, unchanged earlier rating/note, and no published
review. `patrol_test/rewatch_reflection_test.dart` passed 1/1 on the dedicated
Flixie Profile Patrol simulator; result `build/ios_results_1793747137120.xcresult`.
These are fixture/native UI checks, not live production API/database checks.
The additive migration was tested with PGlite; local fixture preflight passed,
but the local database has pre-existing migration drift so no bulk migration or
seed was applied. See `docs/rewatch-reflections.md` for rollout and preview.

7 November follow-up — full local app screenshots requested and captured.
`tool/run_watch_soon_local.dart` launches the normal main app (no mocked API
transport) against localhost, signing into fictional dev_watch_soon using the
local Firebase Auth emulator. The guarded backend
`scripts/seed-dev-watch-soon-auth.ts` now supplies that local login separately
from the database seed. Watchlist and Home screenshots are native iPhone
simulator captures at `design/watch-soon-2026-11-07/local-simulator/watchlist.png`
and `home.png`; both show database-backed Alien priority, with The Odyssey also
in Watchlist. Optional analytics was declined only in this dedicated preview.
Missing local Auth/Storage services were restarted while existing Firestore
remained running. Full initial build also compiled an unneeded Intel simulator
architecture; ARM-only XCODE_XCCONFIG_FILE avoided the remaining duplicate work.
The dedicated screenshot simulator remains open on Home. This follow-up changes
only local preview tooling/fixture setup; no release or production write.

## Saved-film Watchlist shortcuts — 7 November 2026

Implemented compact counted filters for New on your services (seven days), New
cinema releases (28 days, regional theatrical dates), and On your services.
Checks are on demand in batches of four. Provider history starts with a quiet
baseline, resets after preference/context changes, and requires distinct source
snapshots before confirming an arrival. Existing metadata caching can delay
discovery; this is not a historical backfill or a scheduled scanner.

Focused Flutter validation passed 53 tests, with additional screen-state checks
passing separately. The shared shortcut journey covers normal phones, narrow
phones at 2x text scale, and tablets. Ten backend policy/route/cache tests and
TypeScript typechecking passed, alongside targeted Dart analysis.

Native shortcut filtering passed 1/1 on the dedicated Flixie Profile Patrol
iPhone simulator: `build/ios_results_1794060835320.xcresult` (receipt verified).
The existing 400-title paging journey passed in the earlier combined run,
`build/ios_results_1794059877857.xcresult`. That combined run's shortcut test
failed, as did isolated receipts `1794060196625` and `1794060527491`: matcher
assertions inside an asynchronous HTTP fixture conflicted with guarded native
pumps. Fixtures now record requests and assert them in the test body; request,
filter, and saved-collection assertions remain intact. Earlier receipts are
retained rather than replaced.

The guarded local migration and fictional fixture were applied locally only.
The real local API checked five saved films: two on selected services, one new
service arrival, and one recent cinema release; zero notifications were created
with notification opt-in off. Alien's arrival history is explicitly synthetic;
Wildwood's UK theatrical date was verified from regional source data.
Actual native local-app capture:
`design/watchlist-updates-2026-11-07/watchlist-local.png`.

No full regression run, production migration, deployment, or store upload was
performed. The local preview remains available; unrelated background local-app
database errors are not certified by these focused feature checks.

### Watch Plan logging and Home follow-up — 8 November 2026

The frozen build 163 candidate passes 59 focused app cases covering early
logging for flexible/date/timed plans, editable shared actual dates, unknown and
separate dates, retained drafts after save errors, safe post-save refresh failure,
exact owned-entry review links, review retry/editing, solo location choices,
poster stacks, Home's three-card/total-count behaviour, avatar borders, account
guards and existing hub/detail routes. Responsive cases cover small/large phones,
tablet, landscape and increased text scaling. Scoped static analysis, the iOS
release guard and 22 Fastlane tests (123 assertions) pass. The full app regression
suite was not run.

Two native Patrol journeys pass on dedicated devices: iPhone logging an early
watch with rating/recommendation, writing a linked spoiler review, retrying a
rejected review and retaining exactly one watch entry; and iPad opening the Home
carousel/See all, adding a second film to the poster stack, and choosing solo
At home without shared-viewing or host controls. Successful receipts are
`/private/tmp/flixie-testflight-161/build/ios_results_1794163731460.xcresult`
and `build/ios_results_1794164414329.xcresult`. Earlier failed native runs are
retained; the review fixture needed explicit UTF-8 JSON headers so its intended
API rejection reached the app. Assertions were preserved.

Backend build/type checking and all 963 tests pass. Guarded fictional real
local HTTP/SQL journeys verify early logs, first actual-date projection, separate
personal dates, attendance/prompt exclusions and no writes to another person's
diary. Rerunnable local fixtures add early-watched and separately-watched plans.
No production fixtures or synthetic real-account notifications were sent.
Release evidence lives under `build/releases/ios/2.0.10-163/` and
`build/releases/backend/2026-11-08-watch-plan-logging/`.
## Save/log return journey (11 November 2026)

Focused checks live in `watchlist_save_feedback_test.dart`,
`watch_log_feedback_test.dart`, `home_personal_section_test.dart`,
`home_controller_test.dart`, `latest_diary_entry_test.dart`, and
`watch_soon_test.dart` under their owning feature test paths. They cover once-only
guidance after persistence, restart/account isolation, optional priority/retry,
actual and unknown dates, nullable diary refresh, stale response rejection, and
phone/tablet/landscape layouts at normal and doubled text sizes.

The fictional offline native journey is `patrol_test/film_guidance_test.dart`,
sharing `test/support/film_guidance_journey.dart` with the focused widget journey.
Run on a dedicated simulator with
`scripts/test-patrol.sh -d <test-device> --target patrol_test/film_guidance_test.dart`.
Patrol reinstalls its app. The journey checks confirmed-result presentation and
navigation with fictional data; it is not a production API end-to-end test.

`flutter test test/features/home/return_journey_capture_test.dart` renders genuine
widgets to `output/ui/return-journey/` for visual review. These are review captures,
not golden baselines. Preview annotations for diary/log states live in
`return_journey_previews.dart`; no API or account writes occur in those previews.

For manual local API testing, backend scripts `seed-dev-return-journey.ts` and
`seed-dev-return-journey-auth.ts` use the existing local-database and emulator
guards. First run the database script with `--dry-run`; then run it without that
flag and run the Auth script with the established `.env.local` development setup.
Fixture login: `dev_return_journey@example.invalid`, password `FlixieLocal1!`,
local emulator only. The fixed fictional account has Alien logged on 3 April 2026
and The Odyssey/Spider-Man saved. Scripts preserve existing fixture edits.
The existing `dev_watch_soon` fixture covers multiple explicit priorities.

Verification for this change: 126 focused app checks, four Flutter review captures,
two backend preview cases, scoped Dart analysis and backend type checking passed.
The new isolated iPhone Patrol journey passed. No full regression suite or golden
baseline regeneration was run. All simulators were then shut down at the user's
request. No development app was connected for hot reload; native validation used
a rebuilt test app. Local database fixtures were seeded successfully. Auth fixture
setup was attempted but the local emulator on 127.0.0.1:9099 was off; run its guarded
script after starting the normal local emulator. Nothing was deployed.

Manual testing follow-up, 11 November: restarted the local Firebase emulator stack,
completed the fictional Auth fixture and opened the full current app on
`Flixie Screenshots iPhone Current` (`D985FE77-51C0-43B7-A0E8-8D22B42BEDEC`).
`scripts/run-local.sh -t tool/run_return_journey_local.dart -d <simulator>` uses a
debug-only, localhost/emulator-guarded launcher to select this existing test
account. Home was visually verified with the real seeded Alien entry, its
3 April date, score and note, followed by the picker and saved Spider-Man/Odyssey
posters. First-save/log introductions were left untouched for the user to try.
The app and local emulators remain running for this manual session. No cloud
deployment or production data writes occurred.


Home available-now highlights (11 November 2026): run focused
`home_watchlist_selection_test.dart`, `home_watchlist_controller_test.dart`,
`home_watchlist_rail_test.dart` and `home_personal_section_test.dart` under
`test/features/home/`. Coverage includes regional release weighting, explicit
service inclusion, free/rental/purchase labels, upcoming/preorder exclusion,
stale context, bounded concurrency/timeouts, refresh, routing, accessibility
text, phone/tablet/landscape and stable loading height. Native illustrative
preview: `flutter run -t tool/preview_home_watch_now.dart -d <simulator>`;
its dated offers are fictional and confined to this entrypoint. The everyday
local account can instead use real metadata: in FlixieBE run
`NODE_ENV=development node -r ts-node/register scripts/seed-dev-home-watch-now.ts`
(after the return-journey seed). `--dry-run` checks identity/catalogue without
writes. The script refuses remote databases and other identities; reruns retain
existing saves, removals, viewing history and service preferences.


Home card polish and confirmed service-only scope (12 November 2026):
`home_watchlist_rail_test.dart` now covers horizontal browsing to the last card
and paid-only results offering See all without unqualified Home cards.
`home_watchlist_selection_test.dart` confirms paid-only and unselected services
(including unselected free offers) are excluded. Selected free offers remain
eligible. Guidance fixtures explicitly select their included service. The native
preview uses illustrative selected Netflix/Apple TV offers and a cinema example;
earlier rent/buy screenshots are superseded. Final scope/source evidence is in
`build/releases/ios/2.0.11-168/` and `output/home-watchlist-cards-2026-11-12/`.

Compact split Trending (12 November 2026): run
`test/features/home/compact_trending_carousel_test.dart` together with
`home_composition_journey_test.dart`, `trending_carousel_test.dart` and
`home_hero_card_test.dart` in that folder. Coverage includes narrow, large-phone,
tablet, landscape, light and large-text layouts; full poster fitting; one- and
two-card paging; dates without weekdays; save/trailer/detail callbacks; disabled
pending saves; retries; deduplicated watchlist/favourite states; own badge borders;
safe people sheets with separators only between rows; and account invalidation.
The shared Home journey additionally opens/closes the real friends sheet before
watchlist, film-detail and picker navigation. Its dedicated native run passed:
`scripts/test-patrol.sh -d B49E1266-AB60-400F-B213-8AB3365CA331 -t patrol_test/home_composition_test.dart`.
42 focused widget/journey/render cases pass across final runs and scoped analysis
is clean. Existing cinema/full-source renderers remain covered by their focused
carousel checks. Visual artifacts and logs: `output/compact-trending-2026-11-12/`;
`tool/compact_trending_render_test.dart` renders only new review artifacts, without
regenerating visual-golden baselines. Interactive offline Flutter previews live in
`compact_trending_previews.dart` under Home's presentation widgets. The real local
development iPhone also shows the updated split card and date.

Fictional database examples: after the return-journey and Home-composition seeds,
run `NODE_ENV=development node -r ts-node/register scripts/seed-dev-home-trending.ts`
in FlixieBE (first append `--dry-run` to check). It refuses non-local targets and
identity collisions, retains existing fixture edits and real-user activity, and
adds Jo watchlist-only, Robin favourite-only and Alex with both for Alien. Both
repeat runs and the real local membership service were verified. No production
data or backend deployment is involved.


People first Home activity: focused coverage lives in
`test/features/home/home_people_activity_test.dart` (all activity enum types,
responsive layouts, rating privacy and spoiler-safe excerpts),
`home_people_journey_test.dart` (review reveal, profile, list and plan navigation),
`test/profile_avatar_size_test.dart`, and the existing friend/community section
checks. The shared review journey also runs natively with
`scripts/test-patrol.sh -d <dedicated-device> -t patrol_test/home_people_activity_test.dart`.
The native journey uses fictional identity and mocked API I/O; it never seeds
or signs into a live account.

## Search/Profile loading and tablet activity — 24 November 2026

Six new `test/app/router/library_readiness_test.dart` checks pass against the
production router with a held fictional library: immediate search submission,
visible badged identity and independent Profile tabs, hydrated Taste reveal,
inline failure/retry, navigation back to Search, narrow/landscape/tablet layouts
and doubled text. Three `test/features/home/home_community_tablet_test.dart`
checks pass for equal-height mixed rating/review cells, aligned action rows,
visible section/column separators, spoiler withholding, existing links and large
text stacking without a trailing list divider. Existing Profile screen/controller,
auth recovery, lazy Stats/combined activity, Home preview and Home-to-games spacing
checks also passed. Old Profile fixtures explicitly model hydrated collections;
their user snapshots retain identity through notification-only updates.

Inspected light/dark widget renders in
`design/qa/library-readiness-2026-11-24/`. These use fictional activity and poster
placeholders, not live iPad captures. Both running local iPhone apps were hot
reloaded with no runtime errors. The iPad simulator was closed before attachment,
so a native post-change iPad capture is not claimed. No full regression suite,
golden regeneration, real account write or deployment was run for this change.

Native follow-up: after simulator controls recovered, Search and own Profile
were opened and visually checked on Flixie Profile Patrol. The temporary system
Open prompt was cleared. Profile retained its actual avatar badge border and
header, and Search showed its input/modes normally. Deliberately pending library
behaviour remains covered by the fictional held-request tests, not that already
hydrated native session. No account action was submitted.

## Home activity spacing — 28 November 2026

Reduced the shared activity preview's vertical padding from 8 to 4 logical
pixels, content/action gap from 16 to 8, and Friends/Around Flixie between-entry
separator extent from 24 to 16. Stacked repeated entries save 24 logical pixels
without changing typography, 72×108 full artwork, 40-pixel avatar images or
44-pixel minimum controls. Tablet pairs retain equal heights and aligned actions.

All **80 focused checks** pass across activity spacing, action layout, activity
types/privacy/spoilers, the games boundary, tablet layout and reaction journeys.
The new spacing fixture renders both actual Home sections with fictional Robin,
read-only mocked activity-state responses and placeholder portraits at 320, 402,
430, 844 and 820 widths, including doubled text and light/dark appearances.
Scoped analysis is clean. The initial run exposed an existing tablet assertion
that still expected internal action-row dividers; it now explicitly asserts no
internal or final divider and verifies the between-post separator's position.

Reviewed responsive widget captures in `design/qa/activity-spacing-2026-11-28/`;
these are isolated Flutter renders, not physical-device captures. The first
capture pass omitted the theme surface behind transparent entries; the fixture
now paints that surface and includes signed-in reaction controls. No golden was
updated. No running debug app was available for refresh. No full regression
suite, account write or TestFlight upload was performed.

Release follow-up: the user then requested TestFlight delivery. **2.0.12 (184)**
is independently verified VALID / IN_BETA_TESTING at 15:46:23 UTC on 28 November.
All 125 focused checks on the isolated 183-plus-Search/spacing candidate pass,
along with strict scoped analysis and release guards. The signed source differs
from 183 in only four runtime files; all 3,729 inputs remained unchanged through
signing/upload. Source, symbols, IPA and Apple receipts are preserved in
`build/releases/ios/2.0.12-184/`. No full regression or new native journey was run.

## F projection splash — 8 December 2026

User approved the upright, small-to-large F and continuous projection light,
followed by the existing wordmark beneath. Focused startup verification passes:
69 distinct checks across the main 67-case run, the added mid-intro Reduce Motion
case and the real-router projection journey. Follow-up shared-fixture/component
run: 23 passed (overlapping coverage, not 23 additional checks). Analyzer reports
no errors for the runtime, generator, fixture and changed test targets. Native
storyboard/Android XML parses. No full regression suite or golden update.

The intentional `tool/render_projection_launch_test.dart` export passes; a pixel
regression compares the iOS 88-point F with the first full-screen Flutter frame.
Small/large phone, tablet, landscape and doubled text are covered. Recovery pins
Retry/offline browsing; the compact error layout reflows below 650 points.
Cold/direct routing, one-time behavior, background pause and reduced motion are
checked. The production router fixture verifies Home remains independently usable
with held library, trending, recommendations and plan reads.

Initial native attempts exposed fixture assumptions: empty taste starts on
Trending, and the tablet navigation has an additional wordmark outside Home's
AppBar. The journey now explicitly selects For you and scopes the header check
to its AppBar. It holds recommendations until released and uses bounded frame
pumps so debug frame round-trips do not consume the library request's real
ten-second deadline. The live frame policy remains enabled during Patrol
discovery, switches to controlled pumping inside the test, and is restored on
teardown. Loading/ready, rail-height and navigation assertions remain intact.

### Home check and native follow-up — completed

The shared fixture's `GET /watchlists` response was an array, while Home expects
an object containing `movieWatchlistWithWatchedStatus` and
`showWatchlistWithWatchedStatus`. It now returns that contract from the fictional
user's data. The production-router check covers phone and tablet sizes on both
iOS and Android themes, requires a reachable For you control, checks loading to
ready, and rejects Home/plan error banners. Account writes remain forbidden.

All **38 focused checks pass** across projection widgets, projection routing,
startup handoff, Continue Watching placement, Home plan context, recommendation
actions and Watchlist opening. Scoped Dart analysis and `bash -n
scripts/test-patrol.sh` pass. These checks overlap the earlier startup run;
their counts are not additive.

The same `patrol_test/startup_handoff_test.dart` journey now passes natively:

| Dedicated test device | Result | Saved receipt |
| --- | --- | --- |
| iPhone simulator, iOS 27.0 | 1 passed, 0 failures | `iphone-home-final-direct.xcresult` |
| iPad simulator, iOS 26.5 | 1 passed, 0 failures | `ipad-home-final-direct.xcresult` |
| Android emulator, API 37.1 | 1 passed, 0 failures | `android-standard/` |

Each verifies intro removal, Home use with held independent reads, recommendation
loading and completion, stable saved-film rail height during hydration, Alien's
appearance, no error banners, and Search-to-Home navigation without replaying the
splash. Requests are fictional, mocked and read-only. Controlled test pumping
verifies behavior; it is not a frame-rate or startup-speed benchmark.

The standard Android wrapper now scopes instrumentation to Patrol's
`com.flixie.app.MainActivityTest`, preserving explicit caller filters. A mixed
instrumentation attempt had also invoked the separate native auth-session test
without its required phase arguments; that test retains its dedicated
`scripts/test-android-auth-session.sh` runner and unchanged assertions. The final
ordinary command passes without an external class-filter override:

```sh
scripts/test-patrol.sh -d emulator-5554 --target patrol_test/startup_handoff_test.dart --no-label
```

The existing Android AVD lacked installation space. The final run uses a separate
`Flixie_Startup_20261208` AVD with an 8 GB data partition; the existing AVD is
preserved. Earlier iOS attempts stalled before the test body. Restarting the
unresponsive Device Hub process and launching its executable directly recovered
the runner connection. Both final iOS runs use the rebuilt simulator bundle with
`xcodebuild test-without-building`, explicit destinations and parallel testing
disabled. Only dedicated simulators/emulators were used; no physical phone was
reinstalled.

Evidence: `build/verification/projection-splash-2026-12-08/`, focused logs under
`/tmp/flixie-projection-*.log`. `iphone-cold-launch.mp4` confirms the small native
F appears during the OS opening animation, before Flutter. The reviewed
`iphone-final-animation.mp4` and overview capture also show the upright growth,
projected wordmark and retained final composition inside Patrol. These debug
recordings provide visual evidence; the successful native journeys above supply
the completed behavior checks. The focused follow-up log is
`home-fixture-final-checks.log`, scoped analysis is `home-verified-analysis.log`,
and the final native logs and receipts are saved in the same evidence directory.
Earlier failures remain recorded separately and are superseded by those final
passes. No full regression suite, golden update or TestFlight upload was run.


## Home first-card loading — 13 December 2026

`test/features/home/home_first_cards_test.dart` and
`support/home_first_cards_journey.dart` exercise real Home with fictional HTTP
responses: the daily summary and fresh first Continue Watching card render while
full progress and optional details are held. The Watched action is enabled,
partial progress has no complete-list count, and releasing the background reads
restores access to the whole collection. Phone/tablet (2x text) share this
journey with `patrol_test/home_first_cards_test.dart`; run it on a dedicated
simulator using `scripts/test-patrol.sh -d <device> -t
patrol_test/home_first_cards_test.dart`. Fixtures forbid writes and reset caches;
no production seed is required.

121 focused candidate checks pass, with 1,061 backend checks. The unchanged
Home compact-friend-read assertion in `home_subscriptions_test.dart` also fails
against released build 201; its existing failure is retained in the evidence.
Patrol rejects `/` inside test descriptions: the first native attempt discovered
zero tests and does not count as success. The corrected native journey passes (one test, zero failures/skips); build
202 is VALID/IN_BETA_TESTING with internal-group access confirmed. Its receipt
and complete release checks live in `build/verification/home-first-cards-20261213/`
and `build/releases/ios/2.0.25-202/`.
