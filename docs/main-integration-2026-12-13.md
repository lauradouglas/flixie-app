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
Final focused and workflow receipts are retained locally in
build/verification/main-merge-20261213/ and linked from the merge PR.

This integrates source into main. The existing TestFlight binary remains the
verified 2.0.28 (205) release; a Git merge is not a new store submission.
