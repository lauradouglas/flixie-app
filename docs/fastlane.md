# Mobile deployments with Fastlane

## Faster loading — TestFlight 2.0.15 (191), 8 December 2026

Apple independently confirms **VALID / IN_BETA_TESTING** for build
`a2064760-b23b-4eef-ac40-c715b909d792`. Upload is COMPLETE without errors or
warnings and the tester notes match exactly. Home and Watchlist load their
independent data progressively; Continue Watching retains Watch soon priority,
and profile badges hydrate in the background. All 182 focused Flutter checks,
scoped analysis, signed app/widget safeguards and 3,786 frozen source inputs pass.
The verified 190/189 native wrapper, dependencies and artwork are preserved.
The public store version remains unchanged.

Backend `f1ecf9e` and all four recommendation indexes are verified live after
Azure's interrupted first startup recovered automatically. Temporary 503s were
observed during activation; the replacement process and subsequent health and
Trending 200 responses were checked independently of deployment completion.
All 1,005 exact-release backend checks pass. No release messages were sent.

The later Continue Watching action/loading polish is **not included in 191**.
Receipt: `build/releases/ios/2.0.15-191/release-readiness.md` and
`build/releases/backend/20261208-recommendations/release.json`.

## App Review submission 2.0.13 (189), 5 December 2026

At the user's subsequent request, selected the existing verified TestFlight 189
build for public version 2.0.13 and submitted it to App Review. Independent Apple
readback at 18:43:28 UTC confirms both the version and review submission are
**WAITING_FOR_REVIEW**, with **AFTER_APPROVAL** automatic release. All 48 approved
screenshots remain complete and ordered; both English locales use the verified
build's factual release notes, with other listing text preserved. This supersedes
the draft-only state recorded below; it does not claim public availability.

