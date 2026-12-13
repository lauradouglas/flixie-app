# Home inspiration and action parity

User-approved corrections after TestFlight 171, 12 November 2026.

## Inspiration loads before selection

`HomeDiscoverySection` keeps its three sources mounted with Offstage and disables
animations in inactive tabs. Only the chosen source occupies space or receives
interaction. For you's existing account-scoped request starts with Home; its
posters can now load before selection. Your watchlist's bounded availability
controller receives the enclosing Home route's active state independently of the
tab's animation state. Switching tabs preserves that controller and its picks.
Account, country, selected-service and activity changes retain their existing
generation guards. Leaving Home pauses the scan. Hidden For you cards are
excluded from impression tracking by their Offstage ancestor.

`HomeForYouCarousel` renders the selected Classic split + Clear actions design.
Three prepared picks use complete portrait posters, supplied taste reasons and
wrapping titles. Save/Saved/pending and Already seen/Log again are primary
controls; Not interested and Details remain directly available below. Long press
retains the existing options, including trailers. The callbacks reuse the
account-guarded save, log and hide/Undo flows. Saving still uses once-only guidance
and quieter later confirmations. Opening a sheet never invents watch history.

The 13 November poster/action-join refinement gives the full 2:3 artwork a rounded
inset and aligns it with the title's top edge at normal text sizes. Larger text keeps
the stacked presentation. The full-width divider above the actions is removed;
buttons follow the content with one shared inset instead of a separate footer
band. The requested avatar stack remains below Why this pick. The illustrative
390px card measures 344px instead of 357px. 67 focused checks and scoped analysis
pass, with real Flutter captures reviewed across both themes, tablet and doubled
text. This follow-up is local after TestFlight 177. Evidence:
`build/verification/for-you-card-join-20261113/`.

The natural-height carousel measures its selected page without exposing those
measurement cards to input, accessibility or analytics. Only the selected real
page receives impression keys; offscreen neighbours cannot count as impressions.
Wider layouts can display two cards. Larger text reflows artwork above the copy
and stacks buttons, retaining 44px targets and scroll access. Supplied friend
evidence retains each user's badge border and film-score privacy. Full-source
browsing retains its existing recommendation cards and pagination.

### Section spacing follow-up — 13 November 2026

For you now reserves the height of the visible page, including both visible
cards on a wide layout. Taller hidden picks cannot leave a blank band above the
next section. Paging, selected-only impression keys and actions are retained.
Discovery's bottom inset is 12px. Home Continue Watching owns its heading and
right-aligned All (N) action; moving that action out of the footer and reducing
the continuation's bottom inset to 12px brings Your film diary closer. The diary
itself retains its heading, card and actions. The actual Home fixture measured
27px from the progress card to the diary heading at normal text and 16px at
doubled text. All-show access keeps its existing lazy, root-safe sheet and
account guard. Profile's separate external heading/footer treatment is retained.

97 focused checks and scoped analysis pass. Geometry and navigation regressions
cover small/large phones, tablet, landscape and doubled text; actual Home renders
cover both themes, tablet and larger text. No full regression, native simulator
or new Patrol run is claimed. No development app is connected for hot reload.
This follow-up is local; TestFlight remains 177. Evidence:
`build/verification/home-section-spacing-20261113/`.

### Poster alignment and pagination controls — 13 November 2026

For you's inset artwork starts at the title's top edge. Both For you and Trending
measure only their selected page; pagination follows its height, including the
taller of a visible two-card tablet pair. A taller hidden pick cannot hold the
arrows/dots down. Live page children retain their natural vertical layout while
the viewport changes height, preventing a tall neighbour from overflowing during
a swipe to a shorter card. Trending resets to a valid first page when responsive
column count changes. For you arrows explicitly retain 44px tap targets.

85 focused checks, scoped analysis and two actual Flutter render checks pass.
Six new swipe/resize regressions cover different heights at normal and doubled
text, with existing action/context/privacy and Home-spacing checks retained.
One visual batch checks phone dark/light, tablet and short/tall control placement.
Local implementation after TestFlight 177; no new backend or app rollout.
Evidence: `build/verification/for-you-poster-controls-20261113/`.

