# Completed-season reminders on Home

The selected Back on Home concept is an explicit Rate Season N card, following
confirmed episode progress. It never automatically opens a sheet. Saving a
season never changes the overall score; the viewer can explicitly edit that
separate score underneath. The manual show Ratings tab remains available.

## Ownership and eligibility

Movies owns the pure completion selection, account/API-scoped local store,
validation service, controller and card/editor. Home only composes the reminder
alongside continuation. Home's progress controller and show detail actions record
acknowledged transitions; confirmed conditional Undo invalidates matching receipts.

Completion requires every unique episode numbered 1 through the declared full
regular-season count, watched and with a known nonfuture air date. An inferred
count, partial catalogue, special or latest aired episode is insufficient. A bulk
catch-up offers only the highest newly completed season. Failed/partial saves
cannot create a new invitation; undoing progress can clear an existing one.

One pending receipt per account/API environment is stored in SharedPreferences
on this installation. It expires after 14 days. The last 128 dismissed/rated
season keys prevent repeated prompts on rewatches, with a 24 KiB serialized
limit. Storage failure cannot turn an acknowledged episode write into failure.
There is no historical scan, cross-device receipt sync, push or new schema.

Before showing a local candidate, two existing fresh reads check current show
progress and season-rating eligibility. With no candidate, there are no reads.
Rated/incomplete/ineligible seasons are retired. Read failure hides the card
while retaining the candidate. Account and read generations reject late results;
account switching closes the editor. Save failures preserve its draft for Retry.
Season saves use the existing actor-bound season API only.

## Optional overall rating

Approved 10 December, this appears in Home and show-page season sheets. Movies'
`SeasonOverallRatingSection` owns optional read/edit state and
`OverallShowRatingService` reuses existing overall endpoints. It loads only when
the sheet opens: current score/Update, genuine unrated, loading and error/Retry
are distinct. Failed reads do not block season saving. Editing expands existing
integer score/recommendation controls; seasons retain their half-point scale.

Save overall rating writes only overall, preserves the recommendation and season
draft, then collapses to the saved score. Cancel overall edit discards only that
draft. Save season rating remains independent and finishes the sheet; a dirty
overall edit must be saved/cancelled first. Close/Back protects both drafts.
Account/mounted guards reject late results and keep the initiating identity. The
show page updates its current overall score after an optional save. No averaging,
automatic copying or review requirement is introduced.

## Local fixtures and focused validation

`test/support/season_rating_reminder_fixture.dart` provides fictional Casey and
Jamie accounts and a nine-episode Severance case. No token or account is real.
The shared widget/Patrol journey logs a local completion, opens the native sheet,
retries failed overall/season saves, confirms their independence and remembers
dismissal. `ReminderOverallService` provides fictional scores/recommendations
and controlled read/save failures without live writes.
`season_rating_completion_flow_test.dart` exercises actual Home/show save hooks
and confirmed/rejected conditional Undo with mocked HTTP, without production.

For database-backed manual testing, reuse the guarded fictional actors and
Newsroom fixtures in `../FlixieBE/docs/season-ratings.md` and its
`scripts/seed-dev-season-ratings-show-page.ts` script. It requires loopback/local
database configuration and preserves real accounts and existing fixture edits.
Sign in as the documented fictional local actor, remove their test season score
if present, and log that season's remaining released episodes through the app.
Return Home to rate or dismiss the invitation; Undo the completion to remove it.
No additional database table or new production fixture is required.

Focused checks:

```sh
flutter test test/features/movies/season_rating_reminder_test.dart \
  test/features/movies/season_rating_reminder_widgets_test.dart \
  test/features/movies/season_rating_completion_flow_test.dart
scripts/test-patrol.sh -d <dedicated-device> \
  --target patrol_test/season_rating_reminder_test.dart
```

Layout checks cover phone, 320px phone with doubled text, landscape and tablet,
with complete 2:3 poster artwork and scroll access to actions. Captures and logs
belong in `build/verification/season-reminder-20261210/`. No golden regeneration
or full regression suite is needed for these focused changes.

Recorded result on 10 December: 56 focused cases and strict analysis pass, plus
one dedicated iOS 27.0 Patrol journey (no failed/skipped cases). The native result
bundle is `build/ios_results_1796932827005.xcresult`; its log is retained beside
the captures. There was no connected development app for hot reload, so this
native validation used a fresh build. The implementation is local and unreleased.

The optional-overall follow-up passes 69 focused Flutter cases and strict analysis.
Updated renders/logs: `build/verification/season-overall-20261210/`.
Its updated iPhone Patrol journey also passes (1 successful, 0 failed/skipped),
including independent overall/season save retries. Native bundle:
`build/ios_results_1796933825627.xcresult`.