[App Review submission](https://appstoreconnect.apple.com/apps/6779375028/appstore/reviewsubmissions/ebad128b-7f21-4971-9e2f-0b50a7cec4a9).
Receipt: `output/store-submission-20261205/ios-verification.json`.

## Google Play submission 2.0.13 (189), 5 December 2026

Google accepted the release at **22:10:10 UTC**. Publishing overview confirms
**Changes in review**, production **2.0.13 (189) / Start full rollout**, and all
six UK/US screenshot-category changes. Managed publishing remains **off** for
automatic publication after approval. This is not a public-availability claim.

The signed Android candidate retains released Android 188's native wrapper,
dependencies and assets, adding exactly the four runtime changes and three
regression tests from verified iOS 189. All 69 focused checks, source hashes,
signature, bundletool, production manifest and native 16 KiB alignment checks
pass. The AAB, mapping and portable source are in
`build/releases/android/2.0.13-189/`.

All 48 screenshot exports use fresh Android production-widget captures from
that frozen candidate, fictional offline fixtures and the approved navy/purple
composition. The old Home reference is excluded: image 01 is Pick for me and
image 04 is The Odyssey. Both English locales cover phone, seven-inch and
ten-inch tablet layouts. Independent final API readback confirms all six groups
have eight images in the exact approved order, with matching source SHA-256;
bundle SHA-256 and both release notes match the verified local artifacts.
Other tracks, listing text, app icon and feature graphic remain unchanged.

Console batch uploads completed in a different order, caught before submission
and corrected through the API. The existing upload account already had production
release access but lacked **Manage store presence**, which is required to commit
screenshot changes. At the user's explicit approval, temporarily enabled that
permission for `com.flixie.app`, committed the verified edit, then immediately
removed it. Saved readback confirms the original six permissions are restored,
with no account-admin or account-wide access change. Future screenshot updates
need the same explicit access approval or an owner Console workflow; bundle-only
release access was already present. Google requires omitting the optional
`changesNotSentForReview` parameter for this app. The existing non-blocking
advertising-ID declaration warning was inspected; no declaration or native input
was changed by this release.

Artwork, validation and independent `ship` review:
`design/play-store/ready-to-upload-2026-12-05/`. Final receipts:
`output/store-submission-20261205/play-submitted.json`, `play-verification.json`
and `play-console-confirmation.json`.
[Google Play publishing overview](https://play.google.com/console/u/0/developers/8927337084708858516/app/4972167198388540739/publishing).

## App Store screenshots — uploaded to 2.0.13 draft, 5 December 2026

The user requested upload of the approved eight-screen navy/purple presentation,
including the fresh Odyssey film-detail replacement. Uploaded all 48 PNGs:
en-GB/en-US × 1206×2622 iPhone, 1320×2868 iPhone and 2064×2752 iPad. An
independent API process confirms every image COMPLETE without errors, exact
numbered order, matching source MD5, byte size and dimensions.

Live 2.0.12 screenshots were locked, so created editable 2.0.13 draft
`9baab8c8-fd7d-49cc-a0de-ab29d457495e`. It remains PREPARE_FOR_SUBMISSION,
with no build selected. The draft's localized text, previews and release policy,
and the full live 2.0.12 snapshot, match the pre-upload backups. This task did not
submit App Review, select/upload a binary, release publicly or send custom
notifications. Screenshots become public with an approved/released version.

The screenshot-only, resumable Spaceship upload checks the immutable PNG manifest
before each run. A transient UK iPad ordered-relationship readback required a
fresh read; it matched, and the resumed run reused the completed UK assets.
Final six-group verification passes. Source pack:
`design/app-store/ready-to-upload-2026-12-05/`. Upload tool, before/after backups,
draft creation and independent receipt:
`output/app-store-upload-20261205/verification.json`.

## Personal Watch Plan completion — TestFlight 2.0.13 (189), 5 December 2026

Apple independently confirms **VALID / IN_BETA_TESTING** at 14:09:15 UTC for
build `7d99f6ad-8e78-4b4b-8ae5-ae3a9d5c85b8`. Internal distribution completed
at 14:08:58. The COMPLETE upload receipt has no errors or warnings, and the
en-GB testing notes match the saved release copy.

The verified released 2.0.12 (188) source gains four runtime file changes:
personally logged or missed plans leave Home/Social previews and active counts,
remaining participants keep their own outstanding plans, and finished personal
plans remain accessible under Past. All other runtime, native, dependency and
artwork inputs match 188. Public 2.0.12 requires the new 2.0.13 version number.

All 69 focused candidate tests, strict scoped analysis, 22 release-tool cases
(123 assertions), the iOS release guard, strict app/widget signatures,
production entitlements and all 3,778 frozen source inputs pass verification.
The production main/Firebase/HTTPS API build uses Xcode 27.1 and iphoneos27.1.
No full regression suite, golden regeneration or new device test was run.

Apple accepted the binary before altool reported its known local resume-file
error. Distribution-only recovery finished the same accepted upload without
another binary transfer. Signed IPA, verified portable source, symbols, hashes,
testing notes and independent Apple receipts are retained in
`build/releases/ios/2.0.13-189/`. Public App Store version states match preflight.
This delivery is internal TestFlight only.

## Public store release 2.0.12 (188), 30 November 2026

Both signed builds include Flixie Picks on Home below In cinemas, Watchlist
filters and contextual guides, optional film check-ins, mixed film and TV
recommendations, individual TV season ratings, Search, signup and profile
improvements, and the refreshed icon. Both stores use the same release notes
in en-GB and en-US.

App Store Connect accepted build 188 for public review at 19:16 UTC.
The version and submission both showed **Waiting for Review**, with
automatic release after approval. The upload completed with zero warnings
or errors. Both locales retained eight iPhone and eight iPad screenshots.
[App Store Connect submission](https://appstoreconnect.apple.com/apps/6779375028/appstore/reviewsubmissions/85ef4fbf-809a-4c52-b41d-9ca0196e8249)

Google Play accepted the production release at 19:09 UTC. The Publishing
overview showed **Changes in review** with quick checks running, **Start full
rollout** for 2.0.12 (188) and managed publishing off. The bundle checksum on
the production track matched the signed AAB.
[Google Play publishing overview](https://play.google.com/console/u/0/developers/8927337084708858516/app/4972167198388540739/publishing)

All 180 focused Flutter checks and 993 backend checks passed. Azure deployed
the API at 19:05 UTC. Production had no pending migrations. GitHub’s default
branch points to the deployed commit `6497870`. Store receipts are in
`build/releases/store/2026-11-30-2.0.12/`. Each platform’s signed artifact,
source archive and symbols or mapping are under `build/releases/{ios,android}/2.0.12-188/`.
[Backend deployment](https://github.com/lauradouglas/FlixieBE/actions/runs/46489092627)

## Flixie Picks and film check-ins in internal TestFlight 2.0.12 (187)

Apple confirmed internal tester availability on 30 November 2026 at 17:43 UTC.
Build `90158192-01c5-40b7-9169-5780c0c7c7fd` was valid and in beta testing.
The upload completed with zero errors or warnings, and the en-GB tester notes
matched the submitted text.

Build 187 adds Flixie Picks and the two film check-in destinations to build
186. On signed-in Home, the Picks card follows In cinemas. The production
editorial API served the eight-film rewatch article during verification. The
API deployed the transactional Watchlist removal at 18:39 UTC. The scheduled
sender reads GitHub’s main branch. The production workflow and fixture result
are recorded in `build/releases/backend/2026-11-30-watchlist-check-in/production.json`.

All 116 focused candidate tests and 22 release-tool checks passed. The app
and widget signatures, production capabilities, all eight editorial posters
and 3,764 source inputs were verified. The signed IPA, debug symbols, source
archive and Apple receipt are in `build/releases/ios/2.0.12-187/`.

## Watchlist filters and contextual guides — TestFlight 2.0.12 (186), 30 November 2026

Apple confirmed internal tester availability at 02:23 UTC for build
`5971fabf-acaf-41ec-aae7-71755bb13326`. The upload completed with zero
errors or warnings and the en-GB tester notes matched the release copy.

The candidate starts from released build 185 and adds compact Watchlist
filters and on-demand guides for Watchlist, Diary, Lists, Watch Plans,
episode progress and Ratings & reviews. The TV and ratings guides describe
the show-level rating available in this build.

All 88 focused Flutter checks and 22 release-tool checks passed. The signed
app and widget, guide artwork, production entitlements and frozen source
archive were verified. The IPA, symbols, validation results and Apple receipt
are in `build/releases/ios/2.0.12-186/`.

## Search and activity fixes — TestFlight 2.0.12 (184), 28 November 2026

User requested this upload after confirming both Search bugs in TestFlight and
reviewing tighter activity spacing. Apple independently confirms **VALID /
IN_BETA_TESTING**, a COMPLETE upload without errors/warnings and exact en-GB
tester notes at 15:46:23 UTC. Build ID:
`30094d72-76ae-48af-8baa-48015e74dd17`.

Verified released 183 plus four runtime files: Search bypasses library readiness;
widget focus cleanup retains a valid Search tab location; shared Home activity
padding/action gaps and Friends/Around Flixie separator spacing are tighter.
The separate local Profile loading change is outside this build. Native wrapper,
artwork, dependencies and all other runtime files match 183.

All 125 focused candidate checks, strict scoped analysis, 22 release-harness
cases/123 assertions and the iOS guard pass. All 3,729 frozen source inputs,
strict app/widget signatures, production capabilities, version/build, approved
branding and source/symbol/IPA archives are verified. Xcode 27.1
(27A9275 / iphoneos27.1) was pinned before Bundler. No full regression or golden
update was run. No new physical-device verification is claimed.

Apple accepted the binary at 15:40:58 UTC; the uploader then reported its known
local resume-file error. Distribution-only recovery completed processing, notes
and internal distribution at 15:46:05 without re-uploading the binary. The first
sandboxed entitlement read also required an unsandboxed validation repeat; the
unchanged signed package passed. Initial diagnostics and final receipts remain
in `build/releases/ios/2.0.12-184/`.

Internal TestFlight only. Existing App Store versions are unchanged. No App
Review/external beta submission, Android/backend/schema deployment, listing
change or custom release message. Candidate:
`/private/tmp/flixie-testflight-search-activity-20261128`.

## Film Journal Home — TestFlight 2.0.12 (183), 24 November 2026

User requested TestFlight deployment after the approved C Home redesign and
activity separator correction. Apple independently confirms **VALID /
IN_BETA_TESTING**, COMPLETE upload and exact tester notes at 22:42:23 UTC.
Build ID: `fa5a89aa-94bb-4daf-8e88-5a9582cbb13d`.

The frozen candidate starts from verified released 2.0.11 (182), carrying the
reviewed Home presentation and tiny upward ie adjustment. It includes complete
portrait recommendations/challenges, Pro and larger-text reflow, quiet diary and
picker links, complete vertical Watch Plan rows and compact activity with only
between-entry separators. Existing routes, services, privacy, avatar borders,
progress/Undo and native wrapper/icon remain. Unrelated signup/library/season
work is excluded by the recorded overlay list.

All 169 focused candidate checks, strict scoped Dart analysis, 22 release-harness
cases/123 assertions and the iOS guard pass. Initial failures are retained:
preflight restored the requested divider-free activity footer in saved source
and removed two analyzer warnings without weakening assertions. Final app/widget
signatures, capabilities, wordmark, source/symbol archives and all 3,724 immutable
source inputs pass verification. No full regression or golden regeneration.

The first archive inherited Xcode 27.2 through Bundler and was withheld before
upload. Its artifacts remain under `unuploaded-xcode27.2/`. The unchanged source
was rebuilt with Xcode 27.1 (27A9275 / iphoneos27.1) enforced before Bundler,
unsetting inherited SDKROOT and TOOLCHAINS. For release wrappers, set
`DEVELOPER_DIR=/Applications/Xcode-27.1.app/Contents/Developer` on the process
invoking Bundler; assigning it only inside Ruby is insufficient when
`Bundler.with_unbundled_env` restores the original environment.

Internal TestFlight only; existing App Store version states remain unchanged.
No backend/schema deployment, external beta review, App Review submission,
Android upload, listing changes or custom release messages. Source, signed IPA,
symbols, notes, checks and Apple receipts: `build/releases/ios/2.0.12-183/`.
Candidate: `/private/tmp/flixie-testflight-home-journal-20261124`.

## Apple and Google review submissions — 2.0.11 (182), 14 November 2026

Apple: WAITING_FOR_REVIEW, manual release, submitted 2026-11-14T22:53:00.599Z. Submission ca71ea15-3b37-45a7-8d22-27df19757d21; exact build 02574c53-54e2-46a3-94db-e9fdf627c256. Precheck passed; both English release notes, existing 32 screenshots, listing and reviewer access preserved and verified.

Google: normal production-review edit 04852232634916796502 committed 2026-11-14T23:35:17Z. Exact server version code and bundle hash match; the independent committed track is completed with code 182 and all other tracks retained. Existing automatic publication after approval is unchanged. The commit refuses to cancel another in-progress review; changesNotSentForReview=false. Console review badge was not separately read.

The Android app uses all 1,043 shared app/asset inputs from immutable iOS 182 and the verified Android 164 native wrapper, plus its existing public Google configuration. Generated SDK/version local.properties and private signing files are excluded from portable source. Signing key matches prior production, bundletool/ZIP/manifest/16KiB native checks pass. The three selected Continue Watching/offline/Story journeys passed on dedicated Android API 37 / 16 KiB; The incidental Auth test required its dedicated phase harness and a bounded assertion that asynchronous preference writes reach disk before instrumentation ends. All five dedicated restart/logout phases then passed, preserving every original assertion and cleanup. Temporary test overlays were restored and all 3,793 source hashes rechecked. The initial failure and corrected harness evidence remain in bundle-verification.json and auth-harness-provenance.json. No real accounts or production test writes. Existing 331 focused app and 973 backend checks apply to unchanged app/API source. No full regression or golden regeneration.

Source archive, mapping, signed AAB, exact notes, native reports and receipts retained here; Apple evidence in build/releases/ios/2.0.11-182/app-review/. No new backend/schema/main promotion, ASO listing/screenshots or release messages. Initial build preparation restored the native wrapper and corrected the Flutter SDK path, with no app/runtime edits.


## Continue Watching speed and Home loading fixes — TestFlight 2.0.11 (182), 14 November 2026

TestFlight **2.0.11 (182)** is verified **VALID / IN_BETA_TESTING**, build `02574c53-54e2-46a3-94db-e9fdf627c256`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T19:18:17Z.

Continue Watching starts its summary before initial reveal, library hydration and optional profile refresh. Ready TV can render independently of diary while preserving explicit Watch soon priority. A bounded account/API-scoped saved summary supports return visits; cached progress stays read-only until fresh. Root account/activity clearing, mutation generations and distinct request scopes protect logs, Undo, removals and late replies.

The additive backend summary provides the actual first-unwatched released regular episode, season counts and supported capabilities. Fresh controls require no mount-time full-show read. Catch-up loads the catalogue lazily, and saving still checks fresh progress before any write. Existing partial outcomes, undated default, conditional Undo and older-server fallback remain.

The three original Home loading-layout failures are fixed without changing their assertions. Loading placeholders measure shared typography, wrapping and system scaling so the representative loaded card does not add another jump. All 331 focused candidate checks, fatal-info analysis, 22 release-harness cases/123 assertions and iOS guard pass. The fictional native fixture verifies lazy catch-up, five logs, Undo and cached/large-text states. Controlled actions timing improves4300→200ms; this is not a production latency estimate. Full app regression, Patrol and physical-device checks were not run.

Backend 034c7ff21b48b788f6b0ca6a7848338d250e5702 deployed first through https://github.com/lauradouglas/FlixieBE/actions/runs/43629381515; all973 backend cases and cloud build/test/deployment gates pass. Public health, progress-route authentication and existing capabilities pass. No schema or production fixture changes. No private production progress feed was read.

All 3,719 portable source inputs, immutable source/IPA/symbol artifacts, strict app/widget signatures, production capabilities, approved artwork and Xcode27.1 (27A9275/iphoneos27.1) are verified. Previous181 artifacts remain preserved. Unrelated workspace/native/assets and unfinished season ratings are excluded. Internal TestFlight only; no external/public beta, store submission, Android release or custom release messages. Store version states remain unchanged.

Evidence: build/releases/ios/2.0.11-182/, build/releases/backend/2026-11-14-continue-watching/, build/verification/continue-watching-speed-20261114/ and build/verification/home-loading-layout-20261114/.


## Home speed and offline follow-ups — TestFlight 2.0.11 (181),14 November2026

TestFlight **2.0.11 (181)** is verified **VALID / IN_BETA_TESTING**, build `2e2c82cb-1938-4db6-aadb-4c32089310ca`, with COMPLETE upload and exact tester notes. Verified 2026-11-14T17:08:27Z.

Home now starts the narrow Watch soon read at account readiness, restores an account/API-scoped presentation copy in parallel and shows a ready priority before diary/TV complete. Successful logs/removals, fresh-empty/denied responses, mutation revisions and account clearing protect the copy. The saved presentation copy accepts at most 100 titles / 64 KiB for seven days and contains no provider or social evidence. Existing offline-library limits and browse-only behaviour remain separate.

Watchlist highlights publish as qualifying metadata arrives within the existing 24-film / three-concurrent / eight-second limits. For you returns ready server results while optional taste ordering warms; it preserves exclusions and social reauthorization and does not asynchronously reshuffle displayed cards. Existing local timing spans contain bounded nonpersonal labels and introduce no new analytics events.

All completed local follow-ups since 180 are included: offline genre/Films/Shows filtering, selected-service included-offer highlights and the shared wordmark using unchanged approved theme artwork. No backend/schema/dependency/native/asset change is needed. Immutable180 source, IPA and symbols remain preserved; unrelated workspace/season-rating changes are excluded. Main differs only by the WatchSoonController membership proxy hunk.

222 focused candidate cases pass. The same three Home loading-layout assertions documented since 177 remain failing and unchanged; no new failures were found. Fatal-info scoped analysis, 22 release-harness cases/123 assertions and the iOS guard pass. The identical controlled slow-data harness improves first saved-cue visibility 3000→50ms and first qualifying watchlist data 3000→100ms; these are fictional Flutter-clock checks, not production or physical-device percentiles. Isolated native checks found no runtime errors. Native gestures/landscape/physical devices, Patrol and the full regression suite were not separately run.

All 3,713 portable source inputs, source/symbol/IPA artifacts, strict app/widget signatures, production capabilities, approved artwork and Xcode 27.1 (27A9275/iphoneos27.1) are verified. Internal TestFlight only: no external/public beta, store-review submission, Android release or custom release messages. Store version states are unchanged.

Evidence: build/releases/ios/2.0.11-181/ and build/verification/home-speed-20261114/.


## Offline Classic split and date-led diary — TestFlight 2.0.11 (180), 14 November 2026

TestFlight **2.0.11 (180)** is verified **VALID / IN_BETA_TESTING**, build `04b08cb3-3c81-444a-a70f-178f10fc0c02`, with a COMPLETE upload and exact tester notes. Verified 2026-11-14T15:32:42Z.

The approved offline-library redesign is delivered:

- Classic split watchlist cards preserve full 2:3 posters, share the largest natural content height, and offer local title search, film/show filtering and sorting.
- The film diary groups actual viewing days by month/year, separates unknown dates and opens the complete saved note, rating and companion context. Each companion keeps their own badge border. Rewatch labels require an earlier known viewing day in this copy.
- Cached provider summaries distinguish unknown, empty and wrong-region evidence. All saved offer types, dated region and freshness context remain available in local details.
- Saved-copy timestamps, refresh/progress and guarded local clearing live in a bounded sheet. Account/item changes re-resolve or dismiss open content. Larger text reflows navigation; phone/landscape/tablet layouts and both themes are covered.

49 focused cases, fatal-info scoped analysis, 22 release-harness cases / 123 assertions and the iOS release guard pass on the exact candidate. Actual Flutter captures and an isolated native iPhone disk-cache fixture were inspected. Native gestures/physical devices, Patrol and the full app regression suite were not separately run in this follow-up.

All 3,707 source inputs, source/symbol/IPA archives, strict app/widget signatures, production capabilities, approved artwork and Xcode27.1 (27A9275 / iphoneos27.1) are verified. The initial27.2 archive was stopped before export/upload after an inherited environment mismatch; the unchanged source was rebuilt with27.1 explicitly pinned. Immutable179 artifacts remain preserved. Only four runtime files and six focused test/fixture files overlay179; unrelated workspace/native/assets and unfinished season ratings are excluded.

Existing cache schema, retention and browse-only scope remain. No backend/API/schema/dependency change is needed. Internal TestFlight only; no external/public beta, store review submission, Android release or custom release messages. App Store version states are unchanged.

Evidence: `build/releases/ios/2.0.11-180/`.


## Vivid Purple icon selected for the next build — 14 November 2026

User selected **A · Vivid purple** from the gradient mockups. This supersedes
the dark-background icon preparation in the preceding same-day artwork task.
The exact official F is now #151522 on #BA94FF → #9552FF → #7534E8 (0/52/100%)
gradient. The iOS 1024px master is byte-for-byte the approved A mockup.

Updated `assets/brand/app-icon.svg`, shared Flutter icon, iOS default/dark and
legacy catalog rasters, Android legacy/round icons and separate adaptive
gradient/foreground resources. Themed/tinted and alternate Pip appearances,
splash artwork and wordmarks remain supported. The focused native renderer is
`scripts/refresh-app-icons.swift`; exports and verification are under
`output/flixie-vivid-purple-app-icons-2026-11-14/`. All 38 PNG and vector/layer
checks pass; Apple icon catalog compile and Android API-36 resource compile/link
pass. No full app/Patrol suite, launcher installation or binary upload required
or performed for this asset change.

Include **Vivid Purple**, not the earlier same-day charcoal icon, in the next
frozen release candidate/cache overlays. Uploaded TestFlight 179 still has its
previous icon. The prepared Apple 2.0.11 UK/US search-artwork assignments remain
staged for the future submission; no review/release or Google listing write by
this selection task.

## Search artwork staged and icon background prepared — 14 November 2026

User explicitly requested uploading the approved larger no-Pip search creative
for the next submission, then matching the F icon background to the current app
background. Created the next editable **2.0.11** App Store version (production
2.0.10 remains Ready for Distribution), leaving **Prepare for Submission** and
manual release selected. No build is attached and no review submission was made.

Uploaded the 1920×1280 RGB PNG from
`design/app-store/creative-assets/discovery-friends-no-pip-2026-11-14/v2-larger/flixie-search-results.png`
(SHA-256 `f771d5353e125b7be34b5ad2314d638893136282460a9d081d0d48dd3d4235b5`).
Apple asset `f0c00019-4150-8db4-801d-0fd3e2bbd357` finished processing and is eligible
for Search Results. Replaced the previous UK draft assignment and explicitly
assigned the same image to US; each shows one Search Results asset and saved
state. Apple's actual UK/US iPhone previews show the enlarged composition;
screenshots and verification are in the sibling `apple-upload/` directory.
The asset is staged for review with the future release, not independently sent
for review or published. Existing header, descriptions and screenshots retained.

F launcher icons now use **#151522**, matching `FlixieColors.background`, with
unchanged lilac F paths. Shared SVG/Flutter source, iOS default/dark and legacy
rasters, Android default/round and adaptive backgrounds are refreshed. Tinted
and alternate Pip icons and splash assets are preserved. Native renderer:
`scripts/refresh-app-icons.swift`; exports/38-file verification:
`output/flixie-current-app-icons-2026-11-14/`. Apple's focused icon catalog compile
passed (nonfatal sandbox CoreSimulator/log warnings). Include these assets when
freezing the next release; frozen/uploaded 179 has the earlier icon. This task
did not upload a binary, select a build, submit/release an app, or update Google.

## Sharing, badges and Watch Plan feedback — TestFlight 2.0.11 (179), 14 November 2026

TestFlight **2.0.11 (179)** is verified **VALID / IN_BETA_TESTING**, build `bdffd31a-5b1d-4c70-9869-984536468c6f`, with a COMPLETE upload and exact tester notes. Verified 2026-11-14T10:38:58Z.

The three approved fix batches since 178 are included:

- Share-to-friend and group composers resize their scrollable viewport above the keyboard, preserving the selected recipient, message draft and each person's own avatar border.
- Watched-film milestone coins share the other profile badge chips' size/alignment and wrapping row. Tapping any displayed tier explains its threshold, distinct-film rule and lifetime award. Own/friend profiles and existing customisation remain supported.
- Existing Watch Plan date/time and location editors explain notification consequences with Send suggestion; solo plans use Save suggestion. Verified saves show brief completion feedback, and unchanged edits do not send another update. Proposals retain the existing organiser-confirmation semantics. Errors and account changes do not claim success. Adaptive editor scrolling preserves focus and keeps actions reachable with the keyboard and larger text.

129 focused checks pass on this exact frozen candidate, including sharing, badge selection/explanation, profile header and Watch Plan creation/editing/logging/header cases. Fatal-info scoped analysis, 22 release-harness cases / 123 assertions and the iOS release guard pass. Implementation evidence contains actual Flutter component renders in both themes, phone/tablet/landscape, doubled text and simulated keyboard states. No native keyboard/Patrol/full-regression run or hot reload is claimed; no development app was connected. Three unrelated baseline Home-loading assertions documented for 178 are inherited, without modifying assertions or rerunning that unrelated suite.

All 3,701 source inputs, source archive, strict app/widget signatures, production capabilities, approved branding and Xcode 27.1 (27A9275 / iphoneos27.1) are verified. Immutable 178 artifacts are preserved; its verified cache was reused with exactly ten runtime overlays and three focused test files. A mechanical super-parameter cleanup affects only a new test fixture. Unrelated workspace and unfinished season-rating changes remain excluded.

No new backend/API/schema change is needed. The existing backend rollout from 178 remains in place. App Store versions are unchanged. Internal TestFlight only; no public/external beta, App Store review submission, Android release or custom release messages.

Evidence: `build/releases/ios/2.0.11-179/`.


## Home polish and three-friend context — TestFlight 2.0.11 (178), 13 November 2026

TestFlight **2.0.11 (178)** is verified **VALID / IN_BETA_TESTING**, build `019585eb-eaef-4a83-bcfd-542512a73a9b`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T23:51:00Z.

All five approved Home refinement batches since verified 177 are included:

- For you shows up to three slightly overlapping real friends beneath Why this pick, with each person's own badge frame, compact count labels and the full individual context available on tap. The reason text uses shared compact metadata typography; score privacy and viewer changes remain guarded.
- The complete 2:3 poster is inset with rounded edges and starts at the title's top edge. The full-width action divider is removed and buttons follow the content naturally. Larger text reflows without losing content.
- Continue Watching puts All (N) at the heading's right, reflowing for narrow/larger text while retaining its lazy root-safe all-shows sheet. Home section gaps are tighter, including the recent diary; progress appears once according to priority.
- Activity cards use less space above and below the icon-only reaction/post-link row. Both actions retain at least 44px touch targets and their left/right placement, comments, privacy and existing navigation.
- For you and Trending reserve only the visible page's height, including the taller of a visible tablet pair. Natural-height neighbouring pages prevent overflow during short/tall swipes. Trending resets safely when column count changes; For you arrows retain explicit 44px targets.

244 focused cases pass on the exact frozen release candidate, plus 9 additional
Home cases. Three pre-existing HomeSavedFilmRail loading/animation assertions
remain unchanged from released 177; original assertions and comparison logs are
retained. Scoped fatal-info analysis, iOS release guards and 22 release-harness
cases / 123 assertions pass. Existing implementation evidence includes actual
Flutter renders in both appearances, phone/tablet/landscape and larger text,
plus six dedicated short/tall swipe and resize regressions. No full app regression,
new Patrol/native simulator run or hot reload is claimed; no app was connected.

All 3,697 source inputs, archive contents, strict app/widget signatures,
production capabilities, approved branding and Xcode 27.1 (27A9275 /
iphoneos27.1) are verified. The immutable 177 artifacts are retained. Its candidate
cache was reused in place with ten approved runtime overlays; unrelated workspace
and unfinished season-rating changes are excluded.

Backend 0965b0279f5f5b11c48775e7743fe1c71ca340f4 is deployed and verified through https://github.com/lauradouglas/FlixieBE/actions/runs/43527776162.
Home returns a third optional friend endorsement; existing score caps, source
privacy filters and solo Pick's two-person response remain. All 973 backend cases,
type checking/build, workflow gates, public health/authentication and existing
episode capabilities pass. No schema or production fixture changes. The workflow's
private backup was retained and not downloaded. Main remains unchanged. Positive
contract checks use the exact deployed source and isolated tests, with no real
production feed read.

App Store versions are unchanged. Internal TestFlight only; no external beta,
public store submission, Android release or custom release messages.

Evidence: `build/releases/ios/2.0.11-178/` and
`build/releases/backend/2026-11-13-home-three-friends/`.


## Home refinements — TestFlight 2.0.11 (177), 13 November 2026

TestFlight **2.0.11 (177)** is verified **VALID / IN_BETA_TESTING**, build `e8885dea-33c1-414e-80ff-6cf5b796d7ab`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T22:01:39Z.

All four approved Home batches over verified build 176 are included:

- Watch soon uses Classic split, larger clickable full portrait artwork, compact truthful availability, a quieter options menu and clear Watch options / Log watch actions. Removing the priority preserves the saved film.
- For you keeps its Classic split styling with one main reason beside the poster and compact friend evidence below. The bounded Why this pick sheet retains all supplied reasons and each friend's original context and own avatar badges. Live rating privacy and account changes remain guarded.
- Friends and Around Flixie activity cards have 12px padding on every side; icon reactions and post links retain their touch targets and alignment.
- Continue Watching places next-episode and catch-up actions together when full labels fit, reflows with larger text, tightens the season summary and aligns the menu with the first title line. Pending controls keep stable widths; next, catch-up, Undo and account safety remain.

204 focused checks pass on this exact frozen candidate, plus 9 additional Home
checks. Three existing HomeSavedFilmRail loading/animation assertions reproduce
on unchanged released 176 and are retained with baseline evidence; no assertions
were weakened. Scoped fatal-info analysis, iOS release guards and 22 release
harness cases / 123 assertions pass. Implementation captures cover both themes,
small/large phones, tablets, landscape and doubled system text, including dense
recommendations and pending actions. No full app regression, new Patrol run or
simulator installation is claimed; no development app was connected for hot reload.

All 3,694 source inputs, archive contents, strict app/widget signatures,
production entitlements, approved branding and Xcode 27.1 (27A9275 /
iphoneos27.1) are verified. The candidate cache was reused in place with nine
runtime overlays. Unrelated workspace and unfinished season-rating changes are
excluded; immutable earlier release artifacts remain available.

The first local package check could not parse entitlement output in the default
sandbox/toolchain environment. Repeating verification with the approved Xcode
27.1 environment outside the sandbox passed every check on the unchanged IPA.
The initial log and recovery record are retained.

The existing backend 592269ddc0347aa3bbb2e260e4ebbad539b2354d is already live
and main was synchronised in the previous task. This release needs no new backend
or schema deployment. App Store versions are unchanged. No external beta, public
store submission, Android release or release-status messages.

Evidence: `build/releases/ios/2.0.11-177/`, including the preserved implementation
captures, validation logs, exact source archive, IPA and dSYMs.


## Watch Plans and iPad backdrops — TestFlight 2.0.11 (176), 13 November 2026

TestFlight **2.0.11 (176)** is verified **VALID / IN_BETA_TESTING**, build `2ff7544e-5c9e-4556-9091-66f629243f5e`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T17:34:09Z.

Shared-viewing headers are transparent, with the backdrop behind navigation
and status chrome. The hub's consistent portrait plan cards show all supplied
companions and their individual avatar borders, plus an actual watched date or
a truthful date-unsure status. Original planned dates remain history. Returning
from an earlier plan refreshes its account-owned summary. Home and Social share
the actual-date projection. Each person still records their own watch.

On tablet-sized windows, spare page height belongs to the backdrop. Film artwork,
title and avatars align at the header bottom, just above Shared viewing. Cards
retain natural heights, long content and larger text scroll normally, and phones
and missing-artwork cases keep their natural header. Build 175's Home, diary,
Continue Watching, For you, Story reactions and offline browsing are retained.

119 focused checks pass on the exact frozen candidate; scoped fatal-info static
analysis, iOS release guards and 22 release-harness cases / 123 assertions pass.
Implementation evidence includes native iPhone and iPad list/header captures,
final iPad height/alignment confirmation, both-theme and doubled-text component
checks, landscape, long notes, actual/unknown dates and guarded navigation. Seven
existing older page-fixture failures reproduce unchanged on frozen 175; original
assertions and baseline comparison are retained. No full app regression or new
Patrol run is claimed. A local Home-startup database-error log and native launch
recovery remain documented in the implementation evidence; verified plan screens
had no Flutter runtime errors. The temporary iPad used for checking was removed
after the user left; original devices, fixtures and screenshots are retained.

All 3,687 source inputs, source archive contents, strict app/widget
signatures, production entitlements, approved branding and Xcode 27.1 (27A9275 /
iphoneos27.1) are verified. The existing 175 candidate/cache in its 174 path was
reused with eight approved runtime overlays. Unrelated workspace and unfinished
season-rating work are excluded. Immutable earlier releases are retained.

Backend 592269ddc0347aa3bbb2e260e4ebbad539b2354d was deployed first through https://github.com/lauradouglas/FlixieBE/actions/runs/43468511972.
Its 972 local regression cases, build/type checks and all required workflow gates
pass. Public live health, authentication and retained episode capabilities pass.
Only the compact linked watchedAt projection and its test changed. No new schema
or migration, production fixture, authenticated test write or main promotion.
No private account/backup/journal export was needed to verify this rollout.

App Store versions are unchanged. No external beta, public store submission,
Android release or release-status messages. Evidence: build/releases/ios/2.0.11-176/
and build/releases/backend/2026-11-13-shared-viewing-dates/.


## Home polish — TestFlight 2.0.11 (175), 13 November 2026

TestFlight **2.0.11 (175)** is verified **VALID / IN_BETA_TESTING**, build `12e0857b-28ed-4da6-a96d-efbdff6dc9f2`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T15:25:45Z.

Recent diary uses Home's themed surface, actual viewing dates, optional scores
and expandable private notes. Watches from today and the preceding 13 local
calendar days receive the full preview; older, future or undated entries use a
compact diary shortcut. Diary navigation and account guards are preserved.
Continue Watching appears once: a single leading show with See all when it owns
the top slot, or the full lower section when Watch soon owns the top. Next-episode,
catch-up and Undo remain supported. Friends and Around Flixie activity cards use
the same surface colour, preserving icon-only left reactions and right links.
Watch Plans has a contextual New plan heading action near social content instead
of an isolated outlined button. Existing composer, plan cards and error recovery
are preserved. Build 174's Classic split For you and offline browsing remain.

160 focused app checks, scoped fatal-info static analysis, iOS release guards and
22 release-harness cases / 123 assertions pass on the exact frozen source. The
implementation evidence includes small phones, tablets, landscape, doubled text,
both themes, date boundaries/resume ageing, note expansion, real Home priority
and composer navigation with isolated fictional HTTP fixtures. Three existing
watchlist loading/animation assertions also fail on unchanged build 174; original
assertions and both logs are retained. The earlier subscription failure remains
documented with 174. No full regression or new Patrol/native iPad run is claimed.
The development app was refreshed during implementation and runtime errors were
clear. Native accessibility confirmed the recent diary fields and extra shows;
a complete native diary-card screenshot was not obtained.

All 3,679 source inputs, archive contents, strict app/widget signatures,
production entitlements, exact approved branding and Xcode 27.1 (27A9275 /
iphoneos27.1) are verified. The verified 174 candidate/cache was reused in place
with ten approved runtime overlays; immutable 174 release artifacts are retained.
Unrelated working-tree and unfinished season-rating changes are excluded. The
guarded local recent-diary seed is not a backend rollout or production fixture.
No backend/schema deployment, external beta, public store submission, Android
release or release-status messages. App Store versions are unchanged.
Evidence: build/releases/ios/2.0.11-175/.


## Classic split For you — TestFlight 2.0.11 (174), 13 November 2026

TestFlight **2.0.11 (174)** is verified **VALID / IN_BETA_TESTING**, build `bcfd9f64-81c2-4d6c-8880-647cff22171c`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T13:12:20Z.

Classic split + Clear actions replaces Home's For you poster tiles with framed
portrait artwork, supplied taste reasons, wrapping titles and direct Save/Saved,
Already seen/Log again, Not interested/Undo and Details actions. The selected
page alone receives impression keys. Larger text reflows artwork and controls;
wider screens can show two cards. The previously approved single-row Story
footer keeps icon-only emotes at the left and content links at the right.

100 focused app checks and 22 release-harness cases / 123 assertions pass. Scoped
static analysis and release guards pass. Both dedicated native iOS journeys pass.
The first native For you attempt revealed a test helper scrolling the horizontal
pager while trying to expose an action; the helper now scrolls Home vertically,
and its widget and native reruns pass. No production runtime workaround was added.
Apple's uploader reported success, followed by a local missing resume-file error.
The existing upload was completed through distribution-only API calls without
re-uploading the binary; Apple's final COMPLETE receipt is verified separately.
The Home subscriptions test still expects zero compact Trending friend reads;
unchanged build 173 also returns [13,14]. Both failing logs are preserved and its
assertion was not weakened. Existing startup failures documented with 173 remain
outside this focused change. No full regression or native iPad run was performed.

All 3,671 frozen inputs, source archive contents, strict app/widget
signatures, production entitlements, exact approved branding and Xcode 27.1
(27A9275 / iphoneos27.1) are verified. Source is based on verified build 173 with
five scoped runtime overlays. Unrelated working-tree and season-rating work is
excluded. No backend/schema rollout, production fixtures, external beta, public
store submission, Android release or release-status messages. App Store versions
are unchanged. Evidence: build/releases/ios/2.0.11-174/.


## Home refinements and offline browsing — TestFlight 2.0.11 (173), 13 November 2026

TestFlight **2.0.11 (173)** is independently verified **VALID / IN_BETA_TESTING**, build `941d0cd3-5948-4b0a-b4e8-f5d6b62b11a6`, with COMPLETE upload and exact tester notes. Verified 2026-11-13T10:36:37Z.

Includes poster-led equal-height Home watchlist cards with compact title,
availability and CTA spacing; matching Trending surfaces and balanced Continue
Watching padding; the bounded You’re up to episode chooser; consistent icon-only
Story reactions with trailing content actions; and browse-only offline watchlist,
film diary, bounded posters and dated/country-specific provider details.

179 focused app checks and 22 release-harness cases / 123 assertions pass on the
frozen candidate. Scoped fatal-info static analysis and release guards pass.
Three implementation-time native iOS journeys and the later poster-layout native
hot reload/visual inspection are retained as evidence; no new native iPad run.
Two pre-existing startup assertions also fail on unchanged build 172 and remain
documented without weakening them. Signed app/widget versions, strict signatures,
production entitlements, approved branding, exact source archive and all 3,668
source inputs are verified. Xcode 27.1 (27A9275 / iphoneos27.1) was used.

The initial agreement block cleared after the user accepted the agreement.
The default-Xcode attempt was stopped before packaging/upload; the supported
archive and exact artifact hashes are retained. Unrelated working-tree and
unfinished season-rating work stays excluded. No backend/schema rollout,
production fixtures or test writes, App Store review, external beta, Android
release or release-status messages. App Store versions are unchanged.

Evidence: `build/releases/ios/2.0.11-173/`.

## Home action parity and preloading — TestFlight 2.0.11 (172), 12 November 2026

TestFlight **2.0.11 (172)** is independently verified **VALID / IN_BETA_TESTING**, build `3bbc2dc8-3eaa-4320-9406-16550bb992e7`, with COMPLETE upload and exact tester notes. Verified 2026-11-12T19:42:20Z.

Includes preloaded For you/Your watchlist inspiration, retained tab state and
hidden-impression protection; compact availability beneath wrapping film titles;
separate accessible cinema links using the escaped film-name Google showtimes
query; visible per-film watchlist state, save and Options with Already seen and
Not interested/Undo; lower Continue Watching next/catch-up/Undo cards, bounded
previews and lazy remaining-show access; and direct Pip reactions on friend and
public Story cards, shared with full posts, with retry/account guards.

Each actor's avatar border, film-rating privacy, spoilers, comments, list/profile
navigation and first-save/log guidance are preserved. Fixed-length friend
previews now survive safety-filter notifications. Existing backend 38f2fcdb
supports these endpoints; no new backend rollout, migration or production fixture.

105 focused checks pass on the frozen candidate. Three dedicated iOS
journeys pass: Story reactions/review/profile, lower Continue Watching next,
catch-up and Undo, and real Home recommendation logging/options/feedback/Undo.
All 3,650 portable source inputs remain unchanged through signing and
upload. The source archive, strict app/widget signatures, release main/API,
production entitlements, approved opening assets and artifact hashes pass.
Unrelated working-tree and unfinished season-rating work remains excluded.
Internal TestFlight only; App Store versions unchanged, no external beta, Android,
production test writes or release messages. Initial failures and final checks are
retained as release evidence. See verification-summary.json for analysis and
visual verification detail.

Evidence: `build/releases/ios/2.0.11-172/`.

## Story cards and Continue Watching — TestFlight 2.0.11 (171), 12 November 2026

TestFlight **2.0.11 (171)** is independently verified **VALID / IN_BETA_TESTING**, build `91ec26ea-469f-4c4b-a13e-84f773e65f19`, with COMPLETE upload and exact tester notes. Verified 2026-11-12T18:03:31Z.

Includes Story cards for all sixteen activity types, actor-specific avatar borders,
clearer supplied ratings, spoiler-safe reviews, four-poster lists and existing
profile/post/list/plan/conversation routes. The final activity-to-games gap is
smaller. The Home picker uses its small shuffle icon, and empty Trending friend
footers are vertically centred. Continue Watching supports the next confirmed
released episode, bounded multi-episode catch-up across seasons, explicit optional
viewing dates, partial outcomes and revision-guarded Undo.

Backend `38f2fcdbddce657f6b8ebe5dafba11da2544e24e` is the exact successful deployment workflow revision.
New public show capabilities, health and authentication gates pass. No schema
change, production fixture or authenticated production test write. Existing Watch
Plan and four-poster fixes are retained; main is unchanged. Workflow: https://github.com/lauradouglas/FlixieBE/actions/runs/43270244246.

106 focused Flutter checks, two previously completed dedicated native journeys,
22 release harness cases / 123 assertions, release guards and all 971 backend
tests pass. Native behavior files match the frozen overlays; final spacing has
focused layout and simulator visual verification. Scoped analysis has no errors
or warnings and retains three informational brace-style findings. Initial test
invocation/environment failures are retained alongside successful verification.
All 3,639 source inputs remain unchanged through upload; all 73 native
inputs and the approved opening/artwork are retained from 170. Strict signatures,
app/widget versions, production entitlements, source archive and artifact hashes
are verified. Unrelated working-tree and unfinished season-rating work is excluded.
Optional private diagnostic-journal export was blocked by automatic approval
review because of potential operational-data disclosure and was omitted. Public
checks verify live behavior; the exact worker startup marker was not inspected.
Internal TestFlight only; App Store versions unchanged, no external beta, Android
release, main promotion or release messages.

Evidence: `build/releases/ios/2.0.11-171/` and `build/releases/backend/2026-11-12-episode-quick-actions/`.

## Home list-poster backend rollout — 12 November 2026

Backend **794ce4751c202e41b3603350b86a4c6f055fc09b** is deployed by successful
[workflow 43227595577](https://github.com/lauradouglas/FlixieBE/actions/runs/43227595577).
The live startup marker confirms that exact revision; health, public feed and
signed-in API authentication gates pass. TestFlight **2.0.11 (170)** already
supports four distinct list posters and needs only a Home refresh.

Friend/public list artwork is bounded, skips missing/duplicate posters and retains
counts, own avatar badges and visibility/block checks. Read-only personal-list
metadata grants no editing rights. Starts from deployed d706d3b5 and preserves the
Watch Plan fixes. All 967 backend checks pass locally and in GitHub; build/type
checking and real local SQL checks pass. The private backup succeeds, no migrations
are pending and the legacy referral step changes zero codes. No production fixtures,
main promotion, app upload, store change or release messages. The public live
sample contains no list activities; four-poster SQL assertions use existing fictional
local fixtures. Evidence: `build/releases/backend/2026-11-12-home-list-posters/`.

## Home, Pip and people-first activity — TestFlight 2.0.11 (170), 12 November 2026

TestFlight **2.0.11 (170)** is independently verified **VALID / IN_BETA_TESTING**, build `ea47af77-8b83-4e62-b373-51f9e25164ee`, with COMPLETE upload and exact tester notes. Verified 2026-11-12T13:14:18Z.

Complete approved Home composition, compact Trending with friend signals, cinema/
streaming labels, four-finger Pip builder and activity-specific People first cards.
Public lists open read-only on the existing API; optional backend poster enrichment
remains local. Released 169 is the base; approved opening/native inputs retained.
Unfinished TV season-rating work remains outside release.

105 focused checks, scoped analysis, iOS release guards and the dedicated native
People first journey pass. 3,627 inputs are unchanged through upload. App/
widget versions, strict signatures, production capabilities, App Group, CRC,
exact wordmark/Pip assets and source/artifact hashes pass. Internal TestFlight
only; no backend, schema, App Review, external beta, Android or release messages.
Evidence: `build/releases/ios/2.0.11-170/`.

## Trending description removal — TestFlight 2.0.11 (169), 12 November 2026

TestFlight **2.0.11 (169)** is independently verified **VALID / IN_BETA_TESTING**, receipt `e6be5dff-772e-4eb5-bf27-46ec7221ae63`, with exact tester notes and COMPLETE upload. Verified 2026-11-12T10:14:27Z.

Trending now omits synopses on phone/tablet/guest Home. Artwork, metadata, friend
activity and actions remain; shared cinema and full detail descriptions are retained.
The matching loading skeleton is shorter. Includes all approved 168 Home cards,
selected-services/cinema-only picks and exact opening artwork.

44 focused checks, scoped analysis and release guards pass. Native iPhone hot reload
and screenshot confirm the compact card. All 3,601 inputs match through upload;
six presentation files change from 168. App/widget 2.0.11 (169), strict signatures,
production capabilities, App Group, ZIP CRC and source/artifact hashes pass. Internal
TestFlight only. Evidence: `build/releases/ios/2.0.11-169/`.

## Home film cards and services-only picks — TestFlight 2.0.11 (168), 12 November 2026

TestFlight **2.0.11 (168)** is independently verified **VALID / IN_BETA_TESTING**, receipt `a6519bea-83bc-4c98-af32-3c94dddb9558`, with exact tester notes and COMPLETE upload. Verified 2026-11-12T01:04:02Z.

Larger rounded portrait cards, clear film titles and coloured watch-option labels.
The user confirmed selected services and cinemas only; paid-only and unselected
offers are excluded, with See all available when no matching picks are confirmed.
44 focused checks, scoped analysis, release guards and native phone/tablet visual
checks pass. Label contrast is at least 4.95:1. The exact approved opening is retained.

All 3,601 inputs are verified through upload, including four changed Home runtime
files. App/widget 2.0.11 (168), strict signatures, production entitlements, App Group,
ZIP CRC and artifact/source hashes pass. Verified 167 artifacts remain intact while
its disposable native cache is reused. Internal TestFlight only; no backend or store
submission. Evidence: `build/releases/ios/2.0.11-168/`.

## Home watch-now highlights — TestFlight 2.0.11 (167), 12 November 2026

TestFlight **2.0.11 (167)** is verified **VALID / IN_BETA_TESTING**, receipt `44beebb3-e990-49e0-a6e7-7bed658c50d1`, with exact tester notes and COMPLETE upload. Verified 2026-11-12T00:17:35Z.

Three Home picks use regional availability and prioritise recent cinema/digital releases.
Offers are labelled by service/free/rent/buy; cinema requires checking showtimes. Loading
stays independent of the Home opening, with wider scrolling cards for accessibility text.
Verified 166 is the base, preserving the exact approved lettering and opening handoff.
Only six Home runtime files change. No backend contract, schema or deployment.

43 focused checks pass; scoped analysis and iOS release guards pass. Native phone dark/light
and large text, iPad and 2× text inspected. App/widget versions, strict signatures, production
capabilities, App Group, ZIP CRC, source/archive and artifact hashes verified. All 3,600 inputs
stay unchanged through upload. Internal TestFlight only. Artifacts, sources, symbols and
receipts: `build/releases/ios/2.0.11-167/`.

## Opening correction — TestFlight 2.0.11 (166), 11 November 2026

TestFlight **2.0.11 (166)** is independently verified **VALID / IN_BETA_TESTING**, build/receipt `70c43359-6746-4a3e-bbad-52cfc67d0902`, with exact tester notes and a COMPLETE upload receipt without errors/warnings. Accepted 2026-11-11T23:10:46Z, processed 2026-11-11T23:22:30Z, internally distributed 2026-11-11T23:22:32Z.

Fixes the implicit outer iOS tab-shell slide that displaced the measured Home
wordmark target. The flight lands on the actual padded navigation-bar wordmark.
Includes the exact lower “ie” position the user explicitly approved in
`wordmark-lowered-v2.png`; the final IPA's embedded asset hash is verified against
`lettering-approval.json`. The earlier signed lettering candidate was never
uploaded and is stored separately. Complete build 165 Home/features are retained;
only one runtime Dart file changes, plus opening artwork. No backend change.

62 focused checks pass on the approved isolated candidate, scoped analysis is
clean and release guard passes. Native phone/tablet recordings validate the flight;
their earlier lettering was superseded by the final human-approved image/native
exports and local app rebuild. No new Patrol or full regression run. App/widget
2.0.11 (166), strict signatures, production config/entitlements, App Group and ZIP
CRC pass. All 3,591 source inputs remain unchanged through signing/upload; the
portable archive is verified. The exact 165 Xcode pre-action helper omitted from
its portable archive was restored, included in 166 and preserved in a 165 addendum.
The local uploader resume-file error followed success; distribute-only completed
the accepted build, with no duplicate binary upload. Internal TestFlight only;
no App Review, external beta, backend, Android, listing or release message.
Artifacts, source, symbols and receipts: `build/releases/ios/2.0.11-166/`.

## Personal Home and seamless opening — TestFlight 2.0.11 (165), 11 November 2026

User requested TestFlight with the completed opening and new homepage. Apple
independently confirms **VALID / IN_BETA_TESTING**, build
`dbde9583-f7f3-49cf-9d27-1aa1d47d051d`, exact en-GB tester notes and a COMPLETE
upload receipt without errors/warnings. Accepted at 21:23:37, processed at
21:29:19 and internally distributed at 21:29:21 London. The uploader's known
local resume-file error happened after upload success; distribute-only completed
this accepted build without uploading the binary twice.

Includes the implemented personal Home (Watch soon/latest diary/saved-film
priority), first-save/log follow-through, seamless native/splash/header handoff,
independent section loading and reserved portrait placeholders. Complete released
functionality is preserved. The unfinished TV season-rating client and three
integration entry points are excluded because their backend is undeployed;
workspace changes remain intact. The separate complete-Home mockup remains a
concept. Production backend d706d3b5 remains unchanged.

144 focused app checks, 22 Fastlane harness cases/123 assertions and the release
guard pass. Full-library analysis has no errors/warnings and 12 infos. Exact
startup/native source matches the passing iPhone/iPad journeys and reviewed
captures; Android's opening journey passes with the existing separately
configured auth-phase aggregate limitation preserved. The Home subscription
fixture now waits for the real opening overlay before its page gesture; original
assertions remain. No full regression run or golden regeneration.

All 3,582 portable source inputs match after signing/upload. The sole change in
the initial 3,583-entry manifest is the generated Fastlane report, retained as
evidence outside the final source archive. App/widget 2.0.11 (165), production
configuration/entitlements, strict signatures, App Group, ZIP CRC and checksums
pass. Signed IPA, symbols, verified portable source and server receipts are under
`build/releases/ios/2.0.11-165/`. Internal TestFlight only: public App Store
2.0.10 remains READY_FOR_SALE; no App Review, external beta, backend, Android,
listing or release-message action.

## Google Play UK/US listing text — 9 November 2026

User requested updating the Play Store title and descriptions immediately for
both UK and US. Submitted exactly six text changes at **20:46:55 London**:
**Flixie: Movie & TV Companion**, short description “Find tonight’s film, keep up
with your shows and build your film diary”, and the existing approved companion
full descriptions from Apple, preserving favourites/favorites. Canonical Android
copy is updated under `fastlane/aso-metadata/android/`. Title (28), short (70) and
full descriptions (2,314 UK / 2,312 US characters) satisfy Play limits.

Console saves succeeded, but its send-for-review action repeatedly left the six
changes unsubmitted. The publishing API validated and committed edit
`11433222331558409295` with `changesNotSentForReview=false` and
`ERROR_IF_IN_REVIEW`. Fresh API readback verifies exact text and unchanged tracks;
Console independently confirms **Changes in review** with all six UK/US rows.
Quick checks are running, and public availability awaits Google approval.
Existing managed publishing OFF is preserved, so approval can publish
automatically. No binary, screenshot, image, backend or release-message change.
Backups, proposed copy, receipts and screenshot proof are under
`output/play-listing-2026-11-09/`.

## Store review 2.0.10 (164) — 8 November 2026

Apple is **WAITING_FOR_REVIEW**, submitted at 22:41:07 London with **MANUAL**
release. Version `7a13502f-c300-4a72-97f8-b88af83989a5`, build
`2cb2e7e3-2fc6-4e3b-94a8-cf64efd75ecb`, review submission
`79f987f4-ac05-4082-b4cc-08b60e11b647`. All 32 refreshed UK/US iPhone/iPad
screenshots are complete, ordered and checksum-matched on Apple's API. Existing
approved listing and review credentials are preserved; release notes are updated.
Precheck passed. The same build is VALID / IN_BETA_TESTING with a COMPLETE upload
receipt and no errors/warnings. The known local uploader resume-file error was
recovered through processing/distribution only, with no duplicate binary upload.

This retains the complete 163 release and adds the three-plan Home carousel to
signed-in portrait iPad. Capture-only tooling/fixtures were updated for current
Pick navigation, unified Watch Plans, each user's avatar and regional settings.
Four newer concurrent auth/guest/Social runtime edits are outside this candidate.
All 955 application/native inputs match across the signed iOS/Android candidates.
The pre-signing source manifest and final source archive distinguish the two
post-signing screenshot-tool changes; application runtime/native inputs stayed
unchanged. Focused Home/responsive checks (18), store-fixture checks (2), scoped
analysis and three Android native critical journeys passed. Android ZIP/manifest/
signature and the upload key match were verified; debug symbols and ProGuard
mapping are embedded in the AAB. Full regression was not requested.

Google Play **2.0.10 (164) was submitted for review at 22:45:09 London**, after
Apple. Google returned version code 164 and the exact signed AAB SHA-256 before
validation and successful commit (edit `17632247441174796471`). A fresh API read
confirms production 164; other tracks are preserved. The commit explicitly sends
changes for review and uses `ERROR_IF_IN_REVIEW`, so an existing review is never
cancelled. Google listing copy/images/screenshots are unchanged. The user chose
automatic publication after approval; existing managed publishing OFF is retained.
Review dispatch is established by the accepted normal-review API commit; no
separate Console review-state read was obtained after its browser connection
stalled. No backend deployment or release messages. Production backend d706d3b5 remains live; the
previously rejected backend main promotion still needs separate authorization.
Evidence, signed binaries, symbols, portable source and store receipts:
`build/releases/ios/2.0.10-164/` and `build/releases/android/2.0.10-164/`.

## Watch Plan update notifications backend fix — 8 November 2026

TestFlight **2.0.10 (162) remains current**. Backend commit 2763b5b98dccd27825fe20b126c45b324856c7b3 is deployed by successful workflow [42497417929](https://github.com/lauradouglas/FlixieBE/actions/runs/42497417929). Location/date/date-time/flexible proposals, approval, keeping the current arrangement and confirmation now persist inbox updates and dispatch push after commit. Existing invitation/arranged/join/decline/title/cancellation events also dispatch push. The payload supports 162's foreground banner and exact-plan route. No app runtime or schema change; archived 162 notification source hashes match the tested runtime files. Build/type checking, 960 backend cases, 87 app checks and live health/authentication checks passed. Existing missing pushes are not replayed; test a new change and reply. Evidence: `build/releases/backend/2026-11-08-watch-plan-update-notifications/`.

Automatic approval review rejected syncing backend main because deployment authorization did not explicitly include default-branch promotion. Production already serves the fix from the deployment branch; main remains 3c403a0351a1df844eb14b2ee2d8def55e825483 pending explicit approval. Do not base a future backend release on main without carrying or approving this deployed correction.


## Watch Plan invitation sender backend hotfix — 8 November 2026

TestFlight **2.0.10 (162)** is unchanged. A backend-only fix restores the inviter's
username, avatar and own badge border on unified Watch Plan notifications.
Existing invitations update when the recipient refreshes the inbox; no new IPA
or repeated invitation is needed. The backend regression reproduces the reported
“Someone” fallback and verifies canonical sender-profile enrichment.

Commit `3c403a0351a1df844eb14b2ee2d8def55e825483` deployed successfully through
workflow [42485137872](https://github.com/lauradouglas/FlixieBE/actions/runs/42485137872)
after all 942 backend cases, build/type checking and the existing private database
backup gate. No pending migrations. Thirty focused app notification checks pass,
including refreshing unchanged cached rows. Production health/authentication
checks pass and backend main matches the release. No production fixtures,
real-account notification test, new app binary or release messages.
Evidence: `build/releases/backend/2026-11-08-watch-plan-sender/`.

## Complete app correction — TestFlight 2.0.10 (162), 7 November 2026

User reported that approved Pick/navigation changes were missing from 161. That
release was scoped incorrectly: it overlaid Watch Plans on 160 and omitted
already completed, approved navigation/Search/Social work. Released a complete
snapshot of the current app. All 830 current lib Dart files and 60 native
Runner/widget inputs match the candidate exactly. Scope evidence and the full
patch are retained; 161's original portable source and signed artifacts remain.

Includes Home / Search / Pick / Social / Profile, current native/fallback/tablet
icons, retained Pick state, Social's permanent Watch Plans preview, Search without
automatic trending, current profile/signup/delete-account refinements and all new
Watch Plans. No new backend deployment was needed; b90b700 from 161 is live.

Apple independently confirms **VALID / IN_BETA_TESTING**, ID `b472751c-2c9d-48cb-9e0d-f057ac9d058a`,
exact en-GB checklist and COMPLETE upload receipt without errors/warnings.
Accepted at 23:16:56, processed at 23:22:44 and distributed internally at 23:22:46
London. Everyone testing together should update to 162.

409 focused checks, one responsive render check, both native iOS journeys
(zero failures/skips), 22 harness tests/122 assertions and release guards pass.
Analysis has no errors/warnings and 20 infos (15 unchanged baseline, five fixture
style). Native phone/iPad and real-font responsive captures were inspected. The
initial phone launch frame was recaptured after readiness. Native fixtures force
1x app text; larger-text/landscape coverage is from widget checks/renders.
An initial test snapshot missed its test-only reel preview tool; restored it and
the affected test passed. No assertion weakened or test skipped.

All 2,304 source inputs stayed unchanged through signing/upload. App/widget
2.0.10 (162), production entitlements, strict signatures and App Group verified.
Only inactive generated caches/duplicate temporary build outputs were cleared
for working space; immutable sources, signed releases, symbols and receipts stay
retained. Artifacts: `build/releases/ios/2.0.10-162/`. No full app regression,
golden regeneration, production fixture seed, App Review, external beta, Android,
listing submission or release message.

## Simplified Watch Plans — TestFlight 2.0.10 (161), 7 November 2026

User explicitly authorised backend deployment and the new Watch Plans in TestFlight.
Apple independently confirms **VALID / IN_BETA_TESTING**, ID `322e748d-14f2-45f0-b0eb-eed089445005`,
exact en-GB scenario notes and a COMPLETE upload receipt without errors/warnings.
Accepted at 22:09:05, processed at 22:22:52 and internally distributed at
22:22:57 London. Everyone testing new shared plans should update to 161.

Released from verified 160 with scoped Watch Plans changes. Solo/friend/multiple
friends/group, independent replies, cinema/home/separate viewing, flexible/date-only/
timed schedules, own attendance logging and automatic eligible-peer prompts are
included. User avatars retain their own borders; final list dividers are omitted.
Existing signup/navigation and historical plans are preserved. Retained account-
switch safeguards and migrated native/responsive fixtures cover the replaced
composer API. Other unfinished workspace changes are excluded.

55 focused checks, nine native iOS journeys (zero failures/skips), 22 release-harness
tests/122 assertions and entry-point guards pass. Analysis has no errors/warnings
and 20 infos (15 in identical baseline files, five test-fixture style infos).
All 2,290 frozen inputs stayed unchanged through signing/upload. App/widget
2.0.10 (161), Xcode 27B52 / iPhoneOS 27.2, strict signatures, production entitlements
and App Group pass. No full app regression or golden regeneration.

Backend `b90b70051e7360ae3c5e2beae3a29e29d4381ba9` passed all 940 tests and real
local HTTP/SQL scenarios, then deployed through successful [workflow 42416502667](https://github.com/lauradouglas/FlixieBE/actions/runs/42416502667),
including private backup and both additive migrations. Main matches the deployed
commit; live health/new-route/legacy authentication checks pass. No production
fixtures were seeded. Native fixtures do not establish live Firebase/OS push delivery.

Initial upload rejection coincided with 239 MB free disk space. ZIP/CRC/checksums
passed; removed only this run’s generated simulator caches, freeing 4.7 GB, and
retried the unchanged IPA. After Apple accepted it, the known uploader resume-file
error was recovered through distribution only. No further binary upload. IPA,
symbols, source, patch, diagnostics and receipts: `build/releases/ios/2.0.10-161/`.
No App Review, external beta, Android or listing submission. Release messages stayed disabled.

## Signup continuation, logout and cleanup — TestFlight 2.0.10 (160), 7 November 2026

User requested the signup fixes and unused-code cleanup in TestFlight, then
reported logout leaving Settings visible. Released from verified 159 with scoped
signup recovery/Back to setup changes, retirement of the six-step flow, twenty
unreferenced widget deletions and logout dismissal/stale-callback protection.
Unrelated navigation/Search/Social work is excluded. Apple independently confirms
**VALID / IN_BETA_TESTING**, ID `03c8866d-fb8c-4c92-ad41-eda23fafc844`, exact en-GB
notes and a COMPLETE upload receipt without errors/warnings. Accepted at 19:03:07,
processed at 19:08:29 and internally distributed at 19:08:31 London. The known
local uploader resume-file error was recovered by distribution only; no reupload.

246 focused checks, six native iPhone journeys (zero failures/skips/runtime
warnings), 22 release-harness tests/122 assertions and entry-point guards pass.
Analysis has no errors/warnings and fifteen infos in byte-identical 159 files.
All 2,273 frozen inputs stayed unchanged through native verification/signing.
App/widget versions, strict signatures, production entitlements and App Group
pass. Native captures were inspected. The exact original phone logout symptom
was not reproduced on the old controlled paths; a related late-callback failure
was reproduced/fixed, and the phone should be retested after updating.

IPA, symbols, source, patch, checksums and receipts:
`build/releases/ios/2.0.10-160/`. No full regression suite, production fixture
seed, App Review, external beta, Android, backend or listing submission. Release
messages stayed disabled.

## Signup fixes — TestFlight 2.0.10 (159), 7 November 2026

User explicitly requested the signup animation fix, avatar option and completion
ticks in TestFlight. Released from verified 158 plus exactly three runtime files;
newer navigation/search/social workspace changes are excluded. Apple independently
confirms VALID / IN_BETA_TESTING, ID `aaf9420d-5abb-4f89-ba34-80841f87d31d`, exact
en-GB tester notes and a COMPLETE upload receipt with no errors/warnings.
Accepted at 16:29:14 London; processing/internal distribution finished at
16:34:54/16:34:57. The known uploader resume-file error was recovered from Apple's
accepted receipt without reuploading the binary.

63 focused checks, the frozen native iPhone journey (1/1, zero failures/skips),
22 release-harness checks/123 assertions and release guards pass. Analysis has no
errors/warnings; ten informational findings are in files identical to 158. All
2,311 frozen inputs stayed unchanged through native verification and signing.
Signed app/widget versions, strict signatures, production entitlements and App
Group pass. Artifacts, portable source, symbols and receipts:
`build/releases/ios/2.0.10-159/`. No full regression suite, App Review, external
beta, Android, backend or listing submission. Release messages stayed disabled.

## TestFlight 2.0.10 (158) — 7 November 2026

User requested all current app work and explicitly approved its required backend rollout. Apple confirms VALID / IN_BETA_TESTING, ID `fa3d02a7-6687-415b-a599-22ba0c443a4c`, exact en-GB notes and a COMPLETE upload receipt without errors/warnings. Accepted at 15:15:35 London; processing/internal distribution completed at 15:20:22/15:20:25. The known local uploader resume-file error was recovered by verifying acceptance and finishing distribution without reupload.

Includes Watch soon/Home cue, Watchlist service-arrival/cinema shortcuts, signup suggestions/save-back behavior and current navigation/Reduce Motion fixes. All 2,308 frozen inputs are unchanged. Signed app/widget 2.0.10 (158), Xcode 27B52 / iPhoneOS 27.2, strict signatures, production capabilities, App Group and production main/API configuration verified. IPA, symbols, portable source and receipts: `build/releases/ios/2.0.10-158/`.

190 focused app tests, three dedicated native journeys, 22 Fastlane tests/123 assertions and entry-point guards pass. Analysis has no errors/warnings but retains 15 informational findings, including ten in library files identical to 157. No full app regression run or golden regeneration. Backend typechecking/all 930 tests pass after strengthening one stale shared-viewing cleanup fixture; the original failed run is retained.

Backend commit `2a384d0325c2222f02ef71c0332834105d5b5a3a` deployed through successful [workflow 42382852982](https://github.com/lauradouglas/FlixieBE/actions/runs/42382852982), including backup and three additive migrations. Main matches the deployed commit. Live health/discovery/auth-guard checks pass; no production fixture seeding. Apple 2.0.9 was already READY_FOR_SALE, requiring the 2.0.10 train. No App Review/external beta/Android/listing submission. Release messages remain disabled. Cinema booking/import stays a concept; app-wide native performance sign-off remains outstanding.

## Production candidate 2.0.8 (155) — 4 November 2026

Apple: **WAITING_FOR_REVIEW, build 155, MANUAL release**. Submitted at 23:48:46
London after precheck passed. Independent API verifies version ID
`39f9d86e-3094-4b05-ac5a-337480ef0121`, build ID
`c59acd8c-cf27-497a-8a8d-0db8cc7f5543` and manual release. TestFlight 155 is
VALID / IN_BETA_TESTING. App Store production release waits for approval and a
manual release action.

Android: signed 2.0.8 (155) saved as an **internal draft**; production remains
completed 148. Google server SHA-256 matches the retained bundle, with UK/US
release notes verified. Keep Android production held until Apple approves the
matching 2.0.8 (155). Reuse/promote this bundle rather than rebuilding/re-uploading
version code 155. Approved Google listing copy is staged locally for that later
release, without a listing upload now.

User requested coordinated release preparation, then asked for a welcome at the
start of the wizard. Added localized “Welcome to Flixie” above the first slide’s
example only, with the existing What shall we watch headline. Six runtime files
changed from verified 154. All 1,098 iOS inputs stayed unchanged through signing;
Android’s 1,191 inputs have only the expected generated local.properties change.
17 wizard checks and whole-library analysis pass. Five selected Android native
journeys pass without failures/skips. Native iPhone/iPad greeting checks pass at
1.5x text, with captures inspected. Tablet/landscape/small-phone and 2x text reflow
also pass in widget checks. Prior 154 analytics/behavior evidence remains applicable
to unchanged source. Existing unrelated test limitations are preserved in each
release-readiness.md; no assertions were weakened or goldens regenerated.

App Store approved subtitle, descriptions and keywords, localized release notes,
review contact/account details and 32 UK/US phone/iPad screenshot checksums were
verified for the exact selected build. Xcode 27.1 produced a 93.35 MiB signed IPA;
app/widget versions, production entitlements, shared App Group and six posters
verified. Retained dSYMs.zip/checksum for crash symbolication. Android’s 115.54 MiB
bundle signature matches released 148 and includes all six welcome posters.

The Apple uploader reported the known resume-file error after UPLOAD SUCCEEDED;
independent receipt confirmed acceptance, then distribution continued without
reupload. Google rejected changesNotSentForReview=true on a held production edit;
that edit was fully aborted. API readback confirmed no 155 bundle and production
148 unchanged. Saved a fresh internal-only draft with that query parameter
omitted, and verified its checksum/notes/state. This app currently requires
omitting that parameter in later submissions too.

Evidence and portable sources: `build/releases/ios/2.0.8-155/` and
`build/releases/android/2.0.8-155/`. Android source archive excludes private signing
credentials. No backend deployment, public rollout, external beta review, Slack
message or background approval monitor was performed/configured.

## Wizard refinements and analytics — TestFlight 2.0.8 (154), 4 November 2026

User requested TestFlight deployment. Released the expanded smarter-picks wizard
with Rate / Recommend / Favourite interactions, 16px helper spacing and regional
English copy, plus all three approved analytics changes: first-open signup/revision
attribution, success-only recommendation preference saves, and versioned friend
context on the existing recommendation funnel. Consent and demo isolation remain.

Built from the byte-verified 153 runtime source plus 22 scoped changed/new files.
Necessary signup attribution dependencies are included; unrelated notification/TV
analytics and the unfinished picker redesign are excluded. All 1,098 frozen inputs
remained unchanged through native testing and signing. Xcode 27.1 produced a 93.35 MiB
IPA; app/widget versions, signatures, production entitlements, shared App Group and
six welcome posters verified.

160 focused checks and the additional real-router welcome signup regression pass;
22 Fastlane tests / 122 assertions, release guards and whole-library analysis pass.
The exact frozen native analytics journey passes 1/1 without skips. Seven wizard/
localisation runtime files match the previously verified four native UK/US journeys.
Two TV episode analytics assertions fail identically against 153 and 154: season
partial-save analytics and successful-episode analytics. They target separate,
unreleased instrumentation; failures are preserved in baseline-tv-tests.log and
focused-tests.log, with no weakened assertions.

Apple accepted the single upload at 22:05:13 London, finished processing at 22:10:32
and distributed internally at 22:10:34. Independent API confirms VALID /
IN_BETA_TESTING, exact tester notes and a COMPLETE receipt with no errors/warnings.
Build ID `c2d8f2b0-f9d6-49b3-8243-d974c02c8dea`. The uploader reported the known
CDUploaderStateInfoResumeFilePath error after UPLOAD SUCCEEDED; acceptance was
verified independently, then metadata/distribution completed without reupload.
No public review, external beta submission, backend deployment or Slack message.
Portable source, scoped patch, IPA/checksum and receipts: `build/releases/ios/2.0.8-154/`.

## Smarter picks and friend recommendations — TestFlight 2.0.8 (153), 4 November 2026

User authorised TestFlight and backend deployment. Built from the byte-verified
152 source plus the approved smarter-picks wizard, bounded friend evidence and
friendship/cache invalidation. The separate unfinished picker redesign is excluded;
its released UI receives only endorsement display, revocation and full poster fitting.
All 1,096 runtime inputs stayed unchanged during signing. Xcode 27.1 produced a
93.34 MiB IPA; app/widget version 2.0.8 (153), signatures, production entitlements,
shared App Group and six welcome posters verified.

110 focused app tests, 22 Fastlane tests / 122 assertions, release-entry guards
and changed-code analysis pass. The exact frozen native friend/unfriend journey
passes 1/1 without skips. Earlier phone/iPad welcome evidence matches the frozen
wizard source byte-for-byte. The first archive hit ENOSPC; clearing generated
old iOS/simulator build caches freed about 16 GiB while preserving source, canonical
releases, screenshots and xcresult reports. The second archive succeeded.

Apple accepted the upload at 20:22:05 London, finished processing at 20:29:14 and
completed internal distribution at 20:29:15. Independent API confirms VALID /
IN_BETA_TESTING and exact tester notes, ID `16ee540f-40b0-4697-b1de-6360f21097bf`.
Upload receipt COMPLETE with no errors/warnings. No binary reupload, public
App Review submission, external beta review, store metadata upload or Slack message.
Evidence, scoped patch and portable source: `build/releases/ios/2.0.8-153/`.

The corresponding backend commit `d582e175a9b74e66263902dda9a50557b57904a5`
deployed successfully through [workflow 41902913341](https://github.com/lauradouglas/FlixieBE/actions/runs/41902913341).
All 921 backend tests/type checking and deployment gates passed; production health
returned 200 and unauthenticated personalised recommendations returned 401.
After explicit user merge approval, main was fast-forwarded without force to
the exact deployed commit d582e175. Its existing [skip ci] marker avoids a duplicate
deployment/notification. No schema changes or production fixture writes.

The automatic wizard is once per installation. Updating an existing installation
preserves its seen flag. Guest Home's Explore what you can do provides a replay.

## Little stories welcome — TestFlight 2.0.8 (150), 4 November 2026

User authorised TestFlight delivery. Built from the byte-verified 149 source
archive plus the four welcome files, six portrait posters, asset declaration and
additive shared pill dependency; other unfinished workspace changes excluded.
All 1,093 frozen source inputs remained unchanged during build. Xcode 27.1
produced a 93.33 MiB signed IPA; app/widget versions, signatures, shared App
Group, production entitlements and bundled posters verified.

59 frozen welcome/router/analytics checks and 12 shared-pill behavior checks
pass; 22 Fastlane tests / 123 assertions and the release-entry guard pass. Changed
code analysis is clean. The whole library has 38 existing style infos; the
repository-wide raw-chip audit still flags five unchanged screens, reproduced
against release 149. No assertions were weakened. The two native welcome and
discovery journeys passed before the identical welcome/control source was frozen.

Apple accepted the binary at 15:16:02 London. The local uploader then reported a
missing `CDUploaderStateInfoResumeFilePath`; the independent upload receipt had
no errors or warnings. Finished processing/metadata/internal distribution
separately, with no reupload: processing completed at 15:21:04, distribution at
15:21:07. Independent API confirms VALID / IN_BETA_TESTING, ID
`3907f7a0-1dbd-4dca-a3b3-8a79618e5964`. Tester notes attached. App Store 2.0.7
remains READY_FOR_SALE; external beta remains READY_FOR_BETA_SUBMISSION. No App
Review, backend deployment or Slack notification. Evidence and portable source:
`build/releases/ios/2.0.8-150/`.

First-time testing: sign out, choose Remove App → Delete App, reinstall 150 from
TestFlight and open from the Home Screen. Normal fresh guest launch opens the
welcome automatically before Home. Updating/offloading preserves the seen flag;
deletion clears local guest saves. Guest Home's Explore what you can do provides
a quick replay without resetting the installation.

Run commands from the repository root. Install Ruby and Bundler, then run
the following setup once (on this Mac, use Homebrew Ruby):

```bash
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
bundle config set --local path vendor/bundle
bundle install
```

The project-local install path avoids permission errors writing to Homebrew's
shared gems, including `plugins/rdoc_plugin.rb`. `.bundle/` and `vendor/bundle/`
are ignored by Git. Use the same Ruby PATH for the commands below.
The Gemfile pins Fastlane; commit Gemfile.lock when updating it.
Flutter and the platform SDKs must already be installed. iOS needs macOS, Xcode,
CocoaPods and the existing distribution certificate/provisioning profile for
`com.flixie.flixieApp` (team `4T69VPQXW6`). Configure signing in Xcode first.
Fastlane reuses Flutter/Xcode signing; it does not create certificates or use Match.

Copy `fastlane/.env.example` to `fastlane/.env` and fill in the credential paths.
Keep keys outside this repository. Environment variables can also be supplied by
CI. For Apple, create an App Store Connect team API key with access to upload
builds (App Manager), and set its key ID, issuer ID and downloaded `.p8` path.
For Google, use the existing Play service account with permissions for the desired
tracks. Enable the Google Play Android Developer API. The local `.play-store.env`
file is loaded only by the legacy script; direct lanes use `fastlane/.env` or
exported environment variables.

Both platforms require `.firebase.json`. Android also needs
`android/app/google-services.json`, `android/key.properties` and its upload
keystore. iOS requires `ios/Runner/GoogleService-Info.plist`.

Choose BUILD_NUMBER above every build already uploaded to the relevant store;
these lanes deliberately require an explicit number. Replace 123 below with that
number. Marketing version comes from `pubspec.yaml`. No tracked version bump is
made. Run relevant app regression checks before creating a release. Start from the latest verified release and carry forward previously approved, completed work for the requested snapshot. Compare the complete Dart runtime and native inputs against the frozen candidate before signing; uncommitted files can still be approved and complete.

```bash
# Signed artifacts only
bundle exec fastlane ios build build_number:123
bundle exec fastlane android build build_number:123

# Build and upload to App Store Connect / TestFlight
bundle exec fastlane ios beta build_number:123

# Build and upload an internal draft (not yet available to testers)
bundle exec fastlane android draft build_number:123

# Internal and production drafts in one run
bundle exec fastlane android draft build_number:123 track:both

# Retry production promotion after a successful internal upload; no rebuild
bundle exec fastlane android promote build_number:123
```

Apple uploads skip waiting for processing and do not submit for App Review or
external TestFlight review. Existing automatic internal TestFlight groups may
receive processed builds. Finish tester distribution or App Store submission in
App Store Connect. Google uploads always create drafts; review and roll out in
Play Console. Store descriptions, screenshots and changelogs are left untouched.
A successful upload is not confirmation that store processing or review passed.
If an upload succeeded, do not rebuild and upload that number again: inspect it
in the store console. Use the promotion lane for partial two-track failures.

Artifacts: `build/ios/ipa/*.ipa` and
`build/app/outputs/bundle/release/app-release.aab`. Remove stale IPA files if
Fastlane reports multiple matches. Builds explicitly use `lib/main.dart` and the
production HTTPS API, preserving the Xcode release guard after Patrol testing.
This tooling does not retire support for iOS 1.0.0 build 70.

## Store screenshots

The screenshot lanes capture these eight screens, in order: Home, Alex River's
film diary, Watchlist, an Alien Watch Plan with Jamie, the Drama community,
Interstellar (movie 157336), The Newsroom (show 15621), and the rating sheet.
They use the production screens, theme and main navigation with fictional
test-only accounts and isolated API responses. Firebase login and the live
backend are not started. Public TMDB artwork needs internet access. The fixture
copy is English (en-GB), dark mode. The capture app uses the same purple
root backdrop as production so transparent routes do not render black. The
current blue-purple root colour is `#151522`; diary viewings are solo fictional
entries with ratings and personal notes. Shared
fictional friend ratings populate Home, Watchlist and movie details consistently.
The Alien plan is scheduled three days ahead at 19:30. Provider offers are
illustrative UK purchase data, not a live availability check.

A separate macOS composition step adds headlines, the official text wordmark
and a subtle rounded frame using the bundled Manrope font and AppKit. It
contains the full screenshot at its original aspect ratio and exports the same
canvas dimensions as the native PNG; it does not repaint app content. No
ImageMagick, downloaded device frames or image-generation service is needed.
Headlines and upload order are configured in `fastlane/ScreenshotPresentation.json`.
The native originals remain untouched.

To refresh only the two movie images while preserving every other PNG:

```bash
python3 scripts/store-screenshots.py ios --scenes 06-interstellar 08-rating
python3 scripts/store-screenshots.py android --scenes 06-interstellar 08-rating
```

Selective capture requires an existing validated full set.

Capture commands run from **flixie-app/**, using the Ruby setup above:

```bash
# Capture iPhone and iPad screenshots locally. No store credentials needed.
bundle exec fastlane ios screenshots

# Capture one dedicated iOS simulator instead (UDID from simctl list devices).
bundle exec fastlane ios screenshots device:DEDICATED_SIMULATOR_UDID

# Boot the Flixie_Patrol AVD in Android Studio first, then capture Android.
bundle exec fastlane android screenshots

# Capture real tablet layouts into separate Google Play categories.
bundle exec fastlane android screenshots type:sevenInchScreenshots
bundle exec fastlane android screenshots type:tenInchScreenshots

# Or select a booted dedicated emulator explicitly.
bundle exec fastlane android screenshots device:emulator-5554
```

Configure devices in `fastlane/ScreenshotConfig.json`. The default iOS devices
are a dedicated iPhone 17 Pro Max and 13-inch iPad Pro, using the installed iOS
26.5 runtime. The runner creates and boots those named simulators if necessary.
Change `device_type`/`runtime` to identifiers from `xcrun simctl list devicetypes`
and `xcrun simctl list runtimes` when using a different Xcode installation.
Android uses the existing dedicated **Flixie_Patrol** AVD; change `android.avd`
to another dedicated AVD if needed. Android requires SDK platform-tools (`adb`
on PATH), the pinned Patrol CLI, and the JDK/SDK described in `docs/testing.md`.
The capture lane clears Fastlane’s Bundler environment for the SDK subprocess
so Flutter can use the separately installed CocoaPods. Android screenshot runs
select `com.flixie.app.MainActivityTest` through the Gradle instrumentation class
argument; standalone widget and auth-persistence tests retain their own runners
and prerequisites and are not part of screenshot capture.
Capture devices must be named **Flixie Screenshots…** / **Flixie Patrol** on iOS,
or **Flixie_Screenshots…** / **Flixie_Patrol…** on Android: Patrol reinstalls the
app. The runner serializes concurrent capture commands because Patrol generates
a shared test bundle. Avoid running other Patrol tests during capture.

Use the dedicated `Flixie_Patrol` AVD with hardware graphics (`-gpu host`).
The 1080×1920 capture completed successfully. A taller-display retry hit a
launcher ANR, and an API 35 fallback failed instrumentation startup; both
failed runs left the successful set untouched. Android temporarily uses the configured `size` (1080×1920) so native
captures meet [Google Play's screenshot size/aspect-ratio requirements](https://support.google.com/googleplay/android-developer/answer/9866151).
The phone density is 420 dpi. Tablet configuration lives under `android_tablets`:
7-inch uses 900×1600 at 240 dpi (600 dp wide), and 10-inch uses 1440×2560
at 280 dpi (about 823 dp wide). These are native tablet-layout captures, not
enlarged phone images. Each tablet category has its own capture manifest;
the presentation validator checks all three sets independently. The previous size and density overrides
are restored after capture. Native screenshots are
saved as lossless 24-bit RGB PNGs; removing a fully opaque alpha channel preserves
every RGB pixel. Transparent captures fail instead of being altered.

The test waits for page content and artwork decoding, then contacts a temporary
authenticated localhost server. That server saves a native PNG with `simctl`
or `adb screencap` before allowing navigation to the next screen. Android captures also check native WindowManager focus for system error dialogs.
A failed run
does not replace the previous complete device set. iOS status chrome is set to
9:41/full battery during capture and the override is cleared afterwards.

Inspect the PNGs before uploading:

- iOS: `fastlane/screenshots/en-GB/<device>-01-home.png` through `08-rating.png`.
- Android: `fastlane/metadata/android/en-GB/images/` contains separate
  `phoneScreenshots/`, `sevenInchScreenshots/`, and `tenInchScreenshots/` sets.
- Capture manifests: `fastlane/screenshot-manifests/<platform>/`.
- Failed native test logs: `build/store-screenshots/`.

Generated images and manifests are ignored by Git. iOS identifies display
families from the native image dimensions. Each Android screenshot category
should contain just one eight-image device set; remove an older device's images
and corresponding manifest if changing devices. For iOS, remove the PNGs and
matching manifest to retire an old device set.

Generate the eight-image presentation per device after capture:

```bash
bundle exec fastlane ios prepare_screenshots
bundle exec fastlane android prepare_screenshots
```

Inspect `fastlane/store-presentation/review.html` and the full-resolution PNGs in
`fastlane/store-presentation/en-GB/`. The upload order is Home → Film diary → title availability → Community →
Watch Plan → Watchlist → personal rating → TV progress. Android uses the same order with its native captures. Its movie-detail
headline highlights where to watch, since friends’ ratings sit below the
fold on that display. Android files are generated
under `fastlane/store-presentation-android/en-GB/images/phoneScreenshots/`, with
its own `review.html`. Each output is opaque 24-bit RGB and retains the native dimensions.
The manifest hashes every input, headline configuration, font and output; stale
or edited presentations fail validation instead of silently reaching the store.
After recapturing or changing copy, rerun `prepare_screenshots` and review it.

### US English screenshots

The US set uses actual `en-US` app captures and
`fastlane/ScreenshotPresentation.en-US.json` for the surrounding copy. Keep
“film” in both regions. US fixture text is fictional and uses “favorite”; it
does not rewrite user content. The fictional US profile also selects the US
watch-provider region, including its example availability links. Capture all
five device sizes with:

```bash
python3 scripts/capture-store-preview.py --locale en-US
python3 scripts/capture-store-preview.py --platform android --locale en-US
bundle exec fastlane ios prepare_screenshots locale:en-US
bundle exec fastlane android prepare_screenshots locale:en-US
```

The native preview checks its resolved locale, decoded artwork, runtime errors
and unexpected requests before saving each image. Its readiness evidence is in
`build/store-screenshots/us-english-2026-10-30/`. Android builds the debug APK
first because Flutter's source-manifest discovery cannot resolve this app's
launcher activity alias. Captures are serialized within one checkout; use an
isolated checkout/build folder if other work is rebuilding the app concurrently.

US manifests live in `fastlane/screenshot-manifests/en-US/`. Finished assets and
review galleries live in `fastlane/store-presentation-en-US/` (Apple) and
`fastlane/store-presentation-android-en-US/` (Google Play). These separate roots
prevent a US operation from replacing UK artwork. The default commands retain
the existing GB workflow. After artwork approval, the explicit `locale:en-US`
argument selects only US output in the screenshot upload lanes. Google Play's
service account has historically lacked permission to commit listing edits;
use the authenticated Console when necessary, following the current task's
upload/review authorization. Historical asset-only staging instructions below
were superseded for those earlier sets by their later approved Console uploads.
Generation never uploads or submits a listing.

**Current 2.0 workflow: show the finished iPhone, iPad and Android sets to the user and
obtain approval before uploading.** Generation never uploads or submits.
On 2 October 2026, the user approved the Apple set; all eight iPhone and eight
iPad images were uploaded to editable version 2.0 and their order verified.
The user subsequently approved the Android phone set and requested both tablet
sizes be uploaded together before submitting the listing for review. The user
then took over Play Console selection and submission: prepare the tablet files
and stage them in the asset library only. Do not commit or submit the listing
on their behalf under that revised instruction. Both tablet asset uploads completed on 3 October 2026: eight 900×1600
7-inch PNGs and eight 1440×2560 10-inch PNGs. All 16 Google SHA-256
checksums match the local files. Both native capture runs passed; the 10-inch
run required a cold restart of the dedicated emulator after hung virtual CPU
threads. The final presentation contains 24 images, and all eight approved
phone PNGs remain byte-identical. The user owns selection and submission. The service account cannot commit listing edits; asset-only staging leaves
the temporary API edit uncommitted so the user can select images in Console.

Upload is a separate command, using the store credentials in `fastlane/.env`:

```bash
bundle exec fastlane ios upload_screenshots
bundle exec fastlane android upload_screenshots
```

Upload validates complete eight-screen manifests and PNG dimensions first.
The iOS lane replaces the listing's screenshot collection with the locally
prepared presentation sets; it skips binary/metadata upload and does not submit for review.
It targets the editable App Store version, not the TestFlight build. Android
uploads screenshots only, skipping bundles, descriptions, other artwork and
changelogs. Existing release lanes still leave all listing screenshots untouched.
These capture lanes do not prove live login or backend behaviour.

Focused screenshot checks:

```bash
python3 scripts/test-store-screenshots.py
python3 scripts/test-prepare-store-screenshots.py
ruby scripts/test-fastlane.rb
flutter test test/store_screenshot_fixture_test.dart
```

No automatic deployment workflow is enabled. These lanes can later be called
from CI once signing and secrets are configured there.

Focused tooling checks (no builds, credentials or uploads):

```bash
ruby scripts/test-fastlane.rb
bash scripts/test-ios-release-guard.sh
```

References: [Fastlane setup](https://docs.fastlane.tools/getting-started/ios/setup/),
[TestFlight](https://docs.fastlane.tools/actions/upload_to_testflight/),
[Google Play](https://docs.fastlane.tools/actions/upload_to_play_store/).

## Signed IPA entitlement verification

The iOS build lane runs `python3 scripts/validate-ios-ipa.py <ipa>` before upload.
It checks the signed application, not just the provisioning profile, for Apple
sign-in, production APNs, associated domains, app identity and disabled debugging.
An unsigned archive can export successfully while losing capabilities; do not
assume export success proves these entitlements survived. Build 89 demonstrated
this failure and was superseded by explicitly signed build 90.

## TestFlight build 93 — 5 October 2026

Uploaded version 1.0.1 build 93 successfully at 13:09 UTC. Includes the
Watchlist Home fallback for direct widget launches. All 69 focused navigation,
foreground notification, inbox and plan-refresh tests passed. The standard lane
hit stale automatic signing profiles; the archive was rebuilt without signing,
then explicitly signed and exported using the existing build-92 distribution
profiles. Both final IPA signatures, build numbers, shared widget App Group,
production APNs, Apple sign-in and associated-domain entitlements were verified
through Security.framework. No external review or App Store submission was made.
The friend-plan notification category fix is in the backend and remains local;
this app upload does not deploy it.

## TestFlight build 96 — 5 October 2026

Uploaded version 1.0.1 build 96 successfully following the user's TestFlight
request. Built the current working tree with `lib/main.dart` and the production
HTTPS API. All 48 focused sign-in, notification navigation, Watchlist navigation
and widget-sync tests passed, alongside 15 Fastlane tests and the iOS release
guard checks. The archive was explicitly signed with the existing distribution
identity and build-92 profiles, then exported. Verified both app and widget
signatures, build numbers and shared App Group, plus the app's production APNs,
Apple sign-in and associated-domain entitlements. Upload success does not by
itself confirm Apple processing. No external review or App Store submission was
made, and this upload does not deploy backend changes.

## TestFlight and Google Play build 97 — 5 October 2026

Uploaded version 1.0.1 build 97 to TestFlight and committed Android version code
97 to the production track for Google review at the user's explicit request.
Includes the person-heart background fix, stale group-invitation membership
navigation, own-activity reaction controls, searchable three-column ratings grid,
preference explanations, watchlist loading labels/light separators, watch-history
menu contrast, Home icon buttons (original Trailer styling retained), and Watch
Plan movie links. Pick for us details navigation was already fixed locally and
its 18 focused checks passed. The initial 92 focused release checks, 28 Watch Plan
checks, 15 Fastlane tests and iOS release guards passed. Focused Dart analysis
passed for the final Watch Plan changes. Full regression/Patrol was not run.

Built the current working tree with lib/main.dart and the production API.
The final iOS archive was explicitly signed using the existing distribution
identity and profiles, then exported. Both app/widget signatures and build
numbers, production APNs, Apple sign-in, associated domains and App Shortcuts
were verified before upload. Apple processing and Google review are separate
from upload success. No Apple App Store review submission, listing asset changes,
backend deployment or production database changes were performed.

## External TestFlight build 98 — 6 October 2026

At the user's request, uploaded 2.0.1 (98) for assignment to external testers.
App Store Connect reports the released App Store version as 2.0, so an iOS
build-name override of 2.0.1 was necessary; 1.0.2 would remain below the released
version. The tracked pubspec version was not changed. Build 97 was VALID before
this upload. All 75 focused app checks, 15 Fastlane checks and the iOS release
guards passed. Built the current working tree with lib/main.dart and production
API configuration, manually signed with the existing distribution identity and
profiles, exported and verified both app/widget versions and signatures, required
production entitlements and App Shortcuts. Apple accepted the upload at 15:13 UTC.
Processing and external beta review remain separate. No external group assignment,
beta-review submission, App Store submission, Android upload or backend deployment
was performed; the user requested a build to assign themselves.

## Production review submission

Explicitly authorised production submissions can use the following lanes. Use a new build number above all store uploads and set RELEASE_VERSION to the intended marketing version. Android submission sends a completed production rollout for review; it does not fall back silently to an unsubmitted edit. Apple submits for review and retains manual release after approval. Existing screenshots are preserved.

```bash
RELEASE_VERSION=2.0.1 bundle exec fastlane android submit build_number:99
RELEASE_VERSION=2.0.1 bundle exec fastlane ios submit build_number:99
```

Play credentials must be exported or configured in fastlane/.env. Android notes live in fastlane/release-metadata/android/en-GB/changelogs/<build>.txt. Apple notes are supplied by the submission lane. Do not retry a successful upload with the same build number; inspect store state first.

For the same signed IPA in TestFlight and App Review, upload once, wait for processing, then select the uploaded build without uploading again:

```bash
RELEASE_VERSION=2.0.1 bundle exec fastlane ios beta build_number:99 ipa:build/ios/ipa/flixie_app.ipa wait:true
RELEASE_VERSION=2.0.1 bundle exec fastlane ios submit build_number:99 ipa:build/ios/ipa/flixie_app.ipa uploaded:true
```

Release 2.0.1 (99) was submitted to Google Play production and Apple review on 10 October 2026 and made available to internal TestFlight testers.

## TestFlight build 101 — 11 October 2026

Built and uploaded 2.0.1 (101) from the current working tree, including the
community discovery filters and null community-rating fix. The signed IPA
passed release entitlement validation. All 41 focused community/Pick for Us
tests, 18 Fastlane tests and iOS release guard checks passed; focused analysis
of the community screen reported no issues. Apple processing completed and the
TestFlight lane succeeded. No App Review submission was made: the user explicitly
reserved submission for a later instruction. No Android or backend deployment
was performed.

## Android production build 101 — 11 October 2026

At the user's explicit request, built and submitted Android 2.0.1 (101) to
Google Play production with the Android Firebase Auth 24.0.1 session persistence
fix. The signed release bundle built successfully, the Google OAuth preflight
passed, and Fastlane committed the production edit with changes sent for review.
An independent Play API read confirmed production version code 101, release
status `completed`, and the en-GB note: “Fixed a bug that signed users out when
reopening the app.” This API status does not establish Google review approval or
public availability. The 34 focused auth tests passed before release; the native
emulator restart test remained unverified because instrumentation stalled (see
docs/testing.md). No Apple review submission or backend deployment was made.

## App Review submission 2.0.1 (101) — 11 October 2026

At the user's explicit request, reused the processed, VALID TestFlight build 101
and submitted it for Apple production review. The cancelled 2.0.1 submission
was DEVELOPER_REJECTED with build 100 selected. Preserved its en-GB release notes:
“Explore Flixie without signing in, plus performance improvements.” The existing
IPA passed signed release entitlement validation; App Store precheck passed and
Fastlane confirmed successful submission. Manual release after approval remains
selected. No duplicate binary upload, screenshot changes or backend deployment
was performed.

## TestFlight build 104 — 12 October 2026

At the user’s request, built/uploaded 2.0.2 (104) from the current working tree,
including recent milestone trophy shields, full Milestones-page trophies and
external movie/show HTTPS sharing. Production `lib/main.dart` and HTTPS API
selected explicitly; release guard and signed IPA capability checks pass. Relevant
focused regressions and four dedicated native sharing journeys passed before upload.
Apple processing completed and Fastlane distributed to internal testers. Independent
API check confirms VALID and membership in the existing all-builds Flixie group.
No App Review submission, Android release, backend or website publication. Shared
links/install redirects still require publishing the prepared website association
files and title routes.

Retained IPA: `build/releases/ios/2.0.2-104/flixie_app.ipa`. SHA-256:
`2196f8c92d079772c06454d9d28d5b08b9f40858d0fc6ca76cb528438fef778b`.
Apple build ID: `4b6267c6-59b8-41b9-8f7e-0a47fcde4e46`.

## TestFlight 2.0.2 (105) — 12 October 2026

User authorised shipping the exclusive Pip-in-3D alternate icon. Existing beta
lane built the current working tree with production Firebase/API, validated the
signed IPA, uploaded it and waited for Apple processing. Apple confirmed processing
and internal tester distribution at 21:41 London. PipGlasses is present in the
release IPA alternate icon dictionary. No App Store review submission performed.
Retained binary and SHA-256 manifest: build/releases/ios/2.0.2-105/.
SHA-256: df32487cc362b0537051649ecd44f8896a1286858faaaadc92daf3518ea0fa4d.
Future Pip artwork variants remain design assets, not selectable icons in this build.

## TestFlight 2.0.2 (106) — 12 October 2026

User authorised deploying the cold-start shared-title routing fix. Built the
current working tree using the existing production main/Firebase/API beta lane;
signed IPA validation and release guard passed. Apple finished processing and
internal tester distribution at 22:10 London. Focused startup routing checks:
21 pass; analysis clean. Signed simulator checks verified terminated-app HTTPS
movie/show links open Alien and Game of Thrones directly.

Retained IPA and manifest: build/releases/ios/2.0.2-106/.
SHA-256: a107c5eace4aa60c4c37e20c459f530d5e959a02bb058e98912829a638d15449.
PipGlasses remains bundled. No App Store review, Android, backend or website
release performed. Physical Messages/WhatsApp validation remains for user testing.

## Release 2.0.2 (107) — 12 October 2026

User authorised TestFlight upload, Apple production review submission and the
required backend reaction deployment. Last released Apple version independently
verified as 2.0.1 (101). Release notes saved at
`fastlane/release-metadata/ios/2.0.2/en-GB/release_notes.txt`; submission accepts an
explicit `notes_file` rather than replacing them with the old generic notes.

Current working tree built with production main/API. Signed IPA capability
validation passed; all 12 Pip reaction PNGs and PipGlasses alternate icon verified.
32 focused app checks, 19 Fastlane checks and iOS release guards passed. Backend
TypeScript checking and all 613 regressions passed on final commit d32441f.
Retained IPA/hash manifest: `build/releases/ios/2.0.2-107/`.
Apple accepted the binary at 23:53 London; processing and internal TestFlight
distribution completed at 23:58. Independent API confirms VALID, IN_BETA_TESTING
and membership in the Flixie group. App Store precheck passed; build 107 was
selected and successfully submitted for review at 23:59 London. Backend deployment succeeded and live `/healthcheck` returned App Healthy.
Production pipeline: https://github.com/lauradouglas/FlixieBE/actions/runs/38318691410.
Submission must reuse this uploaded binary and retain manual release after approval.

```bash
SLACK_RELEASES_WEBHOOK_URL='' RELEASE_VERSION=2.0.2 bundle exec fastlane ios submit build_number:107 ipa:build/releases/ios/2.0.2-107/flixie_app.ipa uploaded:true notes_file:fastlane/release-metadata/ios/2.0.2/en-GB/release_notes.txt
```

## Android production 2.0.2 (107) — 13 October 2026

User explicitly authorised Android production release. Google Play baseline
verified as production code 101. Built current app with production main/API,
Google OAuth preflight passed, all 35 focused Flutter checks passed. Signed AAB
contains all 12 Pip reaction assets. Retained binary/hash manifest under
`build/releases/android/2.0.2-107/`. Uploaded that exact bundle using the Fastlane
Play action with the production lane's settings (completed release, changes sent
for review, no fallback to an unsubmitted edit). Upload/commit succeeded at
00:06 London. Existing listing screenshots/metadata preserved; en-GB notes at
`fastlane/release-metadata/android/en-GB/changelogs/107.txt`. Google review and
public availability remain separate from successful submission.

## TestFlight 2.0.3 (108) — 13 October 2026

User authorised TestFlight deployment of current changes. App Store version
2.0.2 was independently READY_FOR_SALE, so marketing version is 2.0.3.
Built with production lib/main.dart/Firebase/API using existing signed lane.
Signed release entitlement checks passed; IPA verifies 12 Pip reaction assets
and 19 community Pip PNGs. Retained IPA/hash: build/releases/ios/2.0.3-108/.
86 focused app regressions, 19 Fastlane checks and iOS release guard passed.
Includes mixed Trending, guest signup section, genre Pips, 12 selectable reactions
and large previews/full-width tablet picker, loading Pip and recommendation
refresh card, and paired portrait/stacked landscape tablet Watch Plans.
Apple accepted upload at 14:50 London; processing and internal distribution
completed successfully. Independent API confirms build 108 VALID, IN_BETA_TESTING
and membership in the existing Flixie internal group. Apple build ID:
241d958f-4d9e-4e37-87cc-2c7ab1fb7565. Tester notes stored at
fastlane/release-metadata/ios/2.0.3/TestFlight.txt. Backend people-filter commit
8f26bc9 was already deployed successfully by another action; independently
verified production pipeline 38406606002. No duplicate backend deployment done.
No App Review submission or Android upload under this TestFlight request.

## TestFlight 2.0.3 (109) — 13 October 2026

User authorised another TestFlight release after the phone Trending media-label
refinement. Latest uploaded build independently verified as 108 before choosing
109. Built current app with production main/Firebase/API via signed build lane.
95 focused app checks, 19 Fastlane checks and release guard passed. Signed IPA
capabilities and build/version verified; 12 runtime emote assets confirmed.
Retained IPA and hash manifest: build/releases/ios/2.0.3-109/.
Tester notes: fastlane/release-metadata/ios/2.0.3/TestFlight-109.txt.
Apple processing and internal distribution completed at 15:59 London.
No production App Review submission, Android
upload or backend deployment performed under this request. Newly generated angry
v2, eye-roll, rubbish, loved-up, blushing and flirty/tongue artwork remains stored
source art rather than additional selectable reactions in this build.

## Apple screenshot refresh — 13 October 2026

User requested a corner Pip inside each native screen and fresh tablet captures, then selected seated Flixie-hoodie Pip. Presentation config now points at the existing transparent hoodie asset and includes it in input hashes. The Swift compositor clips the mascot inside the native screen frame and scales it separately for phones/tablets. Original captures are not altered. The movie-detail capture now uses The Odyssey with its frozen public backdrop; the internal `06-interstellar` scene key is retained for tooling compatibility. The movie slide uses the existing where-to-watch headline because the backdrop places friend ratings below the first viewport. Previous Apple outputs were backed up under `build/store-screenshots/pre-pip-2026-10-13/`. Fresh capture/render/visual review is in progress; no store upload has been performed.

**Completed local preparation:** Fresh eight-image iPhone and eight-image iPad sets rendered with hoodie Pip, inspected together in contact sheets, and validated against native image/source/artwork hashes. Full gallery: `fastlane/store-presentation/review.html`; overview previews: `iphone-overview.png`, `ipad-overview.png`. Screenshot files retain Apple-compatible native dimensions and opaque RGB output. No listing upload performed; user review/approval is pending.

**Placement revision:** On review, the user requested Pip slightly over the device edge. Compositor now restores the screen clip before drawing the mascot, offsets him left by 32% of his illustration width, and lets his feet extend below the frame by 12% of his illustration height. Native screenshots and dimensions are preserved. Phone and tablet composition previews inspected; upload remains unapproved.

**Three-pose screenshot composition:** User selected looking-down Pip perched top-right on Home (Movies, TV & friends) and TV progress (Never lose your place). Remaining slides alternate rear-view (movie details, watch plan, community) and front-facing hoodie Pip (watchlist, rating, profile). Mascot width increased from 23% to 26% of phone frame width and from 14% to 16% on tablets. Each slide stores its own Pip asset/position; all referenced artwork is hashed so changes require regeneration. Both Apple sets regenerated; no store upload authorised yet.

**Apple upload completed — 13 October 2026:** User approved the final three-pose screenshot set and requested upload. Created editable App Store 2.0.3 draft because live 2.0.2 screenshots are locked. Uploaded all eight iPhone and eight iPad screenshots through the screenshot-only lane, with the already-reviewed preview confirmation supplied via `DELIVER_FORCE=true`. Read back both collections: correct eight-image order, every source MD5 matches the local approved file, all 16 assets COMPLETE without errors. Version remains PREPARE_FOR_SUBMISSION; no binary upload or App Review submission performed. Public screenshots will change when 2.0.3 is approved/released. Evidence: `build/store-screenshots/apple-upload-2026-10-13/verification.json` and `upload.log`.

**Combined App Store submission completed — 13 October 2026, 17:22 London:** User explicitly approved cancellation of the earlier artwork-only review. Cancelled `27954beb-8002-435a-9f52-a2d2dd28b50f`, added 2.0.3 build 109 to a new app review draft and submitted. New submission `be125fac-c589-4ed7-919a-81251509225f` is Waiting for Review. Verified build 109, manual release, release notes, eight iPhone and eight iPad screenshots with matching source checksums/order, and both header/search artwork previews attached to submitted version. Apple represents the app/version as one review item including its listing assets. Proof: `design/app-store/creative-assets/apple-combined-review.png`; release evidence under `build/releases/ios/2.0.3-109/`. No new build upload, Android submission or backend deployment.

**Android Pip screenshot preparation/staging completed — 13 October 2026:** Applied the approved Apple headlines and three enlarged Pip poses to all 24 verified native Android captures: eight phone, eight 7-inch and eight 10-inch. Fresh capture attempts were blocked by emulator/ADB service timeouts and a native pumpAndSettle timeout; no partial or failed captures replaced the originals. The Android movie slide remains Interstellar rather than the new Odyssey backdrop, and native UI is from the existing verified sets. Experimental capture-harness changes were reverted; the functional change is Android Pip composition. All 19 presentation checks and 11 capture-runner checks pass. Staged all 24 new PNGs through Google Play API, verified every SHA-256 and each category’s order. Edit `17165304840054983059` intentionally uncommitted following the existing user-owned Console selection/submission workflow. Evidence: `build/store-screenshots/android-pip-upload-2026-10-13.json`; gallery: `fastlane/store-presentation-android/review.html`. No Android binary upload or release submission performed.

## TestFlight and App Store 2.0.3 (110) — 13 October 2026

User authorised TestFlight deployment and replacement of the current App Store submission build. Built current working tree using production main/Firebase/API. Includes content-sized Home carousel, compact spacing, four-line synopses and TV friend previews with separate movie/show state. All 46 focused app checks, 19 Fastlane checks and release guard passed; signed IPA validated. Retained binary/SHA-256 manifest under `build/releases/ios/2.0.3-110/`. Apple processed build 110 VALID and distributed to internal testers at 18:38 London. Replaced waiting build-109 review, preserving release notes/listing screenshots and manual release. Independent API confirms 2.0.3 build 110 WAITING_FOR_REVIEW, submission `fb43c623-039f-47e2-ad75-d992584d7b92`, eight iPhone and eight iPad screenshots. Verification: `build/releases/ios/2.0.3-110/app-store-submission.json`. No Android or backend deployment performed. Show-response badge/removed-membership fixes remain local backend changes requiring separate production rollout.

### Android Pip screenshots production submission — 13 October 2026

The user explicitly authorized applying the staged artwork to production. The API service account returned 403 for validation and commit, so the 24 uploaded images were selected through the authenticated Play Console asset library: eight each for phone, 7-inch tablet and 10-inch tablet, in Home/movie/watchlist/plan/rating/TV/community/profile order. The 24 new Pip composites were declared as AI-created or edited artwork. Saved and sent all three listing changes for review. Play Console shows **Changes in review**, with quick checks running and managed publishing off (publishes after approval). No app binary or release track was changed. Proof: `fastlane/store-presentation-android/google-play-screenshots-in-review.png`. This supersedes the earlier uncommitted/manual-selection status for these images; the API edit itself was not committed.

### Android 2.0.3 (110) production submission — 13 October 2026, 19:22 London

User explicitly requested a new production app submission. Built and retained signed production AAB with current working tree, production main/Firebase/API, 12 Pip emotes and 19 community Pips. Uploaded bundle and en-GB notes with Fastlane Supply; metadata/images/screenshots skipped to preserve listing work. Upload and commit succeeded. Independent API verifies production version code 110, completed rollout configuration, correct release notes. Play Console shows 2.0.3 Production / Start full rollout under Changes in review, with quick checks running and managed publishing off. Public release awaits Google approval. Evidence: `build/releases/android/2.0.3-110/`, including SHA-256 manifest, build log, track readback and review screenshot. Analysis found no issues; 19 Fastlane checks pass. Broader app tests passed 85, with two unchanged pre-existing stale expectations: Home subscription fixture still mocks movie-only trending, and cinema synopsis expects the former three-line cap. Auto-review rejected proposed updates as weakening assertions; neither test changed. No backend deployment was performed.


## TestFlight 2.0.3 (111) — 13 October 2026

User authorised TestFlight deployment of the current app changes. Built signed production IPA using `lib/main.dart`, production Firebase/API configuration and version 2.0.3 build 111. Includes the iframe trailer player with direct landscape, native YouTube controls, persistent close, portrait restoration and fade/black orientation transition. All 19 focused trailer/card checks, 19 Fastlane tests and the iOS release guard passed; signed IPA entitlements, version/build and landscape capabilities validated. Retained IPA, SHA-256 manifest and logs under `build/releases/ios/2.0.3-111/`.

Apple accepted the upload at 23:11 London and processed/distributed it at 23:16 London. Independent App Store Connect API confirms build `dc27fe13-2430-4ee2-9847-3d9c5c7056f2`, processing VALID, internal state IN_BETA_TESTING; existing Flixie internal group has automatic build access. Verification: `build/releases/ios/2.0.3-111/testflight-verification.json`. No App Store review submission/replacement, Android upload or backend deployment performed.


## TestFlight 2.0.4 (112) — 14 October 2026

User authorised TestFlight deployment. Built the current working tree with production main/Firebase/API, including availability-alert settings and inbox cards for films/TV, Popcorn Catch and current Home improvements. The initial 2.0.3 upload was rejected before acceptance because Apple had already approved 2.0.3; rebuilt with marketing version 2.0.4 and retained build number 112. No App Store review submission or replacement performed.

Validation: 26 focused app tests, 19 Fastlane tests (106 assertions), release guard and signed IPA entitlement validation pass. Production `lib/` analysis is clean. Broad analysis reports 36 diagnostics in archived performance harnesses, tests, preview tools and third-party source; these were retained/reported without suppressions. Native availability-alert journey remains unverified from the earlier simulator attempt.

Apple accepted the corrected upload at 22:30 London. Independent API confirms build `5007920f-cc1d-4800-b247-4361b1719d6f`, processing VALID, internal state IN_BETA_TESTING and automatic access for the existing Flixie group. Signed IPA, SHA-256 manifest, logs and verification: `build/releases/ios/2.0.4-112/`.


## TestFlight 2.0.4 (113) — 15 October 2026

User requested TestFlight deployment after approving Pip's performance and friend
challenge designs. Built the current working tree with production `lib/main.dart`,
Firebase and HTTPS API settings. All 24 focused Popcorn Catch tests, 19 Fastlane
checks (107 assertions), iOS release guard and production `lib/` analysis pass.
The signed IPA passed validation and Apple accepted the upload at 09:24 London.
Build processing/tester availability remains pending at the latest API check.
Retained IPA, SHA-256 manifest and logs under `build/releases/ios/2.0.4-113/`.
No App Store review submission, Android upload or backend deployment performed.
The new challenge service/database migration still requires a separate backend
rollout before its live functionality can be confirmed.


**Production backend verification — 15 October 2026:** A subsequent check of
API - Deploy run [38707759971](https://github.com/lauradouglas/FlixieBE/actions/runs/38707759971)
confirms backend commit `e410c32` had already deployed successfully. The production
migration step applied `20261014220000_popcorn_levels` and
`20261014230000_popcorn_challenges` at 09:47 London and reported all migrations
successfully applied before the API deployment. This supersedes the earlier
statement that the challenge backend rollout was pending. No duplicate migration
execution was needed.


## TestFlight 2.0.4 (114) — 15 October 2026

User authorised TestFlight deployment of the current working tree. Includes retro arcade chooser, Pip Pairs with outfit artwork and three difficulty modes, and Space Premiere with heart lives. All 65 focused game tests, 19 Fastlane checks (107 assertions), release guard and production lib analysis passed. Signed production IPA validated, game artwork/font confirmed bundled, and binary/SHA-256 retained under `build/releases/ios/2.0.4-114/`. Apple accepted upload at 13:12 London and processing/internal distribution completed at 13:17. Independent API confirms build `bc21773b-1d90-4890-96ec-bc5ad031c43b`, VALID and IN_BETA_TESTING. No App Review submission, Android or backend deployment. A subsequent full-round Popcorn regression and preview-only fixture correction were made after upload; they do not change the production binary.


## TestFlight 2.0.4 (115) — 15 October 2026

User explicitly authorised TestFlight upload of the audio-enabled app. Built current working tree with production main/Firebase/HTTPS API. Includes three quiet music loops, 17 game effects, saved music/effects switches and volume control, lifecycle/route audio handling and pausing action games for audio settings. Pip character voices excluded. All 76 focused game/audio checks, 19 Fastlane tests (107 assertions), release guard and production lib analysis passed. Native iPhone simulator check played all 20 files. Signed IPA entitlements validated; all 20 WAVs and native audio framework confirmed bundled. Retained signed IPA/SHA-256 manifest/logs at `build/releases/ios/2.0.4-115/`. Apple accepted upload at 14:24 London; processing and internal distribution completed at 14:29. Independent API confirms build `1b7dcfb4-6423-43fe-b637-bd140907ac36`, VALID and IN_BETA_TESTING. Tester notes at `fastlane/release-metadata/ios/2.0.4/TestFlight-115.txt`. No App Review submission, Android upload or backend deployment.


## TestFlight 2.0.4 (116) and watch backend — 16 October 2026

User authorised TestFlight and explicitly included the backend rollout. Signed production IPA built from the current working tree with production main/Firebase/HTTPS API, validated release entitlements, and retained with SHA-256/source manifest under `build/releases/ios/2.0.4-116/`. Includes independent watch-together logging, optional dates, favourite-first companions, external watch invites through signup, cumulative gold stars, separate watch comments, visible recommendation and companion avatars/personalised wording on Friends activity. Companion details remain excluded from Around Flixie. Review title/body redesign and movie-bestie statistics remain proposals.

43 focused watch/invite/router tests, 19 Fastlane tests (107 assertions), release guard and lib analysis passed. Backend CI passed 658 tests; explicit released-client watch payload regressions also passed. Backend commit `cb57d823dfec0427f6f9c5bc16c81a05c9e1c183` deployed through https://github.com/lauradouglas/FlixieBE/actions/runs/38900426784; both additive migrations applied before Azure deployment. Live nonexistent invite lookup exercises the new table and returns INVITE_CLOSED; unauthenticated existing user routes still return 401. Unrelated backend safety/availability edits were excluded.

Apple accepted the upload at 13:39 London, finished processing at 13:44, and confirmed internal distribution. Independent API verification: build `efa52ff0-e608-46d6-9e57-978cf298318d`, VALID and IN_BETA_TESTING. Tester notes: `fastlane/release-metadata/ios/2.0.4/TestFlight-116.txt`. No App Review submission or Android rollout.


## TestFlight 2.0.4 (117) and multiple-companion backend — 16 October 2026

User requested deployment after multiple-companion implementation. Backend commit `644a40bc1f36646824ca4cefc2de102051d6f681` deployed successfully through https://github.com/lauradouglas/FlixieBE/actions/runs/38909093629. All 660 deployed-source CI tests passed, migrations reported none pending, and production health/auth/external-invite read smoke checks passed. Unrelated backend changes remain excluded. Local working-tree verification passed 662 backend tests.

Signed production IPA built from current working tree with production main/Firebase/HTTPS API. Includes multiple Flixie friend selection with favourites first, independent recipient log/rate prompts, plural avatar display in Friends activity and watch history, persistent review shortcut and keyboard layout improvements. External invites remain a separate single-person flow. TV season ratings were captured as an idea during deployment and are not included.

All 27 focused watch UI checks, 19 Fastlane tests (107 assertions), iOS release guard and production lib analysis passed; signed entitlements/version/build validated. Native multi-watch Patrol test built but XCTest stalled before app launch on two attempts, so native end-to-end verification remains outstanding. Retained IPA, SHA-256/source manifest, logs and backend evidence: `build/releases/ios/2.0.4-117/`. Apple uploader reported successful transfer at 15:16 London (delivery `a468d74a-766f-4254-9950-2e0c444228e6`), alongside Apple API HTTP 500 responses which caused Fastlane to exit before processing/distribution. Subsequent upload-receipt API confirms COMPLETE with no errors/warnings and processed-build API confirms VALID (`a468d74a-766f-4254-9950-2e0c444228e6`). Finished metadata/distribution only, without reuploading: tester notes set and internal distribution succeeded at 15:31 London. Final independent API confirms VALID / IN_BETA_TESTING. Evidence retained in `apple-upload-state.json`, `testflight-verification.json` and `distribution.log`. No App Review or Android deployment performed.

## TestFlight 2.0.4 (118) and guest-game backend — 16 October 2026

User authorised TestFlight deployment, then explicitly included the guest-game backend rollout. Backend release was isolated from unrelated local safety/availability work in commit `963e21f290ac37ab9ec8a82d971c2cc8c4b85bdc`. Build, TypeScript checking and all 662 backend tests passed locally; production CI also passed 662 tests. Workflow https://github.com/lauradouglas/FlixieBE/actions/runs/38930481384 applied additive migration `20261016160000_guest_popcorn_rounds` before deploying Azure. Live smoke checks confirm health 200, guest-round issuance 201 with version 3/600 ticks/claim token/expiry, and unauthenticated claim/ranked starts 401. No real-account claims or leaderboard scores were posted by release checks.

Signed production IPA uses main/Firebase/HTTPS API, version 2.0.4 build 118. Includes Cinema notebook reviews and the optional watch-save-to-review continuation, plus playing games before signup and carrying a guest Popcorn round through signup for explicit score posting. 83 focused app tests, 19 Fastlane tests (107 assertions), release guard and production lib analysis pass. Native review-posting Patrol journey passes; phone/landscape/tablet/large-text keyboard coverage passes. Native iPad visual review and complete native guest signup/score posting remain unverified. Signing, version/build and bundled Pip artwork verified. Runtime source/artwork hashes remained unchanged during build. Retained IPA, SHA-256, source manifest, tester notes, check logs and backend evidence under `build/releases/ios/2.0.4-118/`. Apple accepted the upload at 17:27 London and completed processing/internal distribution at 17:32. Independent API verification confirms build `1d4ce5a8-60a0-4220-9a1e-93299b649d61`, VALID / IN_BETA_TESTING. Tester notes are set. Evidence is retained in `testflight-verification.json`, `release.json` and `upload.log`. No App Store review submission or Android rollout performed.


## Apple watch-entry screenshot refresh — 16 October 2026

User requested replacement of the outdated “Every watch. Your own rating.” App Store screenshot. Captured the current watch-entry UI through the isolated native Patrol fixture on dedicated iPhone 17 Pro Max and iPad Pro 13-inch simulators. The fixture now uses reduced motion so decorative loops settle, and its action selects the current Recommend pill. Focused fixture regression passes; both native captures and all 16 presentation provenance checks pass. Existing headline, Flixie wordmark and hoodie Pip framing are preserved.

Published 2.0.3 is locked, so created an editable 2.0.4 App Store draft. Replaced only the fifth (rating) screenshot in each en-GB device set. Read back all eight assets per set: replacement delivery COMPLETE, all source checksums match the local files, original order retained and the other seven screenshots per set byte-identical. Version remains PREPARE_FOR_SUBMISSION; no App Review submission or binary selection. Public screenshots change with the next approved release. Before/after API evidence, original-image backups and upload log: `build/store-screenshots/rating-refresh-2026-10-16/`.


## TestFlight 2.0.4 (120) — 16 October 2026

User authorised a TestFlight build and initially requested App Review, then explicitly revoked review submission and instructed immediate stop. Signed production main/Firebase/HTTPS API build 120 validated, with source integrity unchanged during build. Includes smaller Griddy Pip and removal of the signed-in Home catch-up banner. Guest Home design exploration is separate and is not in this binary. Apple processing and internal distribution succeeded: build `162854d5-fee8-4bbe-9deb-66bc6c8dddde`, VALID / IN_BETA_TESTING.

The submission command was interrupted at the user's stop instruction. Independent Apple read confirms version 2.0.4 is DEVELOPER_REJECTED, manual release, with no active review submission. Build 120 remains on TestFlight. Release notes and build selection were staged before interruption; existing screenshots were preserved. Do not restart or submit for App Review without a new explicit user request. Evidence: `build/releases/ios/2.0.4-120/review-stop-verification.json`. No backend or Android deployment.

## Apple and Android production submission 2.0.4 (123) — 17 October 2026

The user explicitly authorised Apple review, Android production and a compatible backend rollout. Existing TestFlight build 123 matches the current runtime source/assets exactly; its signed production entitlements were revalidated. Submitted that existing binary without reuploading. Apple independently confirms 2.0.4 build 123 WAITING_FOR_REVIEW, submission `a7c90066-ae78-4568-a6ac-22450fb79833`, manual release after approval, and the existing eight iPhone/eight iPad screenshots. Release notes include the optional signed-out tour, startup improvements, shared watches, reviews and Pip games. This new request supersedes the earlier stop instruction for build 120.

Built and retained signed Android production AAB 2.0.4 version code 123 using `lib/main.dart`, production Firebase and HTTPS API. Signature, merged-manifest version and unchanged runtime source hashes verified. Uploaded and committed to Google Play production with a completed rollout configuration and en-GB notes, preserving listing artwork. Independent API confirms production code 123. Play Console confirms Changes in review / Production 2.0.4 / Start full rollout, automated quick checks running and managed publishing off. Google approval/public availability is pending.

Validation: production lib analysis clean, 19 Fastlane checks/107 assertions and iOS release guard passed. Focused app checks passed 103 tests with one retained failure in `home_subscriptions_test.dart`: it expects no initial friend reads, while the startup flow now loads visible-card friend previews after reveal. Controller checks for bounded friend requests and reuse pass; no assertions were weakened. Full app regression/Patrol was not run.

Backend runtime source, package files and migrations already match successful production commit `061ed2d15c7a9a6609a30eede5b5020f4a8c3914`, deployed by https://github.com/lauradouglas/FlixieBE/actions/runs/38988233802. Independently verified successful backup, migration and Azure steps; exact deployed-source TypeScript and all 675 tests pass. Live API root returns HTTP 200. No further backend deployment or production migration was required. The older local deployment workflow was not published over production. An initial sandbox test attempt could not bind localhost; the unrestricted release verification passed.

Evidence and retained binaries: `build/releases/ios/2.0.4-123/` and `build/releases/android/2.0.4-123/`, including source/SHA-256 manifests, submission logs, Apple/API readbacks, backend checks and Google Play review screenshot.

## TMDB rating TestFlight 124 — 17 October 2026

User authorised TestFlight only after stashing unrelated work. Compared with 123, exactly four app source files changed for TMDB score selection, cached source refresh requests, source explanation and separate info button. Production 2.0.4 (124) uploaded and independently confirmed VALID / IN_BETA_TESTING; Apple build `7db338de-9f1b-4758-aa20-8bbdc71f4a3f`, tester notes attached. Nineteen focused app tests, clean lib analysis, release guard, 19 Fastlane tests/107 assertions and signed-entitlement checks pass. Source integrity unchanged during archive. Signed IPA/manifests/logs in `build/releases/ios/2.0.4-124/`. Existing Apple submission remains WAITING_FOR_REVIEW on build 123; no review submission/replacement performed.

## Combined release 2.0.4 (126) — 17 October 2026

User authorised all current app/backend changes for TestFlight, replacement Apple
submission and Android production. Production `lib/main.dart`, Firebase and HTTPS
API used for both signed builds. Includes weekly own-profile film diary with
calendar/companions, per-viewing cinema flag, compact profile links, TMDB scores,
startup/tour and existing shared-watch/game improvements. Source SHA-256 maps
match both builds (generated plugin registrants and cache directories excluded).
Android built from an isolated source copy; signed AAB version code 126 verified.
iOS signed production entitlements/version 2.0.4 (126) verified.

Backend `a9e459f` deployed successfully through run 39034529591: complete CI tests,
private pre-migration backup, additive cinema migration and Azure deployment all
succeeded. Local backend TypeScript and all 704 regressions pass; production API
healthcheck HTTP 200. No production fixtures seeded.

Client focused release batch: 93 passing tests and the retained known Home
subscription expectation failure (expects no initial friend reads; current flow
loads visible-card previews). No assertion weakened. Production lib analysis,
20 Fastlane checks/108 assertions and iOS release guard pass. Full app regression
and Patrol were not requested or run.

TestFlight build `124f6572-d228-45de-bd1b-1287879922f5` independently verified VALID /
IN_BETA_TESTING, notes attached. Google Play upload/commit succeeds; independent
production track readback confirms version code 126 with completed rollout
configuration and new en-GB notes. Public availability remains subject to Google
review. Apple replacement submission `50b88d60-263a-4314-a504-8c8fc58df2c0` independently verifies WAITING_FOR_REVIEW on build 126, manual release, and eight iPhone/eight iPad screenshots. Existing
screenshots/artwork preserved. Signed artifacts, hashes and verification logs:
`build/releases/ios/2.0.4-126/` and `build/releases/android/2.0.4-126/`.


**Darker navy screenshots and store name uploaded — 17 October 2026:** User approved uploading the final `#0A1424` navy / `#596980` fine-border artwork and explicitly authorised withdrawal/resubmission after being told the Apple review queue position may reset. User also explicitly requested the app name update. Backed up the prior 16 screenshot previews and metadata, withdrew submission `50b88d60-263a-4314-a504-8c8fc58df2c0`, uploaded eight iPhone/eight iPad presentations, and set en-GB name to **Flixie: Movies, TV & Friends**. Subtitle remains “Watchlists, ratings & friends”; description (including no-streaming explanation) and release notes verified unchanged. Independently read back all 16 COMPLETE assets in correct order with exact local MD5 matches. Same 2.0.4 build 126, same build ID `124f6572-d228-45de-bd1b-1287879922f5`, resubmitted as `91661de0-6f71-427b-9ca9-afed6bfd0176`; both version and submission independently confirm WAITING_FOR_REVIEW, manual release retained. These listing changes become public with the approved release; no new binary, Android upload, app theme or backend change. Evidence and previous-image backups: `build/store-screenshots/navy-2026-10-17/`, final readback `final-verification.json`. Automatic approval initially blocked withdrawal until the user provided explicit informed approval; no bypass used.


## Matching UK and US store artwork delivered — 17 October 2026

User explicitly requested matching Google Play screenshots/name and corrected scope to **both UK and US English**. This is a durable requirement for future store changes: verify `en-GB` and `en-US` separately. User also explicitly approved another Apple withdrawal/resubmission to correct US coverage, acknowledging the possible queue reset, and explicitly approved sending both Google locales for review.

**Google Play:** Regenerated all 24 presentations from existing native Android phone, 7-inch and 10-inch captures using approved `#0A1424` navy canvas, subtle `#596980` borders, lilac accents and positive friends/discovery/planning copy. Original app captures unchanged. Replaced all eight screenshots in each device category for both `en-GB` and `en-US` (48 listing placements); verified their order and both localized names in the Console review step. Both names are **Flixie: Movies, TV & Friends**. Existing localized short/full descriptions, no-streaming explanation, icon and feature graphic retained. Pip screenshot composites labeled as created/edited with AI. Sent exactly eight listing changes (name plus three device categories per locale) after explicit user approval; Console independently shows **Changes in review** with all eight UK/US rows. Managed publishing remains off, so approved changes may publish automatically. No bundle upload or track change by this work. UI proof: `output/store-clarity/google-play/uk-us-in-review.jpg`; saved publishing tree: `build/store-screenshots/google-navy-2026-10-17/publishing-in-review.txt`. Google server-side source checksums were not fetched; validation is local source/hash/dimension checks plus Console count/order/content evidence.

**Apple US correction:** API inspection found only explicit en-GB app-info and version localizations. With informed approval, withdrew `91661de0-6f71-427b-9ca9-afed6bfd0176`, added explicit en-US name/subtitle, description/support/keywords/release metadata and all 16 matching screenshots. Apple auto-created an empty US version locale when app-info US was added; verification caught missing description/notes, which were filled from the approved existing listing before resubmission. Existing UK content preserved. Independently verified both localized names/subtitles and all 32 COMPLETE image assets in correct order with exact local MD5 matches. Same 2.0.4 build 126/build ID `124f6572-d228-45de-bd1b-1287879922f5`, manual release; new submission `1dd36d12-8297-4e76-803f-a48b1eef8766`. Both version and submission independently **WAITING_FOR_REVIEW**. Evidence/backups: `build/store-screenshots/navy-us-2026-10-17/final-verification.json` and adjacent files. No new binary or backend deployment.

## No-streaming paragraph appended across both stores — 17 October 2026

User approved appending the recommended social/discovery paragraph to existing descriptions, preserving the rest. Completed in Apple and Google Play for both en-GB and en-US. Added: “Flixie brings your film life together: discover recommendations, share ratings with friends and plan what to watch next. Flixie doesn’t stream movies or TV episodes—you watch them through external streaming, rental or purchase services.” US uses “movie life”. Existing early no-streaming notice and external-service/subscription paragraph retained.

Apple accepted both description patches while version 2.0.4/build 126 remained WAITING_FOR_REVIEW; exact readback verified, no withdrawal needed. Google Play saved both full descriptions and submitted precisely two changes; Console shows both locale description rows under Changes in review, with automated quick checks still running. Managed publishing off. Evidence/backups: `build/store-screenshots/descriptions-2026-10-17/`; UI proof `output/store-clarity/google-play/descriptions-submitted.jpg`.

## Release-awareness TestFlight 2.0.4 (127) — 17 October 2026

User requested TestFlight deployment of the approved release labels and movie confirmation. Signed production main.dart build 127 uploaded successfully to Apple and independently verified VALID / IN_BETA_TESTING (Apple build b8d62414-6f7f-40d8-b7cd-0b064bdbd77e). Testing notes attached and internal distribution confirmed. Source hashes remained unchanged across the archive. Production lib analysis and iOS release guard pass; 25 focused feature/caller regressions passed during implementation. Artifacts, notes, source hashes and logs are in build/releases/ios/2.0.4-127/. Existing build 126 App Store submission preserved. Continue Watching backend filter is still local and was not deployed by this TestFlight-only request.

## Final Apple build replacement — 17 October 2026

User requested one final build update for the release submission. Withdrew the waiting build 126 submission and selected the already tested 2.0.4 (127), then resubmitted. Independent readback confirms version and submission WAITING_FOR_REVIEW, build 127, MANUAL release; submission 50211aa7-5ab0-4f88-8f90-920853a0a35f. UK and US descriptions, release notes and screenshot IDs match the saved pre-change listing exactly. Evidence: build/releases/ios/2.0.4-127/submission-before.json and app-store-submission.json. No new binary or backend deployment.


## Analytics public release 2.0.5 (128) — 19 October 2026

The user explicitly requested the entire current app on public App Store and Google
Play. Apple preflight showed 2.0.4 already READY_FOR_SALE on build 127; Google
production was 2.0.4 (126), so this release uses 2.0.5 (128). Saved runtime source
hashes remained unchanged throughout both builds. The PostHog public project token
is present in both signed artifacts; native automatic initialization is disabled.

Android signed AAB was uploaded to production with completed rollout and changes
sent for review. Independent Google API readback confirms version 2.0.5/code 128
and its intended consent-focused release note. This does not establish Google
review approval or public availability.

The signed iOS IPA passed production-entitlement validation; main app and Search
Widget both report 2.0.5 (128). Apple processing completed VALID, and internal
TestFlight distribution is independently confirmed IN_BETA_TESTING. Public App
Review submission succeeded. Independent readback confirms version
`c3b70c85-18c0-44e5-b5f6-110e81146c99` WAITING_FOR_REVIEW, build
`98ca6060-7e6f-4a09-8f62-bef7d6055fa2` (128), and AFTER_APPROVAL release. Both en-GB
and en-US have the intended release notes, descriptions and 16 COMPLETE screenshots.
There was no waiting prior submission to withdraw: 2.0.4 was already live.
Artifacts, hashes, verification and logs are in `build/releases/ios/2.0.5-128/`
and `build/releases/android/2.0.5-128/`. Public availability remains subject to
Apple/Google review; internal testers can use 128 and opt into analytics now.

For explicitly authorised public releases, the Apple submit lane now accepts
`automatic_release:true`; default behaviour remains manual release. Supplied
release notes are applied to both existing en-GB and en-US locales. The focused
release harness passes 20 tests/112 assertions. Existing analytics regressions
passed 23 tests, and the iOS release guard passed. The full regression suite was
not requested or run.

With separate explicit approval, the website privacy policy was updated to name
PostHog and private Slack analytics reporting. Corporate commit
`c4de5e92c6ac6292b3b813af362b50e2156c9bf6` deployed successfully; independent public
HTML checks verified the new disclosure and publication date. Website TypeScript,
production/prerender build and SEO/link checks passed. Its existing release
notification was authorised; mobile uploader Slack notifications were suppressed.


## Extra feature analytics release 2.0.5 (129) — 19 October 2026

User explicitly requested release to both public stores. Only five runtime Dart
files differ from the build128 source snapshot, all added search/detail usage
tracking. New signed IPA/AAB contain all four new event names and the expected
public PostHog token; iOS manual initialization remains disabled. Runtime source
hashes were unchanged during builds. Production lib analysis clean, 37 focused
analytics/search tests passed, 20 release harness tests/112 assertions and iOS
release guard passed. Full regression suite not requested/run.

Google Play production submission succeeded; independent API readback confirms
code129, version2.0.5, completed track release and intended en-GB/en-US changelogs.
This does not establish review approval/public availability. Signed AAB signature
verified with the existing upload key.

Apple processed129 VALID and distributed it internally in TestFlight. Replaced
waiting128 and resubmitted129; this restarted the review submission. Final API
readback confirms WAITING_FOR_REVIEW, AFTER_APPROVAL, build
`09201dac-bd24-4ad4-8d56-852ffc87353a`. Both locales' notes match; descriptions and
all prior screenshot IDs preserved. No backend/DB/website deployment. Uploader
Slack messages suppressed. Existing hourly live-release monitor now targets129,
with #analytics announcements authorized for each store once publicly live.
Google versionName remains2.0.5, so the monitor must verify code129 or its updated
public notes before announcing. Evidence: `build/releases/ios/2.0.5-129/` and
`build/releases/android/2.0.5-129/`.

## Signup and taste TestFlight 2.0.6 (130) — 24 October 2026

User requested TestFlight for phone testing. Includes contextual signup journeys,
device-local guest watchlist carry-through, optional Build your taste from Home
and Profile after the first saved action, and removal of the Home Make a Watch
Plan introductory card. Built current working tree with production main.dart,
HTTPS API and Firebase; emulator definitions excluded by release guards.
Production lib analysis, 53 focused signup/watchlist/taste checks, release guard,
and 20 release harness tests (111 assertions) passed. Earlier local native taste
journey evidence remains documented in docs/signup-testing.md.

Initial 2.0.5 (130) upload was rejected because the released 2.0.5 train is closed.
Rebuilt as 2.0.6 (130), without changing app source. Both signed artifacts passed
entitlement validation and source-hash comparison. Apple accepted the final
upload at 22:53 London, completed processing and distributed to internal testers
at 22:58. Tester notes attached. Evidence and retained IPA under
build/releases/ios/2.0.6-130/; rejected-version evidence under 2.0.5-130/.
No App Review submission, Android or backend deployment. Uploader Slack
notifications suppressed. Full regression suite was not requested or run.

## Signup polish TestFlight 2.0.6 (131–132) — 25 October 2026

User authorised the latest UI changes for TestFlight, adding provider and screenshot
feedback during the release. Build131 contains the guest-watchlist shared-sheet
confirmation/serialized navigation, immediate taste-route opening, single-item
favourite spinner with other hearts disabled, outlined rating/favourite actions
and purple confirmation tick. Apple independently confirmed VALID /
IN_BETA_TESTING (1dfe6f60-0b16-4d09-a833-3d19569ac86f).

Build132 additionally clarifies Favourites in taste, offers optional provider setup
through the existing searchable provider/logo sheet, and adds provider setup on
signed-in movie/show availability when no services are selected. The action waits
for saved-service loading and refreshes the page afterwards. Failed provider loads
cannot be saved as empty selections; retry is available. Signed-out movies use one
Log watch & rate action. Around Flixie feed friendship controls use accessible
icons to preserve author-name space. Signup username uses email-style keyboard;
episode confirmation includes larger season artwork with show fallback.

Build132's first archive was interrupted before the final feedback edits. The
retained final IPA/source manifest match; signed production entitlements and
production lib analysis pass. Final focused regression run:95 passed. Earlier
movie-loading failures were fixture issues from unmocked device guest storage
and stale generic prompt assertions; fixed without removing assertions. Release
guard and20 release-harness tests/111 assertions also passed for this release.
Apple accepted132 at11:48 London, completed processing/internal distribution at
11:54, tester notes attached. Artifacts/logs/readback under
build/releases/ios/2.0.6-132/. No backend deployment, App Review, Android upload or
Slack messages. Optional new referral-resolver endpoint remains undeployed.

## Guest Home and profile TestFlight 2.0.6 (133) — 25 October 2026

User authorised TestFlight deployment of the current app for phone review. Built with production main/Firebase/HTTPS API; source hashes matched after archiving and signed release entitlements validated. Includes current profile/taste/diary work, guest Home hierarchy, visible header signup, films-only Home Trending, local guest picks and sustained-use app-review timing. Production lib analysis, release guard and 20 release harness tests/112 assertions passed. Focused guest/native checks passed in preceding implementation; the existing signed-in Home friend-fetch expectation failure was documented and reproduced with the previous endpoint. Full regression was not requested or run.

Apple accepted the upload at 16:17:55 London, completed processing at 16:22:59 and distributed internally at 16:23:01. Independent App Store Connect read confirms build da211411-2683-40cf-8d92-74c83a35907d, VALID / IN_BETA_TESTING. Retained IPA, SHA-256/source manifest, tester notes and logs: build/releases/ios/2.0.6-133/. No App Review submission, Android upload, backend deployment or Slack messages.


## Guest diary, referrals and Pip TestFlight 2.0.6 (134) — 25 October 2026

Release in progress with explicit user approval for the production backend and
legacy referral conversion. Isolated backend commit
`4d081dceec9e7c738dea31ae52661afd0114cfe2` adds profile highlights, server-owned
Pip collection and backwards-compatible short referral codes. Backend local CI:
761 tests passed; exact release source also passed the real two-person local
PostgreSQL/HTTP referral journey. Deployment workflow 40239501655 takes a private
database backup, applies four additive migrations and waits for the alias-aware
API before converting codes and checking old-link resolution. Production outcome
is recorded below after verification.

Signed IPA 2.0.6 (134) includes guest diary/signup continuation, external-person
logging, referral visibility with capped saved-film prompts, Cinema Club Pip,
Pip peeks in, signup sharing/availability choices and final status-coloured
Watch together cards with partial recap navigation. App `lib` analysis and release
guards pass; release harness: 20 tests/111 assertions. Source manifest matches
the signed archive inputs. Production signing entitlements pass and PipPeeksIn is
declared for iPhone and iPad. SHA-256:
`60c58534c1052a9843300a8cddb4aba71fb9658d20089db2fa7816cd3b0ebeaf`.

Artifacts, source hashes, tester notes and logs are retained under
`build/releases/ios/2.0.6-134/`. Physical-device signup/link handling, icon changes
and push delivery remain on `docs/testing/pip-testflight-checklist.md`. No App
Review submission, Android release or Slack messages are authorised here.

Apple accepted the binary at 22:20 London and finished processing at 22:25.
Independent App Store Connect readback confirms build
`e2d9b7d5-999d-4372-8425-577c2e1a8892`: VALID / IN_BETA_TESTING, with en-GB tester
notes attached. Backend deployment verification remains pending below.

Backend workflow 40239501655 completed successfully at 22:29 London: 761 tests
passed, private pre-migration backup retained, all four additive migrations
applied, API deployed, 45 long referral codes shortened with legacy aliases
preserved. The conversion verified stored aliases for every converted account
and publicly resolved the first three old links to their new canonical codes.
Independent live readback confirms health 200, alias-aware resolver's expected
INVALID_REFERRAL_CODE response for a nonexistent code, and protected Pip route
401 without authentication. No production fixtures were created. Authenticated
phone/reward checks remain in the tester checklist.


## Header alignment TestFlight 2.0.6 (135) — 25 October 2026

User requested a TestFlight update for Pip's optical vertical centring beside
the Home wordmark. The 28px artwork and 48px target are retained. Focused analysis
passes; hot reload succeeded without runtime errors. Release guard and 20 release
harness tests/111 assertions pass. Source hashes matched the signed archive inputs
and production signing entitlements validate as 2.0.6 (135).

Apple accepted the upload at 22:43:30 London. At 22:58 the upload API still reports
PROCESSING with no errors or warnings (upload 7405e88b-818e-4b86-b5e2-8a0a3d3f1111).
Internal availability is not confirmed yet. The existing Fastlane process remains
running to attach tester notes when the build appears. Artifacts and status logs
are retained under build/releases/ios/2.0.6-135/. No backend changes or redeployment
were needed for this visual fix.


## Signup and guest Watchlist TestFlight 2.0.6 (136) — 26 October 2026

User requested TestFlight deployment of the current app. Signed production
main/Firebase/HTTPS API IPA validated as 2.0.6 (136); source hashes remained
unchanged across the archive. Production lib analysis, 20 focused setup/onboarding/guest
Watchlist tests, iOS release guard and 20 release harness tests/112 assertions pass.
Full regression and Patrol were not run for this upload.

Apple accepted the upload at 10:32:46 London, finished processing at 10:37:23
and distributed internally at 10:37:24. Independent App Store Connect readback
confirms build `167bc7c2-69ff-496c-a8b9-e95990e414f0` is VALID / IN_BETA_TESTING,
with tester notes attached. Artifacts, source manifest, tester notes and logs
are retained under `build/releases/ios/2.0.6-136/`. No App Review submission,
backend deployment, Android upload or Slack messages were performed.

## Rating share cards TestFlight 2.0.6 (137) — 26 October 2026

User authorised TestFlight. Built the current working tree with production
main/Firebase/HTTPS API. Includes redesigned rating cards, colour/Pip options,
Quick share with referral clipboard and Photos actions, and quieter automatic
session recovery. Production lib analysis clean; 65 focused sharing/auth tests,
iOS release guards and 20 release harness tests/112 assertions passed. Source
hashes remained unchanged during archive and production signing validated.
Apple accepted the upload at 14:39 London and finished processing at 14:44.
Independent readback confirms build `50f72c0c-a2a4-4cca-8528-945fc0f7979b` is
VALID / IN_BETA_TESTING. Tester notes attached. Evidence and signed IPA retained
in `build/releases/ios/2.0.6-137/`. No App Review, backend or Android deployment;
Slack notifications suppressed. Instagram Link sticker insertion remains manual.

## Charcoal dark-mode TestFlight 2.0.6 (138) — 26 October 2026

User authorised the dark-mode trial for TestFlight. Only app_theme.dart differs
from build137's source manifest. Production analysis clean; all15 focused brand/
contrast tests, release guard and20 release harness tests/112 assertions passed.
The earlier broader appearance run has a missing AuthProvider fixture failure;
no assertions were weakened. Signed release entitlements validated; source hashes
unchanged across archive. IPA and evidence retained at build/releases/ios/2.0.6-138/.
Apple accepted the upload at15:34:58 London. At15:42 it remains pending processing
and is not yet in the builds list; internal TestFlight availability is unconfirmed.
Fastlane remains running to attach the supplied tester notes when it appears.
No App Review, backend or Android deployment; Slack notifications suppressed.


## Blue-purple release and diary store screenshots — 26 October 2026

User explicitly requests updated Apple/Android store screenshots, TestFlight upload and App Review submission of the current blue-purple local build. Build 138 is the earlier charcoal trial; 139 is being archived from the current source. Screenshot preparation replaces the generic profile slide with the production film diary, shown second, within each eight-image set. Solo fictional watches illustrate ratings and personal notes. Presentation backdrop matches production `#151522`. Capture, upload and review outcomes will be recorded after verification.


Build 139 archive completed at 16:38 London. Signed production entitlements and unchanged source hashes verified; production Dart analysis clean. Focused appearance/screenshot checks: 16 passed; Watch Plan checks: 41 passed; release harness: 20 tests/112 assertions; release guard passed. Apple accepted the TestFlight binary at 16:41:18; processing/internal distribution still pending. The screenshot-only fixture needed updated library hydration and current TMDB-score fields. Native inspection found stale LiveTest overlay text at the top edge; the capture harness now repaints views after clearing the label, with corrected captures queued. No full regression run or Slack messages.

Apple finished processing build 139 at 16:47:30 and distributed internally at
16:47:31. Independent readback confirms `0e6198bb-0f9b-4df8-80f1-b3e3aeb0c0cc`,
VALID / IN_BETA_TESTING, with tester notes attached. This supersedes the pending
processing status above. Store listing screenshot refresh/submission remains in progress.


Apple screenshot upload completed at 17:05 London. All 32 en-GB/en-US iPhone/iPad images independently match local MD5 checksums and configured order, with diary second. Submitted 2.0.6 (139) at 17:07:19. Independent API read confirms version and review `11def773-6136-4cba-931e-2b5fb57f14cc` are WAITING_FOR_REVIEW, attached build `0e6198bb-0f9b-4df8-80f1-b3e3aeb0c0cc` is VALID, and the existing AFTER_APPROVAL release policy is preserved. Evidence: `build/releases/ios/2.0.6-139/app-review-state.json` and `build/store-screenshots/blue-purple-2026-10-26/apple-verification.json`.

Android initial screenshot instrumentation accidentally included standalone AuthSessionPersistenceTest (requires its own local auth emulator) and widget tests before stalling. Capture now passes the Gradle MainActivityTest class filter only; 12 capture-runner and 19 presentation checks pass, including the subprocess environment regression. The focused phone recapture passes after a cold restart; tablet capture and UK/US Play listing update remain in progress.


## Password and review timing release 2.0.6 (140) — 26 October 2026

User authorised replacing the pending Apple submission and submitting Google Play. Source differs from Apple 139 only in auth_ui.dart (hyphens accepted), app_review_policy.dart (48 hours/two days/three distinct actions), and app_review_idle_gate.dart (four seconds idle). The 120-day cooldown remains. Production lib analysis, 19 focused password/review tests, release guard and 20 release harness tests/112 assertions pass. Signed builds/uploads are in progress; final store states will be recorded after verification. Existing Apple AFTER_APPROVAL policy and store screenshots are preserved. Slack notifications suppressed.

Google accepted the Android upload at 17:38 London. Independent API readback confirms production version 2.0.6, code 140, status completed. Signed bundle, checksum and matching source manifest retained in build/releases/android/2.0.6-140/. Apple accepted the binary at 17:36:42; processing and replacement submission remain pending.


Android native focused captures passed for phone (1080×1920), 7-inch (900×1600) and 10-inch (1440×2560). All 24 framed sources pass source-hash/dimension validation; identical UK and US copies retained. Google Play editor verified all 48 placements in configured order with diary second, and both localized names/descriptions unchanged. Saved and submitted six screenshot-category changes (three categories × en-GB/en-US). Google required restarting the already pending Android 2.0.6 production review to include them; final Publishing overview shows all six screenshot changes alongside that release under **Changes in review**, with automatic quick checks still running. This task did not build or upload the existing Android production bundle. Managed publishing remains off. The 24 new screenshot assets are labeled for existing AI-generated Pip artwork; the unchanged app icon/feature graphic labels were left alone. Google server checksums were not available through this UI workflow; local hashes, source dimensions and Console content/order were verified. Evidence: `build/store-screenshots/blue-purple-2026-10-26/google-final-verification.json`, `google-review-dom.txt` and `google-review.jpg`. Dedicated screenshot simulators/emulator shut down after capture. No Slack messages or backend deployment.

Apple finished processing at 17:42:19 London and distributed build 140 internally at 17:42:20. Cancelled build 139's pending submission, selected 140 and successfully resubmitted at 17:44:11. Independent API readback confirms version 2.0.6 WAITING_FOR_REVIEW, attached build c9410ddb-7ce3-4317-a67e-e92c84fbf6bb / 140 VALID, release type AFTER_APPROVAL. Evidence, IPA and source/checksum manifests: build/releases/ios/2.0.6-140/. Both requested store submissions are complete; store approval/public availability is not asserted. No backend deployment or Slack messages.


## Floating navigation and startup branding — TestFlight 2.0.7 (144), 29 October 2026

Built the current app with production Firebase/API configuration and uploaded the
signed 2.0.7 (144) IPA to App Store Connect at 23:05 London. Apple completed
processing at 23:10:43; internal TestFlight distribution succeeded at 23:10:44.
No App Review submission, external beta distribution or Android deployment was requested.

The IPA was checked for production push/Apple Sign In/universal-link entitlements,
its release version/build, the new FlixieStartup launch storyboard, and exact
shared wordmark bytes. Source hashes were unchanged during archive. The changed
app regression set contained 261 tests; stale rating-button/Overview-genre
finders and a missing collection auth fixture were corrected without weakening
save/retry, wrapping or collection-action assertions, and their focused reruns
passed. Release configuration guard checks passed.

The app's avatar-border selector requires the additive earned-only backend
endpoint. Deployed only its route, service and regression test as
`ea1e65e11bf2f5b4fa4bb4ad2c96db68b56c5ba6`. Local typechecking and all 799 backend
tests passed with zero skipped tests; the production workflow passed its own
regression, private backup, migration and deployment gates:
https://github.com/lauradouglas/FlixieBE/actions/runs/40969440115 . Production
healthcheck returned `App Healthy`. No new database migration was required;
local Firestore rules/index changes and fixture scripts were excluded. The
workflow was explicitly dispatched with Slack notifications disabled.

IPA, source hashes, validation, deployment confirmation and test evidence are in
`build/releases/ios/2.0.7-144/`.

### Apple screenshot refresh — 30 October 2026 (prepared, review pending)

Refreshed all eight iPhone and eight iPad native captures for the current Home,
film diary, watch availability, community, watch plans, watchlist, watch logging
and TV progress screens. iPhone captures show the charcoal translucent native
floating navigation, including movie/show routes. The first two scenes remain
Home and diary. Interstellar is the released-film availability example.

Native capture used the isolated fictional screenshot account and production
screens through `tool/store_screenshot_preview.dart` and
`python3 scripts/capture-store-preview.py`. This companion artwork tool avoids
the XCTest/live-test scheduler launch failures encountered during this refresh;
the Patrol harness remains the device interaction regression suite. It captures
native simulator PNGs only after checking route identity, decoded artwork,
runtime errors and unexpected fixture requests. Dedicated simulators are shut
down after capture. No production account or data was modified.

Capture exposed an iPad portrait Home layout failure: intrinsic measurement of a
LayoutBuilder descendant, followed by an unbounded vertical Expanded in populated
watch plans. Removed intrinsic sizing and used natural card heights. Focused
coverage includes the production populated tablet Home and responsive layouts.
This layout fix is newer than TestFlight 2.0.7 (144); no new binary was uploaded
as part of preparing artwork.

Evidence and previous-artwork backup:
`build/store-screenshots/apple-refresh-2026-10-30/`. Readiness manifests record all
eight expected routes per device with decoded images and no runtime/unconfigured
API errors. Validation: 14 focused Flutter tests, 12 capture-tool tests,
19 presentation tests, and targeted Flutter analysis passed. Rebuilt native apps
were used for the final captures. Framed images retain native dimensions and
opaque RGB format; en-US uses byte-identical copies of the en-GB artwork.

Finished review gallery: `fastlane/store-presentation/review.html`. The existing
review-before-upload rule above still applies. No App Store version creation,
screenshot upload or App Review submission has been performed for this refresh.

**Apple upload completed — 30 October 2026, 11:42 London:** User approved the
finished refresh and requested upload. Created editable App Store 2.0.7 draft
`a59f7768-96a5-4ad8-a20d-fdc444967a99` because live 2.0.6 artwork is locked.
Uploaded all eight iPhone and eight iPad screenshots in both en-GB and en-US
(32 placements). Independent API readback verifies approved filename order,
matching local MD5 checksums, and every asset COMPLETE without delivery errors.
Version remains PREPARE_FOR_SUBMISSION; no binary upload or App Review submission
was performed. Public artwork changes when the version is approved and released.
Evidence: `build/store-screenshots/apple-upload-2026-10-30/verification.json`,
`upload.log` and `draft.log`. The earlier preparation-only pending status is
superseded by this approved upload record. No Slack messages were sent.

## TestFlight 2.0.7 (145) — upload rejected, 30 October 2026

Prepared the clearer analytics consent sheet with expandable full privacy details
and the lighter native navigation with the original neutral selection. All 46
focused consent/navigation/tablet checks and the iOS release guard passed.
Concurrent workspace edits were detected during the first archive, so it was
withheld and rebuilt from an isolated copy at `/private/tmp/flixie-testflight-145`.
The final snapshot hashes were unchanged throughout that archive; signed IPA
entitlements validated as 2.0.7 (145).

Apple rejected the upload with error 90534, “Unsupported SDK or Xcode version.”
The selected installation reports Xcode 27.2 (27B52); only
`/Applications/Xcode.app` was found. Build 145 was not accepted by TestFlight.
Rebuild with an Apple-supported release/RC toolchain before retrying; do not
alter SDK metadata to bypass validation. No App Review submission, external beta
distribution, backend deployment or Slack notification was performed.
Evidence and IPA: `build/releases/ios/2.0.7-145/` (frozen build/test logs, source
hashes, IPA SHA-256 and upload rejection log).

### Supported Xcode retry — 30 October 2026

Installed Apple's downloaded Xcode 27.1 (27A9275) alongside the existing Xcode as
`/Applications/Xcode-27.1.app`. First-launch checks passed. The release commands
use `DEVELOPER_DIR` explicitly; the global developer directory was not changed.
With explicit user approval, deleted the regenerable `build/app`,
`build/ios_integ` and `build/ios` folders, then the isolated copy's `output` and
`design` directories to make room. Source and saved release artifacts were retained.

Rebuilt the unchanged frozen app source as 2.0.7 (145). Signed entitlements
validated, and IPA metadata confirms Xcode 27A9275 / iphoneos27.1. Apple accepted
the upload at 12:55:07 London; processing was pending immediately afterward.
The previous rejected IPA is retained as `xcode-27.2-rejected.ipa`; the supported
IPA, SHA-256, build/upload logs and frozen-source checks are in
`build/releases/ios/2.0.7-145/`. No external beta distribution, App Review
submission, backend deployment or Slack message was performed.

## US American-English screenshot sets — uploaded, 30 October 2026

Prepared 40 new US images: eight iPhone (1320×2868), eight iPad
(2064×2752), and eight each for Android phone (1080×1920), 7-inch
(900×1600) and 10-inch (1440×2560). These are actual `en-US` app
captures with US presentation copy, the US watch-provider selector, and
American spelling in fictional fixture posts/synopses (“favorite”, “program”).
Film/films remains unchanged. The approved design and Home → diary →
availability → community → plan → watchlist → rating → TV order are retained.

The capture preview now waits for Android viewport metrics before building,
checks rendered network-image pixels, and settles image fades after precaching.
Visual review caught and corrected TV poster placeholders in two Android sets.
`--scene <scene-id>` supports a focused recapture only when a complete existing
capture and readiness record are available. The final iPad synopsis correction
reused the existing native app with a Dart hot restart; its final native PNG and
readiness record were verified before recomposition.

US uploads use the separate presentation roots documented above. The old
UK-worded US mirrors were moved out of the default GB upload folders into
`output/us-store-screenshots-2026-10-30/previous-us-copies/`. All 80 UK native and
framed images remain byte-identical. No UK artwork was regenerated.

Validation: 40 native scenes with `en-US`, no runtime errors or unexpected
fixture requests; all 40 final PNGs opaque RGB with current source/output hashes;
all five sizes visually reviewed. The expanded visible-text audit found no
remaining regional British spellings or movie/movies labels. Two fixture widget
tests, 34 Python screenshot checks, six focused Fastlane screenshot tests and
targeted Flutter analysis pass. Dedicated capture simulators/emulator are shut
down. The full regression suite was not run.

Review galleries: `fastlane/store-presentation-en-US/review.html` and
`fastlane/store-presentation-android-en-US/review.html`. Five contact sheets,
archived readiness evidence and final verification are under
`output/us-store-screenshots-2026-10-30/`.

**Status: uploaded following the user’s explicit “upload please” approval.**
Apple: 16 US screenshots uploaded to 2.0.7; all 32 US/UK placements verified
for order, MD5 and COMPLETE processing. Version remains PREPARE_FOR_SUBMISSION.
Google Play: 24 US screenshots uploaded and saved in the correct order across
phone, 7-inch and 10-inch groups. Console confirms “Changes ready to send for
review”. UK artwork and listing text were preserved. No binary upload or review
submission was performed for this screenshot task. Upload evidence is in
`output/us-store-screenshots-2026-10-30/upload/`.

## Icon-only floating navigation — TestFlight 2.0.7 (146), 30 October 2026

User requested TestFlight for the current app. Froze source at
`/private/tmp/flixie-testflight-146` and built with production main/Firebase/HTTPS
API and explicit supported Xcode 27.1 (27A9275, iphoneos27.1). The signed IPA
validates as 2.0.7 (146); all 1,012 frozen input hashes remained unchanged during
the archive. Includes icon-only Search/magnifying-glass navigation, light/dark
glass, compact scrolling, overlay content with measured scroll-tail clearance,
and movie cache refresh when opening a notification, plus current app work.

Validation: 49 focused app regressions passed against the frozen source; 22
Fastlane tests / 123 assertions passed; iOS release guard passed. Full lib
analysis reports no errors/warnings and 29 existing informational lint notices.
The full regression suite was not requested or run. Source comparison, signed
IPA/SHA-256, notes and build/upload logs are in `build/releases/ios/2.0.7-146/`.

Apple accepted the binary at 14:09 London. Processing completed and Fastlane
confirmed internal tester distribution at 14:16:59 London; tester notes attached.
Independent Apple readback at 14:18 confirms VALID / IN_BETA_TESTING
(Apple build `90212407-80dd-4367-954e-2d9c0856e978`), retained in the release evidence. No App Review submission, external beta distribution,
backend deployment or Slack message was performed. The avatar-border migration
and second-check availability-alert worker remain local backend work; this app
release does not activate them.

### Avatar border production follow-up — 30 October 2026

Production inspection confirmed that the existing border endpoint is deployed
(commit ea1e65e), but UserProfileBadge still rejects FRAME preferences. Prepared
only the additive constraint migration and its database regression on isolated
branch codex/fix-avatar-border-save, commit a4570d87ea57e3f227b2d37e1b9cb71be003ef7c.
TypeScript checking and all 800 backend tests pass. Draft PR:
https://github.com/lauradouglas/FlixieBE/pull/152.

Automatic approval review rejected a direct main push because production
deployment was not explicitly authorised. The separate review branch and draft
PR were published; main, the production database and deployed API are unchanged.
Await explicit merge/deployment approval. Use the existing backup → migrate → API
workflow; do not run production migrations locally. This fix requires no new app
build and does not include the pending availability-confirmation worker.

**Deployment approved and completed:** The user explicitly approved deployment.
Merged PR #152 as `0ba90cd26edface60e161d977311ec088044cfe7` and manually ran
https://github.com/lauradouglas/FlixieBE/actions/runs/41073711624 with Slack
notifications disabled. Build/regression, private database backup, migration and
Azure deployment all succeeded; the Slack job was skipped. Read-only production
verification confirms the avatar-border migration is applied and all supported
FRAME preferences are allowed. All 800 backend tests passed. No new app binary
is required; retry Save changes in the current TestFlight build. The availability
confirmation worker is excluded from this release and remains undeployed.
Evidence: `build/releases/backend/avatar-border-2026-10-30/`.

## Light startup and challenge opening — TestFlight 2.0.7 (147), 30 October 2026

User requested TestFlight for the current app. Frozen source:
`/private/tmp/flixie-testflight-147`. Built and signed using supported Xcode 27.1
(27A9275 / iphoneos27.1), production `lib/main.dart`, Firebase and HTTPS API.
Includes darker light-mode startup wordmark, adaptive iOS launch artwork and
background, saved appearance for the Flutter native placeholder, and disabled
challenge Log & rate actions until their configured opening instant. The system
launch screen follows device appearance; the Flutter placeholder follows the saved
app preference. Physical cold-launch visual verification remains outstanding.

All 27 focused startup/challenge regressions passed against the frozen source;
release entry-point guard and signed IPA entitlement validation passed. All 1,030
frozen source hashes remained unchanged. The broader appearance settings test has
an existing missing AuthProvider fixture failure reported in the originating chat.
No full regression suite was run. Saved IPA, SHA-256, source integrity, validation,
test/build/upload logs and notes: `build/releases/ios/2.0.7-147/`.

Apple accepted the upload at 16:02:51 London. Processing is pending. No App Store
review submission, external beta distribution, backend deployment or Slack message.
To make room, removed only regenerable simulator build output and temporary build
146 output; retained source and saved release IPAs/evidence.

## Production submission 2.0.7 (147) — 30 October 2026

User explicitly requested the newest Flixie versions for production. Apple:
submitted existing validated TestFlight build 147, updated en-GB/en-US release
notes, and retained approved screenshots. Precheck passed. Submission finished at
16:30:05 London; independent readback confirms 2.0.7 WAITING_FOR_REVIEW, build
`96f21cd9-40d0-4b51-bb0f-860581c23341`, release type AFTER_APPROVAL. Evidence in
`build/releases/ios/2.0.7-147/production-submit.log` and `production-status.json`.
Build 147 had already completed TestFlight processing at 16:13:09 and internal
distribution at 16:13:11; this supersedes the pending-processing note above.

Android previously had 2.0.6 (140) on production. Built signed 2.0.7 (147) from
the same frozen app source, adding Android platform files and the complete local
Firebase App Check plugin to the release snapshot. Google OAuth preflight passed.
Source integrity has only expected generated local.properties/registrant changes.
The shared startup/challenge regressions had passed (27 tests). Uploaded bundle
and localized release notes to production with status completed and
changes_not_sent_for_review=false; Google committed successfully at 16:36:34
London. No screenshot or listing-text upload was performed by the binary command.
Bundle, SHA-256, source manifest, build/upload/readback evidence:
`build/releases/android/2.0.7-147/`. Store approval and public availability are not
asserted. No backend deployment or Slack message.

30 October review fix: isolated 2.0.7 (148) from the verified 147 snapshot with six app source changes, preserving unrelated workspace work. All 22 focused widget/contract tests and targeted analysis passed; two iOS Patrol review journeys passed. Supported Xcode 27.1 produced the signed release IPA; app/widget versions and required entitlements verified, 1030 frozen inputs unchanged. Apple accepted the upload, processed it, and distributed it to internal TestFlight testers at 21:47. The App Store version remains DEVELOPER_REJECTED with build 147 selected and original AFTER_APPROVAL policy, per the user’s TestFlight-only decision. No Slack message. Artifact/log/source evidence: `build/releases/ios/2.0.7-148/`.

Android 2.0.7 (148): user explicitly selected Google Play production. Built the signed AAB from the same frozen app source; 1086 source inputs checked, only expected generated Android local.properties/registrant changes. Signed jar verified. The two selected Patrol review journeys passed on Flixie_Patrol emulator; the aggregate command still exited 1 on the unrelated auth-session fixture without required authPhase (see testing.md and native-test-results.xml). Uploaded the prebuilt AAB and UK/US release notes only, without metadata/image uploads or Slack. Google committed the production release at 21:53:07; API readback confirms completed version code 148. Evidence: `build/releases/android/2.0.7-148/`. Approval and public rollout require separate Console verification.

Final Google Console verification: only Production 2.0.7 (148), Start full rollout is shown under Changes in review, with quick checks running. Store listings are not included in this submission. Screenshot/readback: `build/releases/android/2.0.7-148/google-review.png` and `.txt`. Google approval/public availability remains pending. The separately published ten ASO listing changes (submission 74) were explicitly retained by the user after the incorrect held-state report was corrected.


## Released iOS baseline confirmed — 31 October 2026

User supplied an App Store Connect screenshot showing iOS version 2.0.7,
build 148, Ready for Distribution, and confirmed this build is out. This
supersedes the older withdrawn/TestFlight-only status above. Use build 148 as
the released iOS baseline when reviewing pending changes. Android's recorded
build 148 submission still needs current public rollout verification.

Local retained build-148 archive measurements: Android AAB 120.54 MB; iOS IPA
97.65 MB. Both contain 35.23 MB of Flutter assets before ZIP compression
(31.99 MB compressed). These archive sizes are not device download/install
sizes. Cleanup must preserve unreleased workspace changes and account for
dynamic asset names (including popcorn animation frames).


## Local release size audit — 31 October 2026

Built current workspace release AAB and signed App Store IPA locally with the
same 2.0.7 (148) labels/configuration as retained release artifacts; no upload,
submission or deployment. Xcode 27.1 used for the IPA. These comparison artifacts
must not be uploaded under the already-used build number. Evidence and logs:
`build/releases/size-audit-2026-10-31/`.

Android AAB: 120,539,270 → 120,292,976 bytes, 246,294 bytes smaller (0.20%).
iOS IPA: 97,648,364 → 97,655,277 bytes, 6,913 bytes larger (0.01%).
Uncompressed archive contents shrink by 6,512,385 bytes on Android and
1,908,908 bytes on iOS. Bundled raw assets shrink by 1,856,346 bytes on both,
but compressed asset entries grow by about 42 KB: the original archive
compression already absorbed most PNG encoding overhead. Current code includes
unreleased features, so this is a net comparison, not isolated cleanup savings.
These sizes do not predict store-delivered download or installation sizes.
Android jar signature verifies; iOS signed entitlement verification retained
with the artifacts.

## First-open discovery and reminders — TestFlight 2.0.8 (149), 4 November 2026

User authorised the reminder migration, backend deployment and a new TestFlight
build. The isolated app source preserves released 2.0.7 (148), recovered against
its retained SHA-256 manifest and Git history, plus 22 discovery/first-open,
search-entry, reminder and consent-deferral files. Separate acquisition changes
and other local workspace work are excluded. Source is frozen at
`/private/tmp/flixie-testflight-149`; a complete portable source archive is retained
in `build/releases/ios/2.0.8-149/source.tar.gz` so later cleanup cannot lose the
baseline needed for another isolated release.

All 86 frozen-source focused app checks and both dedicated iOS Patrol journeys
passed, with no native skips. The first native attempt found a missing copy of
the existing Flutter preparation script; restored it and reran successfully.
Focused Dart analysis has no errors; nine brace-style infos remain. Xcode 27.1
(27A9275 / iphoneos27.1) produced the signed 93.17 MiB IPA. App/widget versions
are 2.0.8 (149), production entitlements passed and all 1,085 frozen source inputs
remain unchanged. No App Review, external beta or Google Play submission.

Apple accepted the upload at 12:54:31 London, finished processing at 13:02:12
and distributed it to internal TestFlight testers at 13:02:14. Final API readback
confirms VALID / IN_BETA_TESTING for 2.0.8 (149), with external beta still
READY_FOR_BETA_SUBMISSION. Public App Store 2.0.7 remains READY_FOR_SALE.
Source, IPA, checksum, build settings, logs and integrity evidence are in
`build/releases/ios/2.0.8-149/`. Do not rebuild or reupload build 149 while Apple
is processing the accepted binary.

Backend release 0b191ed22328712e9d989799b26f0757c2cd4ea5 passed all 910 tests
locally and the CI release gate, backed up the database, applied the additive
20261104140000_return_reminders migration and deployed to Azure successfully in
run 41830472042. Health is App Healthy; the new unauthenticated endpoint returns
401. Read-only SQL confirms the expected table, index, timestamp types and zero
opted-in/eligible accounts. User explicitly approved **Enable opt-in reminders**;
RETURN_REMINDERS_ENABLED=true is saved/read back and the hourly workflow is active.
Automatic approval review rejected an extra immediate worker test, which was not
run; configuration/database verification is read-only and normal scheduling is
retained. No user was opted in and no live reminder was sent by this release.

### Release notification switch — 5 November 2026

Release-status posts are disabled by default at the user's request. Keep the
existing webhook configured; no webhook replacement is needed to turn posts back
on. For a later explicitly authorized Fastlane release, set
`SLACK_RELEASE_NOTIFICATIONS_ENABLED=true`. Leave it unset or set `false` to keep
uploads/submissions silent. The flag affects release status messages only.

The corporate website uses the non-secret GitHub Actions repository variable
`SLACK_RELEASE_NOTIFICATIONS_ENABLED` in `lauradouglas/flixie-corp`. It is currently
`false`. Set it to `true` to restore automatic messages on subsequent deployments,
or use the manual workflow's `notify_slack` input for an explicitly authorized
one-off notification. The webhook secret is retained. Do not automatically turn
notifications back on when this release finishes.

### Watch Plan follow-up — TestFlight 2.0.10 (163), 8 November 2026

Internal build 163 is independently verified VALID / IN_BETA_TESTING, Apple
build/delivery ID `4e3ec343-a95f-4c6d-8093-a164b6e3ce30`, with scenario notes
attached and upload state COMPLETE without errors or warnings. It preserves the
complete 162 runtime and native inputs, adding only the 16 scoped runtime changes
for personal watch/review saves, early/actual dates, solo choices, mini posters
and the three-plan Home carousel with total count. Native inputs are unchanged.

The signed build passed IPA validation, 59 focused app checks, both dedicated
native journeys, scoped analysis, the iOS release guard and 22 Fastlane cases.
After Apple reported UPLOAD SUCCEEDED, altool returned a local missing
`CDUploaderStateInfoResumeFilePath` error. Independent API readback confirmed
the existing upload was processing. Pilot distribute-only then completed that
same build and attached notes; no second binary was uploaded. Do not blindly
retry uploads after this local error: first inspect Apple's upload/build receipt.

Evidence, exact sources/hashes, signed IPA, dSYMs and receipts are retained under
`build/releases/ios/2.0.10-163/`. Backend d706d3b is deployed successfully through
workflow 42501152266, including prior notification fix 2763b5b, with no schema
changes. Existing main promotion remains pending separate explicit approval.
No external/App Store review or Android release. Release-status messages stayed
disabled throughout.


## Mixed film, TV and anime recommendations — TestFlight 2.0.12 (185), 28 November 2026

Verified portable build184 plus nine scoped runtime files; the unrelated local
Flixie Picks Home slot is excluded. Prior Search loading/widget return and
activity spacing remain.125 exact-candidate checks, clean strict analysis,
22 release-harness cases/123 assertions and the iOS guard pass. Xcode27.1 and
SDK27.1 archive, strict app/widget signatures, production capabilities, approved
artwork and all3,730 frozen inputs are verified. Backendf3f73cd/migration is live.

Apple received the binary21:56:42UTC, processed it22:02:30 and distributed it
internally22:02:33. Independent22:04:08 readback confirms VALID/IN_BETA_TESTING,
COMPLETE upload with no errors/warnings and exacten-GB tester notes. BuildID
39d4903b-8505-43db-b8d9-e0ece44efcd0. Known local resume-file failure after the
accepted transfer was recovered through distribution only, without re-upload.
No App Review/external beta/listing/Android/custom release message. Evidence,
IPA, verified source/symbol archives: build/releases/ios/2.0.12-185/.