## Dense For you content - 13 November 2026

HomeForYouCard keeps one supplied taste reason beside the full portrait poster.
Additional unique reasons are behind Why this pick, with all provided explanations
retained in the root-navigator, safe-area, viewport-bounded scrolling sheet.
HomeRecommendationFriends places friend context below Why this pick in the
poster-side details column. Up to three real friends overlap slightly in a
horizontal stack, each keeping their own badge border. A smaller label beneath
the stack reads "2 friends recommend"; mixed
actions keep a generic label. The sheet preserves every original action and each
person's badge border. Duplicates do not invent people. Numeric-rating evidence
hidden by MovieRatingPrivacy is also excluded from counts and avatars. Live
privacy changes update the sheet; viewer changes withhold old private content.

The primary yellow reason and friend count use the shared 13px compact metadata
style at the user's request. General paragraph copy remains 14px. Both preserve
system text scaling and wrapping; larger text moves the details below the poster.
Secondary actions use the shared typeface. Existing
Save/pending, Already seen/Log again, Not interested/Undo, Details, long-press
options and selected-only impression keys retain their behaviour.

63 focused cases and scoped analysis pass. Real Flutter renders cover the dense
before/after case, both appearances, small doubled text, wider cards and the
scrolling explanation. No golden regeneration, full-suite or native/Patrol run is
claimed. Existing local dev_endorse fixtures and enriched Home Widget Previewer
examples use fictional accounts; no database write was required. No development
app was connected for hot reload. This correction is local, not in TestFlight.
Evidence: build/verification/for-you-dense-content-20261113/.

### Overlapping friend avatars — 13 November 2026

This follow-up is implemented locally after TestFlight 177. Home's additive
response limit and the client parser retain three endorsements; solo Pick keeps
its existing two-person response and ranking weights/caps are unchanged. Counts
use unique, currently visible evidence. One or two friends render without spare
avatar slots; the full context sheet retains each person's original wording.
Fictional preview fixtures include three different badge frames. The guarded
backend seed adds Alex plus three Interstellar recommendations, keeping Alien's
mixed favourite/rating case and all blocked/removed/no-friend cases. Its local
dry-run failed during a Prisma catalogue read; no fixture writes were made.
68 focused app checks, 20 backend cases, scoped Dart analysis and backend type
checking pass. Actual Flutter captures cover both themes, small/large phones,
tablet, landscape and doubled text. No development app is connected for hot
reload. Backend deployment and a new TestFlight upload have not been requested.
Evidence: `build/verification/for-you-avatar-stack-20261113/`.

## Compact availability and cinema links

`HomeWatchlistFilmCard` no longer reserves the longest title's height on every
card or wraps availability in a tinted box. Titles and labels wrap naturally with
system text scaling. Poster/title details and the cinema link are separate
accessible actions. Streaming labels retain the film's watch-options destination.

`home_cinema_showtimes.dart` builds an escaped HTTPS Google query for
`<film title> cinema times near me` and opens the external browser. It sends no
account ID, coordinates or token. The browser handles its own location choices;
the app does not request location permission. Launch failure has an actionable
error confirmation. A cinema release date remains a reason to check local times,
not a claim that a nearby screening is guaranteed.

## One Continue Watching section per Home

When confirmed TV progress leads the personal slot, Home shows one full-width
progress card there. See all N shows opens the existing root, safe-area, bounded
sheet for other series. No second Continue Watching rail is rendered below
discovery. When an explicit Watch soon film takes the top slot, the progress
rail appears once in the lower location and contains all series.

`ContinueWatchingCarousel` shares the same `HomeContinueWatchingCue` controls
in either location. Its preview limit is one for the personal slot and three
for the lower rail, bounding catalogue enrichment. Additional shows are lazy
in the sheet; the viewer guard clears it after an account change. Card keys
preserve a neighbouring series' state during completion/removal. Next released
episode, cross-season catch-up, optional dates, guarded Undo, retry and confirmed
removal are unchanged. No additional episode endpoint or backend migration is
needed.

