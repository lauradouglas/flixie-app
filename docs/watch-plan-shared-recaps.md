# Shared viewing summaries and headers

Requested through the user's TestFlight screenshots on 13 November 2026.
Backend date projection deployed on 13 November 2026. App follow-up fixes are
deployed to TestFlight 2.0.11 (176), verified VALID / IN_BETA_TESTING on
13 November 2026. Release evidence: `build/releases/ios/2.0.11-176/`.

The focused historical Watch Plan page lets the existing backdrop extend behind
the navigation and status area for shared viewings as well as two-person plans.
Existing safe-area content offsets, back navigation and options are preserved.

The `/plans` hub uses `WatchPlanListCard` for unified plans and the earlier direct
or group preview entries. It shows portrait artwork, the companion names,
individual avatars with their own badge borders, and the appropriate date/status.
Names and metadata wrap, and the list scrolls at larger text sizes. Returning
from an earlier plan refreshes its preview through the account-bound controller.

`directPlanPreview` carries every supplied participant, rather than just
`otherUser`, and projects the first positive watch confirmation. Creation time
orders logs, with the API's confirmation time as a legacy fallback. Editing a
log does not make another participant the first logger. A missing timestamp
retains the API's newest-first ordering fallback. `watchedAt` alone supplies the
actual viewing date: a missing, invalid or deleted-entry date remains
“Watched · date unsure”. Submission time, a future scheduled date and another
person's later date never substitute for it. Missed responses do not create a
viewing. Planned dates remain intact in the original model and history.

Home and Social already consume this preview projection. Unified list cards use
the existing `sharedWatch` rule; independently watched plans retain their own
dates. Partial shared recaps stay available for the remaining people's own
responses. Displaying a preview never logs or rates another person's watch.

## Personal completion — 5 December 2026

Delivered to internal TestFlight 2.0.13 (189), independently verified VALID /
IN_BETA_TESTING at 14:09:15 UTC. The exact candidate passes 69 focused checks.
Release evidence: `build/releases/ios/2.0.13-189/`.

Home and Social exclude plans once the current viewer has saved their own watch
or personally marked it missed. A saved rating is part of that own watch;
ratings remain optional, so an unrated saved watch also finishes the viewer’s part.
Another participant’s missing response does not keep the plan in that viewer’s
active preview or count. Remaining participants still see their outstanding plan.

The Watch Plans hub puts a personally finished unified plan under Past using
`UnifiedWatchPlan.isPastFor`. Historical direct/group summaries carry
`finishedForViewer`; the hub opts into those summaries and places them under
Past. Existing earlier-plan history and detail routes remain accessible.
No participant response, diary, rating or shared plan status is changed by
filtering the preview.

The existing guarded `seed-dev-unified-watch-plans.ts` supplies `watched-early`
and `watched-separately`: fictional `plan_demo_maya` has logged and rated while
Jamie, Robin and Ellis remain outstanding. Those plans should be absent from
Maya’s Home/Social previews and present under Past, while remaining active for
the others. Reruns preserve UI edits. The local database was unavailable during
this change’s seed preflight; no database writes were made. Isolated transport
fixtures cover saving a rating, returning Home, the reduced count, and reopening
the saved plan through Past.

## Compact backend response

`../FlixieBE/src/data/requests.db.ts` adds only
`watchConfirmations[].watchEntry.watchedAt` to the compact `homeOnly` response.
It does not add private notes, reviews or cinema metadata. The detail response
keeps its existing fields; participant/account/block filtering is unchanged.
This is additive and needs no migration. An older backend still renders a
truthful date-unsure status; the backend fix is required for known dates to be
available on Home, Social and the hub's earlier-plan previews. Production backend
rollout is verified at `592269ddc0347aa3bbb2e260e4ebbad539b2354d`; no migration was needed.

## Local examples

The existing fictional Casey account `dev_return_journey` can immediately test
Alien with a known actual viewing date and Obsession with an unknown date. Both
are three-person shared recaps with fictional Jamie and Robin, keeping their own
badges and pending responses. The additive fixture does not send notifications,
overwrite edits or replace the newer Recent diary Home example.

Run from `../FlixieBE` with the local PostgreSQL configuration:

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-shared-viewing-recap.ts --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-shared-viewing-recap.ts
```

The seed refuses non-loopback/non-development targets and identity collisions.
Dry-run, application and rerun were verified locally. Full verification evidence
is in `build/verification/watch-plan-shared-summary-20261113/`.

## iPad backdrop height

The user's further native screenshot feedback requests more backdrop rather than
blank space below short content. `WatchPlanBackdropPage` gives only unused
viewport height to the header on tablet-sized windows with artwork. It measures
the header and body in the same normal layout pass, so responsive recap sections
can use LayoutBuilder and the cards retain their natural height. The film/people
block aligns at the bottom of the enlarged header. Longer text/content scrolls
normally; phone and missing-artwork cases keep the original header size.

## Ticket and shared recap — local update, 27 December 2026

A confirmed ticket uses the agreed date and venue. A proposed change stays
separate. Calendar and reminder eligibility require a chosen film, a confirmed
viewer and an active plan. A sole remaining organiser gets explicit actions to
invite someone else, make a solo copy or cancel.

Each person can log their own watch, use an unknown date and edit their diary.
A first shared viewing may suggest a date. The recap uses the viewer's own
saved date and never substitutes the plan date or the submission time.
Private diary notes stay off the card. Server-projected scores require
plan-specific opt-in and account sharing, and the native rating privacy
control can hide them locally. The mean includes only visible scores.
The repeat flow filters the prior active participants to current friends and
starts a new draft without copying votes, consent, title or arrangements.

**Already seen** opens the personal rating first. Today uses the viewer’s
local day and can be changed or cleared. The existing Log my watch action
retains its attendance and diary controls. Neither path overwrites an agreed
schedule. An early shared viewing leaves the next person able to rate or
report a miss. Separate viewing plans keep their individual schedules.
Posters and titles in the ticket and voting sheet open the movie. An eligible
trailer uses the existing player and is fetched only for the open plan.

See [the local review](watch-plans-redesign.md) for coverage and rollout.
