# Local build cache and app export maintenance

Requested 13 December 2026 after isolated TestFlight builds accumulated about
2.7 GB of Xcode DerivedData each. Extended at the user's request on 22 December
2026 to expire older local app exports while keeping App Store releases and
recent builds. Codex runs both maintenance scripts sequentially in the same
daily task at 09:00 Europe/London while this Mac and Codex are available.

## Generated Xcode caches

`scripts/cleanup-build-caches.py` only recognizes `Runner-*` directories directly
inside the current user's `~/Library/Developer/Xcode/DerivedData` whose
`info.plist` identifies an isolated temporary Flixie app workspace:
`/tmp/flixie-*/ios/Runner.xcworkspace`, or that same layout inside one
`candidate` / `candidate<number>` subfolder. The `/private/tmp` spelling and
mixed-case temporary suffixes are supported. This includes the newer internal,
release, signup and candidate-checkout naming used by release workflows, while
the main development workspace and unrelated/deeper paths remain excluded.

The two most recently modified matching caches across these layouts are
retained. Additional caches are removed only after every entry has been
untouched for at least 24 hours.
The script skips active Flutter builds/runs/tests and Xcode build tools, fails
closed when process inspection is unavailable, and rechecks cache contents and
active processes immediately before each removal. A local lock prevents two
cleanup runs from overlapping. Symlinked roots, caches, Build directories and
metadata files are refused; links inside a cache are never traversed.

The main development workspace, shared Xcode module caches, source checkouts,
release artifacts, Xcode archives, screenshots, simulators, personal files and
package caches are outside this cache script's deletion scope. Old isolated
builds may need a fresh compilation if reused.

Preview without deleting:

```sh
python3 scripts/cleanup-build-caches.py
```

Apply the same policy:

```sh
python3 scripts/cleanup-build-caches.py --apply
```

## Verified older app exports

`scripts/cleanup-app-exports.py` only removes regular `.ipa` files directly in
version/build folders such as `build/releases/ios/2.0.35-213/`. It keeps:

- Every build associated with an App Store version, including historical,
  current, submitted, draft and rejected versions. An unresolved store build
  protects all local exports of that marketing version.
- The three newest local version/build identities, ordered by build number
  and then marketing version. Every export of those identities is retained.
- Exports created or changed within 24 hours, and uploads less than 24 hours
  old. File creation, modification and metadata-change times all count.
- Any export whose exact identity or successful Apple upload is uncertain.

Each run reads every page of App Store versions and uploaded builds through
`scripts/read-apple-cleanup-builds.rb`. This helper uses the existing local
Fastlane credentials from `fastlane/.env` and performs read-only API calls.
Unreachable Apple services, unavailable credentials, empty/incomplete records,
conflicting identities, or records older than 15 minutes stop export deletion.
Saved release receipts are never substituted for a fresh Apple lookup.

Eligible files must match Flixie's embedded app identifier, marketing version
and build number, together with an exact VALID iOS upload from Apple. Build
numbers alone are insufficient because they can repeat across versions. The
script rechecks the open file and its original parent/root directory identities
before deleting through directory handles. Symlinked roots, folders and files
are excluded. Source snapshots, dSYM packages, manifests, logs, screenshots and
release folders remain in place; Xcode archives and simulators are out of scope.

The two scripts share a lock and skip active Flutter builds/runs/tests and
native Xcode build tools. Process checks repeat before each deletion. As with
any process check, an external build can start immediately after inspection;
retaining recent files reduces this race without claiming coordination with
Xcode or Fastlane.

Preview without deleting, or apply the same retention policy:

```sh
python3 scripts/cleanup-app-exports.py
python3 scripts/cleanup-app-exports.py --apply
```

Both scripts print JSON reports with deletion/skip details and measured free
space. Export runs also atomically update the bounded audit file
`build/maintenance/app-export-cleanup/last-run.json`, including progress after
each deletion. No per-run report collection accumulates. APFS shared blocks and
concurrent activity can make actual space recovered differ from file sizes.
The scheduled task's run history retains its results. Unexpected errors or
less than 15 GB free after maintenance require attention. If a script fails,
report the failure without broadening its scope or substituting other cleanup
commands. Run this maintenance until the user pauses or removes the task.

Focused regression checks use isolated temporary directories:

```sh
python3 -m unittest discover -s scripts/tests -p 'test_*cleanup.py'
```
