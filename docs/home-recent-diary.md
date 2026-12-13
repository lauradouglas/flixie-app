# Recent diary on Home

Selected by the user on 13 November 2026. Deployed to internal TestFlight
2.0.11 (175), verified VALID / IN_BETA_TESTING on 13 November 2026.
Release evidence: `build/releases/ios/2.0.11-175/`.

`HomeDiaryCard` matches Home's theme and Manrope typography. A viewing from today
or the preceding thirteen local calendar days gets a complete portrait poster,
title, recorded date, optional rating and private note. Missing artwork has a
contained fallback. Rating zero is preserved; missing ratings and notes do not
produce invented placeholders. Long notes can expand without truncating access
to their contents. Expansion resets when the entry, actor or note changes.

Older, future, malformed and unknown viewing dates show a compact Your film diary
shortcut. Log creation/update times never establish a viewing date. The initial
14-day window was an implementation choice communicated before the change.
Calendar-day arithmetic avoids daylight-saving day-length errors; eligibility
is recalculated on rebuild and app resume without new requests or timers.

Both Home placements retain their existing account/removed-entry guards and
priority. Existing empty-account and saved-film fallbacks are preserved, and
Continue Watching remains in only one place. Open diary uses the existing
private `/profile/diary` destination. The full diary, guest examples and first-log
guidance retain their own styling.

The existing latest-created-entry read is reused. A newly backdated log therefore
produces a shortcut; Home does not fetch the full diary to find another recent
candidate. Notes are the viewer's private watch notes; review bodies/spoilers
and companion data are not added to this preview.

## Local fixtures and previews

`home_diary_previews.dart` contains network-free Alien and Grand Budapest examples
for recent, older, undated, no-history, long-note, light and large-text states.
Dates are fixed for repeatable previewing; this is fictional data.

The existing localhost/Firebase-emulator Casey account can show the real Home
preview immediately. In the backend repository:

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-home-recent-diary.ts --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-home-recent-diary.ts
```

The script refuses remote databases, requires the exact fictional viewer and
Alien catalogue, and creates at most one fixture viewing per London calendar
day. It preserves existing fixture edits, removals, preferences and the original
3 April entry. No production seed or backend deployment is involved. The dry
run, application and rerun were checked locally on 13 November 2026, adding
the fictional 12 November Alien viewing.

## Verification

Focused checks cover calendar boundaries, backdated/unknown/future dates,
private-note expansion/reset, resume ageing, missing metadata, zero ratings,
diary actions, Home priorities, single Continue Watching placement and responsive
layouts in both themes. Three older watchlist-loading/animation assertions also
fail on unchanged build 174; assertions and baseline evidence are retained.
Evidence: `build/verification/home-recent-diary-20261113/`.