## Reactions on Story cards

`HomeActivityStory` adapts the existing `ActivityTile` state owner to the Story
presentation. `ActivityReactionControls` supplies an icon-only picker first at the left, Pip
counts, selected state, remove and disabled/save feedback. Its tooltip and
screen-reader label remain available. All Home Story types share one footer,
with reactions/comments at the left and the content action at the right on the
same row. A long reaction/comment strip scrolls horizontally; larger text can
wrap the link within its reserved area without moving it below the emotes.
The picker retains at least 44px of visible width. Shared batch reads, mutation endpoints,
cache invalidation and cross-post notifications remain owned by `ActivityTile`.
Reactions changed on Home are reflected in a mounted full post and vice versa.
Failures restore the prior state and offer Retry; stale actor responses cannot
populate a new Home viewer. Each Home tile is keyed to actor and target identity.

The 13 November footer-spacing follow-up reduces content-to-divider spacing to
8px, removes the separate spacer below the divider, and uses a 4px bottom inset.
Top and side card insets stay 12px, and controls retain at least 44px touch targets.
This removes 20px of extra height per card across activity types. 65 existing
focused checks, scoped analysis and real Flutter render checks pass; both themes,
tablet and doubled text were visually reviewed in one batch. Implemented locally
after TestFlight 177. Evidence: `build/verification/activity-footer-spacing-20261113/`.

Friend activity uses the existing private endpoint; Around Flixie uses the public
post reaction endpoint. Unsupported Watch Plan/unknown target types retain their
content actions without a broken reaction control. Own posts cannot self-react.
Avatar borders, film-score privacy, spoiler withholding and existing profile,
review, conversation and four-poster list navigation are preserved. Safety changes
filter immutable friend previews without mutating a fixed-length list.

## Verification and local fixtures

Focused tests cover preloading without a tab tap, retained state across tab
switches, Google query and destination isolation, compact scaled layouts, per-film
options, Not interested/Undo, public/private reactions, shared post state, failure
retry, account changes, lower-rail next/catch-up/Undo and bounded remaining-show
access. Native journeys are `home_people_activity_test.dart`,
`continue_watching_quick_actions_test.dart` and `home_inspiration_actions_test.dart`
in `patrol_test/`; use only the dedicated Patrol simulator.

The existing fictional Casey/Home fixtures remain available.
`../FlixieBE/scripts/seed-dev-home-continuation.ts` adds only Alien: Earth S1 E1
to that exact fictional viewer in guarded local PostgreSQL, without a viewing
date. Existing history, dismissals, Newsroom progress and other choices are kept.
It supports --dry-run and refuses remote databases. No production fixtures or
authenticated production test writes are needed for this release.


## TestFlight delivery completed

TestFlight **2.0.11 (172)** is independently verified **VALID / IN_BETA_TESTING**, build `3bbc2dc8-3eaa-4320-9406-16550bb992e7`, with COMPLETE upload and exact tester notes. Verified 2026-11-12T19:42:20Z. Evidence: `build/releases/ios/2.0.11-172/`.


## Home refinements delivered — TestFlight 177, 13 November 2026

TestFlight **2.0.11 (177)** is verified **VALID / IN_BETA_TESTING**, build `e8885dea-33c1-414e-80ff-6cf5b796d7ab`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T22:01:39Z. This delivery supersedes the local-only status recorded during implementation above. Exact candidate checks, retained baseline failures and release artifacts: `build/releases/ios/2.0.11-177/`.


## Latest Home refinements delivered — TestFlight 178, 13 November 2026

TestFlight **2.0.11 (178)** is verified **VALID / IN_BETA_TESTING**, build `019585eb-eaef-4a83-bcfd-542512a73a9b`, with a COMPLETE upload and exact tester notes. Verified 2026-11-13T23:51:00Z. All local follow-ups recorded above are included, with the required third-friend backend deployed. This supersedes their earlier local-only status. Checks, retained baseline failures and immutable artifacts: `build/releases/ios/2.0.11-178/`.
