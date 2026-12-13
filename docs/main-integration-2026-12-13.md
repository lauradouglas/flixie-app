# App main integration — 13 December 2026

Bring the repository up to the source shipped as internal TestFlight 2.0.28
(205), Apple build 1b3922a3-94c9-40f5-997a-f0d3cb64f92d. The source comes from
the frozen release archive, not the broader development checkout. All 3,907
release inputs were SHA-256 verified before copying them to this isolated
branch. Existing main platform/configuration files outside the iOS archive
remain available. Files retired by the shipped release are removed with their
obsolete tests; replacement journeys stay covered.

Git's existing ignore rules retain local Firebase/signing configuration,
generated screenshots, diagnostic logs, performance captures and Patrol bundles
outside the commit. The generated Android plugin registrant is refreshed to
match the released dependencies. No dependency version, analyzer policy or
golden image is changed during this integration.

Integration checks found and repaired a real navigation regression: consuming a
one-shot Search focus request must replace only a pushed Search page so Back
returns to the welcome screen. Primary-tab launches still retain a restorable
Search location. The production-router regression and cold/warm Search widget
journeys cover both behaviors. The current accessible splash announcement and
approved image wordmark replace older text-only test expectations, preserving
motion/bounds/Back/reduced-motion checks. Mechanical braces, const, import and
public-type lint cleanup makes repository-wide static analysis clean; a Patrol
fixture documents the analyzer's test-directory annotation false positive.

The released article chooser already passed 69 focused checks and dedicated
phone/dark and doubled-text/light iPad journeys, with 16 reviewed captures.
Integration analysis and focused router/startup/discovery checks run on this
branch; GitHub workflows supply the full regression gate. The signed iOS
archive/app/widget validation comes from TestFlight 205; native iOS and dependency
inputs remain byte-identical. The repository’s existing disabled build workflows
are preserved.
The 29 branding/auth-animation/artwork checks pass across phone and tablet cases.
GitHub's first setup attempt could not resolve the floating Flutter action tag.
CI now pins its verified v2.24.0 commit while preserving Flutter 3.44.0 and the
existing regression/native-test commands and assertions.
The complete suite exceeded the original single-job time budget. It now runs
all test files across four disjoint file shards on the same standard macOS runner,
with the same 20-minute per-job limit, analysis and coverage collection. Every
shard completes even if another fails, and each retains its own test artifact.

Seventy focused checks now verify the repaired fixture owners: current public
Picks/friend-list/extras reads and canonical plan responses; fully authenticated
fictional library snapshots; isolated preferences and recent diary dates;
visible compact friend evidence; distinct active-cache versus complete plan
reads; lazy filter scrolling; and spacing around the visible diary shortcut.
No assertion is skipped and no production layout or golden baseline is changed
for these fixture repairs.

Final focused and workflow receipts are retained locally in
build/verification/main-merge-20261213/ and linked from the merge PR.

This integrates source into main. The existing TestFlight binary remains the
verified 2.0.28 (205) release; a Git merge is not a new store submission.

The first case-level SDK split still compiled every file on every runner. CI now
partitions the complete sorted test-file list exactly once, with an assertion
that the four nonempty partitions cover the whole list. The guest carousel test
checks the current compact preview and verifies that opening Alien retains its
full synopsis, alongside existing actions, artwork and responsive checks.

Public-store Android preparation restores the approved Vivid Purple launcher
resources from the SHA-256 verified signed Android 2.0.13 (189) source archive.
The documented projection renderer exports all ten Android density assets, and
launch themes use those exports with the current #151522 background. All ten
match the existing reviewed development exports; regenerated iOS inputs remain
unchanged. Thirty-five focused projection/wordmark/artwork checks pass. This
native-resource follow-up leaves the Dart/dependency tree tested by PR 78 intact;
signed Android compilation and bundle validation supply its platform gate.

The completed file-partitioned run passed 1,223, 976 and 895 tests in its three
successful jobs; its remaining job exposed the last integration gaps. Seven
released surfaces now use the existing FlixiePill choices, filters and actions.
A removable input variant retains the native delete callback, accessible tooltip,
disabled state and shared 48-pixel target for selected plan titles. The existing
repository-wide chip guard is unchanged. Season/offline test finders target the
shared component while retaining selected-score, graph, filtering and navigation
assertions. The companion-review journey checks the returned review and reachable
plan, waits for completed-watch feedback, and preserves linked-watch, retry and
edit assertions. All 98 focused owner checks and strict analysis pass. The public
release uses a fresh build 207 because these consistency fixes change app code.
