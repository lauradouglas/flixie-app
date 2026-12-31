Home's available-now watchlist highlights are owned by
`home_watchlist_data_service.dart`, `home_watchlist_controller.dart`,
`home_watchlist_pick.dart` and `home_watchlist_selection.dart` in the Home
feature. The rail sends up to 24 saved IDs and the viewer's region in one
authenticated request to `/users/me/home-watchlist-picks`. The API verifies
ownership and returns regional releases and selected offers. The app ranks
the results once and publishes up to three picks. The eight-second timeout
never gates the initial Home reveal or pull-to-refresh. Repeated pulls share
a pending lookup while the viewer, saved films, region and providers match.
Only explicitly included/free offers on selected services, or recent regional
cinema releases, qualify (user preference confirmed 12 November 2026). Paid-only
and unselected-service offers are excluded. An empty result offers See all
without unqualified film cards; regional cinema/digital releases within 28 calendar days get
priority. Cinema labels require checking local showtimes. Dates alone do not
prove streaming availability. Context generations reject old account/country/
service reads; library updates discard removed/watched picks immediately while
retaining valid posters during refresh. See all retains the full saved list.
`HomeWatchlistFilmRail` in `home_watchlist_film_card.dart` owns the bounded
three-card presentation: complete portrait posters and natural, equal card
heights across visible and offscreen picks. The title, availability and watch
action stay together; no spacer pushes actions to an arbitrary card baseline.

On Home, pull-to-refresh waits for Trending and Watch Soon. The profile
refresh runs alongside requests keyed by the current account, including
recommendations, diary and saved membership. Saved offers, challenges, cinema
listings and social cards start after the next frame so the top card gets
its requests in first.

Home can show the current viewer’s recent diary while TV progress and Watch
Soon are pending. A late Watch Soon film takes priority over TV, and TV takes
priority over the diary. Earlier cards move down the page. The launch cover
can finish with Trending, saved membership and one usable personal card.
When the personal requests all finish empty, Home uses its usual fallback.
Plans and For You load independently. The intro and the four-second cover
deadline are unchanged.

# Flixie architecture

### What’s new

`features/whats_new` owns the bundled update catalogue, device receipt and
Settings archive. Before routing, bootstrap reads the
existing welcome flag to distinguish an upgrade from a new installation on
the first release with guides. Subsequent launches compare the bundled
revision with the device receipt. The Home idle gate gives an eligible
guide priority over a review request. The root sheet opens once and waits
for a signed-in, set-up viewer, startup, consent and an idle Home. Manual
replay in Settings → Support → What’s new works independently of eligibility.

The upgrade sheet and Settings share `UpdateHighlights`. Each highlight
uses bundled artwork and can open a lesson without changing the selected
page. Swiping and the previous/next buttons change pages. Only the current
lesson renders steps and starts playback on request. Keep the release's
walkthrough as the first card. If a carousel has release notes, they form
a final text-only page called Other improvements. A notes-only entry
needs no cards and lists its changes directly in the archive.

For each announcement, prepend a higher revision to `appUpdates` in
`lib/features/whats_new/models/app_update.dart`. Keep earlier entries for
replay. Omit `walkthrough` for a list-only release. Only the latest entry
can prompt automatically. Store build numbers, relaunches and copy edits
do not reannounce an existing guide.

### How-to guides

`features/guides` owns `Walkthrough`, its four-step instructions, and the
interactive examples. `HowToGuides` is shared by the optional signup choices,
Help Center and Explore Flixie. The Guides shortcut scrolls within signup.
Opening or closing a guide preserves the current task and scroll position.
Only `showUpdate` acknowledges an announcement. A visit to `showGuide`
through the guide list leaves the update receipt alone.

`GuideIntro` presents written steps in the sheet and the What’s new archive.
`GuidePlayerState` owns the opt-in 15-second trailer, pause, seek, takeover,
practice and replay. Each lesson reconstructs its example for a requested
frame. All examples use bundled artwork and disposable in-memory state.
Episode practice uses the Movies feature’s pure `EpisodeCatchUp` selection.
The guides never access a viewer’s library or change setup completion.
Run focused checks with `flutter test test/features/guides test/features/whats_new test/core/reviews/app_review_idle_gate_test.dart`.

### List details

List-detail visibility is owned by `MovieListDetailController`,
`MovieListDetailService` and `movie_list_visibility_sheet.dart`. The owner-only
sheet uses an authenticated visibility-only API rather than the legacy full
list edit. A confirmed write invalidates the owner’s overview cache and metadata
generation; returning overview reads reject responses begun before that write.
The detail controller retains all other membership data and rejects late
publication after disposal, account changes or access revocation.

Readable route content uses Flutter's native `SelectionArea` in `_calmPage` and
`_pushPage`. Each page owns its selection below its Navigator/Overlay, allowing
long-press selection and the adaptive Copy toolbar without replacing existing
Text widgets or changing feature state. Text fields and existing selectable
review/mention widgets retain their own selection behaviour. Regression checks
live in `test/app/router/content_text_selection_test.dart`; the debug-only
`tool/preview_text_selection.dart` uses the existing fictional Cast/Person
transport and production router.

Watchlist owns the Watchlist, Saved for us and Watched tabs and the history URL
handoff. `WatchlistLibrarySwitch` selects personal saves, an embedded
`SavedForUsPage` or a lazily mounted `WatchHistoryScreen`. Movies owns the
watched reads, logging, reviews and rewatch actions. Retaining the personal
library and history subviews preserves
queries/sorts/scroll without adding history reads to the initial saved view.
History checks activity/account generations and refreshes changed activity on
activation. Profile's `ProfileWatchHistoryShortcut` composes known library
totals and selects `/watchlist?view=watched`; it owns no history API/cache.
See `docs/watch-history-access.md` for fixtures and regression commands.

`features/saved_for_us` owns pair invitations, shared history, matching
consent and the collection UI. `SavedForUsController` scopes reads to the
current account and discards late responses. Watchlist displays a tab with
the pending count. The collection requests titles for one friend at a time.
Personal Watchlist writes stay with the existing movie and show flows.
An accepted invitation only changes the pair's collection. `openPairPlan`
opens an existing two-person plan when available or passes the friend and
typed title to `UnifiedPlanComposer`. TV plans use `showId` with an empty
movie list. The Watch Plans feature owns scheduling and invitations.

`features/episode_messages` owns the private composer, archive and thread.
Show Detail supplies the watched episode. Notifications and push taps open
the same thread route. Lists and envelopes carry only safe metadata.
`EpisodeThreadController` keeps readable text in memory on that route and
discards it when the app is backgrounded, the account changes or a watch is
edited. Only the protected open endpoint returns text. Watch edits use the
existing Movies `ShowService` and publish a show progress revision.

`features/friendship_films` owns the pair overview, movie nights, taste,
picks, shared progress, privacy and annual recap. Close Friends opens the
picker and Saved for us can open a specific pair. The route controller drops
old data on account, friend or lifecycle changes. Saved for us still owns
watch decisions. The server calculates comparisons and validates approval
for the selected details before export. `FilmTicket` renders both the preview
and the image. Share and Save use the system services. The native
`flixie/recap_image` channel handles image clipboard writes.

Home requests the daily movie chart with `preview=true`. An older server's
array and a complete preview both take one request. Only an explicit
`detailsPending` response triggers a single full read for optional metadata.
The first cards stay usable and keep their order, including when that read fails.
A single public chart of at most 12 movies (64 KiB, under 24 hours old) can
paint while the same account and market refresh. It never supplies friend
activity or watchlist membership. Continue Watching uses one compact request
for up to ten shows. Cached progress stays read-only
until fresh data arrives. Account and removal guards reject stale responses.
`ActivityArea` revisions let Home follow only the sections affected by an edit.
A save updates local membership, Watch Soon and the saved rail. Personal edits
preserve daily Trending and the viewer's setup seed ordering. Changes to the
seed choices, the account or the token still invalidate that ordering.

Home requests the optional ended challenge with the public promotions and
fetches progress for up to two lists in one private read. Older APIs get at
most one archive page. The offline Home request budget test uses 400 saved
films, one show seed and two challenges. It counts HTTP calls through
`ApiClient` with local auth, library and terms fixtures. It excludes images,
identity traffic and server-side metadata lookups.


Community and Friends activity detail pages own an opaque themed scaffold
background. Cupertino Back paints both routes during a swipe, so a transparent
Post page lets the feed bleed through its body and app bar. The shared
`InstantSwipePage` retains gesture tracking, cancellation, quick settling and
Reduce Motion; activity presentation supplies its own moving page surface.

Full title casts use `/movies/:id/cast` and `/shows/:id/cast`, owned by
`movies/presentation/pages/title_cast_screen.dart`. `models/title_cast.dart`
projects existing film/TV credits into immutable public display metadata;
`data/title_cast_service.dart` reuses the existing credit APIs for direct entry.
Film and TV details request `view=detail` for the first six and twelve actors
respectively. Only a response with `hasMoreCast: true` defers the complete
cast read until the user opens Cast. The route carries the title across that
read and retries. Complete casts, including older API responses, travel as
route data. A cached film preview never satisfies a full credits request.
The TV full read uses `view=full` to omit duplicate compatibility fields.
Query, sort and scroll belong
to the retained Cast page; person navigation pushes without closing it. Public
cast reading bypasses the personal-library readiness gate. Direct-entry Back
falls back to the corresponding title. Shared-list member sheets forward
profile actions to `MovieListDetailActions`, which closes the sheet and pushes
the current viewer's Profile or the selected member's existing profile route.

Profile's `favourite_ranking_sheet.dart` owns its local order and per-title
removal presentation. Removal uses the existing film/show favourite services,
confirms through `showFlixiePromptSheet`, and publishes only successful deletes
to the initiating account's current collection. It retains unsuccessful items
for retry and guards rank/removal publication against account changes. Rank
saving stays a separate explicit action; removing the final item offers Done.

Completed-season Home reminders belong to Movies: `season_rating_reminder.dart`
owns conservative full-season selection, its store serializes one bounded local
receipt per account/API environment, and the controller validates fresh existing
progress/rating endpoints before presentation. Home composes the card alongside
continuation; existing Home/show progress owners record acknowledged transitions
and confirmed Undo invalidates them. No historical scan, backend storage or
automatic sheet is added. Season saves remain independent of overall.
`SeasonOverallRatingSection` owns optional overall read/edit state inside the
season editor, using `OverallShowRatingService` and existing TitleRatingEditor
controls. The containing sheet combines draft/busy guards and keeps the two
explicit saves separate. See `season-rating-reminders.md`.

Watchlist's help sheet in the options menu is owned by
`features/watchlist/presentation/widgets/watchlist_help_sheet.dart`.
It returns a `WatchlistHelpAction` from the shared root/safe-area prompt sheet;
`WatchlistScreen` dismisses that route before handing off to existing provider
setup, filters or add-title flows. The page guards repeated opens and rechecks
account identity after awaits. The guide has no independent library, provider
settings, seen-state store or analytics ownership.

Read-only persistent library copies belong to `features/offline_library`.
`OfflineLibraryStore` owns serialized account/API-environment-scoped atomic files;
`OfflineLibraryDataService` owns existing read endpoints; the controller owns
identity guards, debounce, diary refresh and bounded provider preparation.
`OfflinePosterStore` bounds public artwork separately and reads files without
starting network requests on the offline screen. Settings, Home/load failures and
the session-recovery splash expose this independent browsing view. A saved copy
does not restore authentication, permissions or consent, and cannot queue writes.
See `docs/offline-library.md` for storage limits, timestamps and local fixtures.

The offline presentation keeps pure genre/media/search filtering and date/provider labels in
`offline_library_selection.dart`, shared card extents and poster/date-led widgets
in `widgets/offline_library_cards.dart`, and bounded account-aware local details
in `widgets/offline_library_sheets.dart`. The screen owns only local controls and
composition; details re-resolve the current snapshot rather than retaining an old
account’s records. No offline route queues a write or navigates to online detail.


Home's Recent diary presentation lives in `home_diary_card.dart`; the pure
`homeRecentDiaryDay` selection in `home_personal_selection.dart` uses actual
viewing dates and local calendar days. The existing latest-entry read and
section-level viewer guards retain ownership. Recent viewing gets a themed
preview; other dates get a compact shortcut. It reevaluates on resume without
new reads. Full diary and first-log guidance keep their separate presentation.
See `docs/home-recent-diary.md` for rules, previews and local fixtures.

Portrait tablet community previews use equal-height table cells with a divider
between columns; each preview keeps its content at the top and actions aligned
at the bottom. Height follows the taller supplied post, including spoiler notes
and wrapped copy. Larger text returns to the ordinary stacked presentation.
The section boundary and per-post action rules use the existing border token;
no trailing divider is added to the activity list.

Home's shared Story activity preview lives in `home_community_preview.dart`, with
typed evidence selection, safe excerpts and posting-time labels in
`home_activity_presentation.dart`. Friends/public sections supply their existing
post, conversation, list and profile routes. The component preserves actor badge
frames, rating privacy and spoiler withholding; optional comments/descriptions
come from the supplied item without additional enrichment calls. Parent sections
own final-item spacing. Home has no dedicated games section. A long press on
`PipHeaderCompanion` or the mascot in `GuestHomeWelcome` opens `/play`.

Home's Continue Watching quick actions are owned by
`home_continue_watching_data_service.dart`, `home_continue_watching_controller.dart`
and the immutable selection/results in `models/home_episode_progress.dart`.
`home_continue_watching_cue.dart` composes the card and feedback;
`home_episode_catch_up_sheet.dart` owns the range/date choice. Authenticated
catalogue enrichment never gates Home's initial reveal. Writes recheck progress,
reject stale account responses, preserve partial outcomes and use server revisions
for Undo. Legacy backends retain Manage episodes. See
`docs/continue-watching-quick-actions.md` for API compatibility and local fixtures.
The fresh ContinueWatchingShow quickProgress summary enables the card without a
full catalogue read; the catalogue loads on catch-up or a save's fresh preflight.
HomeController starts this narrow list independently of library/diary hydration
and owns request/removal generations. ContinueWatchingStore owns its bounded,
account/API-scoped, read-only saved presentation, with root account/activity
clearing even while Home is unmounted. Explicit Watch soon priority is preserved.
Ready TV renders in the personal slot while Watch soon is unresolved; an actual
film priority takes that slot and moves TV to the existing lower rail. A shared
Home-owned carousel GlobalKey preserves active episode controllers across these
mutually exclusive placements, including in-flight saves and Undo. There is one
progress section, and no new library/diary/catalogue dependency for initial TV.
`continue_watching_carousel.dart` owns Home's optional heading and All (N) action,
with the same lazy all-shows sheet and responsive heading reflow. External-heading
callers retain their separate footer treatment. For you's bounded carousel sizes
to the selected page so offscreen picks do not add a section gap.

Season ratings are owned by the movies/show feature. `season_rating_service.dart`
accesses the separate season-rating API; `season_rating.dart` carries ordered
seasons, missing scores and audience-specific aggregates. The lazy,
account-bound `season_ratings_controller.dart` clears private state on account or
show changes and rejects stale reads/writes. `season_ratings_section.dart` owns
the selectable 0–10 curve; `season_rating_sheet.dart` owns a recoverable personal
rating draft. The show page retains its existing overall score, episodes, reviews
and activity tabs, adding Ratings without changing watch progress. Presentation
and guest-return handling stay in `show_detail_action_flow.dart`; signup supports
the actor-bound `rate-season` handoff. Offline widget previews and a dedicated
Patrol journey use fictional data. Backend contract, migration and guarded local
fixtures: `../FlixieBE/docs/season-ratings.md`.

Watchlist's counted opportunity shortcuts are feature-owned by
`watchlist_opportunity_service.dart`, `watchlist_opportunity_controller.dart`,
`watchlist_opportunity.dart` and `watchlist_opportunity_shortcuts.dart` under the
existing data/presentation/models folders. The page coordinates selection;
`WatchlistFilters.opportunityMovieIds` and `watchlist_selection.dart` project the
matches without changing the underlying saved collection or mixing show IDs.
Full-list checks start only when a shortcut is selected (or its explicit retry
is used), then share their results across shortcuts during that page visit.
Opening and ordinary resume do not start an unrequested scan; labels omit
unknown counts and do not report an unstarted check as a failure. Requested
checks run up to two requests of 25 films together using the authenticated
`/users/me/watchlist-opportunities` endpoint. Edits prune removed films and
queue only additions, including during a scan. Account, country and subscription changes invalidate previous results.
Watch soon is hidden while a
shortcut is active. New-arrival history is private backend state, independent
of push opt-in. See `../FlixieBE/docs/watchlist-opportunities.md` for source-time
confirmation, quiet baselines, regional release windows and local fixtures.

`WatchlistController` owns its initial saved-title read through
`WatchlistDataService.getSavedTitles` and `WatchlistSnapshot`. Watchlist bypasses
the full-library route gate, uses already-ready saved/watched collections when
available, or reads `/users/:id/watchlists?includeDetails=true&view=saved`.
Each private page holds up to 400 saved films and shows combined. The cursor
follows ascending film IDs, then ascending show IDs. Watchlist and offline sync
read all pages before publishing so counts, search, filtering and bulk actions
always cover the same full set. This bounds each response, while total client
memory still scales with the size of the list. A failed page keeps the last
complete snapshot. A stale read stops before fetching another page. Older
servers ignore the view and return the original single detailed response.
The endpoint returns saved metadata and watched flags without diary bodies
or favourites.
Those skinny flags remain feature-local and never mark Auth's library complete.
Loading/error/empty states stay distinct, with retry and offline-copy recovery;
refresh retains ready titles. Owner, activity, collection and request generations
reject obsolete responses. Superseding reads have separate HTTP request scopes.
Watchlist actions read movie favourites separately if needed. Full hydration
preserves any collections replaced while the read was in flight.

Auth replaces edited library collections. Watchlist compares those references
and tracks watchlist, diary and show-progress revisions for saved-title reads.
Visible cards request friends and providers in pages of 20. Offscreen filters
request only the data the filter needs. Regional offers for movies and shows
share one POST to `/media/watch-providers/batch` per page, with up to 25 titles
for a full services scan. Results are keyed by media type and ID. Only confirmed
offers, including empty groups, enter the cache. Unknown results can be retried.
The account cache publishes once per page. Experience filters start with two
concurrent batches of up to 25 titles. When both responses to
`POST /recommendations/watchlist-fit` with `batch: true` advertise
`maxTitles: 100`, the remaining requests can each carry up to 100 titles.
A 400 on a larger read returns that filter run to batches of 25. Results remain
scoped to the account and criteria and are reused across edits. Clear watched
submits only confirmed IDs to `/users/me/watchlist/clear-watched` in sequential
groups of 25. Only acknowledged removals update membership directly. Skipped or
uncertain responses trigger one saved-title refresh without touching the diary.

Watch soon is owned by Watchlist: `data/watch_soon_service.dart` accesses the
private actor-bound API; `presentation/controllers/watch_soon_controller.dart`
shares saved priorities between title actions, Watchlist and Home. The root
AuthProvider proxy clears account state synchronously and rejects stale results.
Reads start when the account is ready, in parallel with a bounded account/API-
environment-scoped presentation copy owned by `data/watch_soon_store.dart`, then
refresh on activity or explicit refresh. The controller owns the single resume
refresh even while the Watchlist screen is open. A ready priority does not await
diary/TV readiness. Logout, mutations and authoritative watchlist membership
invalidate obsolete copies. See `home-loading.md` for limits and timing evidence.
Priorities are
separate from social watch plans. `watch_soon_section.dart` renders the full
Watchlist collection (three initially, with expansion) and Home's single newest
cue. `watch_soon_button.dart` owns the one-tap save/removal control. Existing
watch-log flows retain responsibility for cinema, companions, ratings and notes;
the backend clears priority inside successful viewing/removal transactions.
`watch_soon_previews.dart` provides offline Flutter Widget Previewer fixtures.
Backend contract and local fixture details: `../FlixieBE/docs/watch-soon.md`.

The app is organized by feature. Keep related code together and make each file's
responsibility clear. Use Provider/ChangeNotifier for observable state and
GoRouter for navigation, following existing code. Add a layer when it owns real
logic, caching or coordination; simple API calls do not need a mandatory chain
of controller, use case, repository interface and implementation.

## Ownership and folder convention

Installation analytics eligibility is shared infrastructure in
`core/analytics/first_open_analytics_store.dart`. Bootstrap prepares it before
other preference writes; `AnalyticsController` owns consent-gated dispatch of
the property-free `app_first_open` event. It is separate from the guest-owned
welcome-seen flag, because deep links and restored accounts can skip that UI.
Existing installations do not become first opens on upgrade. See
`docs/analytics.md` for limits and Slack reporting configuration.

| Location | Responsibility |
|---|---|
| `lib/main.dart` | Bootstrap, dependency wiring and app lifecycle |
| `lib/app/` | App-wide routing and theme |
| `lib/core/` | Infrastructure or UI genuinely shared by features |
| `lib/features/<feature>/data/` | Feature API/storage access |
| `lib/features/<feature>/models/` | Feature-specific data and state types |
| `lib/features/<feature>/presentation/pages/` | Screen composition, navigation and widget lifecycle |
| `lib/features/<feature>/presentation/controllers/` | Observable feature state, async coordination and commands |
| `lib/features/<feature>/presentation/widgets/` | Independently understandable UI sections with explicit inputs/callbacks |
| `lib/features/<feature>/presentation/` | Other cohesive presentation logic, such as selection or sheet flows |
| `lib/models/` | Existing models shared across multiple features |

Use this convention as features are added or cleaned up. Create only the folders
needed by the feature. Existing `domain/` folders hold pure rules such as
Watchlist release/availability matching; a domain layer is optional. Keep pure
logic independent of HTTP and widget state. Avoid whole-repo moves just to make
all existing features identical.

Pages/widgets may import their feature controller and models. Controllers depend
on feature data access, models and shared infrastructure. Data services depend
on API/storage infrastructure and models, not widgets. Shared infrastructure
must not depend on feature screens. Existing shared auth caches are a documented
exception to complete feature ownership, not a pattern to expand.

Use named responsibilities rather than `helpers.dart` or miscellaneous buckets.
Move widgets that have a coherent purpose; small private helpers can stay with
their owning widget. Feature-only types stay in the feature. Promote code to
`core` only when multiple features need the same behavior.

## Watchlist reference

Start with the screen, then follow the responsibility you need to change:

| File, relative to `lib/features/watchlist/` | Owns |
|---|---|
| `presentation/pages/watchlist_screen.dart` | Layout, filter controls, row wiring, navigation and lifecycle subscriptions |
| `presentation/controllers/watchlist_controller.dart` | Library snapshots, loading/error state, session changes, stale-response guards and bounded enrichment scheduling |
| `presentation/watchlist_selection.dart` | Pure search/filter/sort projection and movie/show visibility |
| `presentation/watchlist_action_flow.dart` | Action sheets, confirmation, analytics, persisted-action coordination and success/error feedback |
| `data/watchlist_data_service.dart` | Watchlist API boundary, using existing movie/show/user services |
| `models/watchlist_filters.dart` | Filter choices and independent copies for edits |
| `models/watchlist_show_entry.dart` | Saved-show parsing and metadata enrichment |
| `presentation/widgets/watchlist_movie_row.dart` | Film and show rows and their action sheets |
| `presentation/widgets/watchlist_artwork.dart` | Portrait posters and privacy-aware metadata |
| `presentation/widgets/watch_soon_rail.dart` | Watch soon posters and access to the complete collection |
| `presentation/widgets/tonight_filters_panel.dart` | Applied filters, media tabs and the Pick one button |
| `presentation/widgets/filter_sheet.dart` | Draft selection, match count and service choices via `watchlist_services_sheet.dart` |
| `presentation/widgets/watchlist_pick_sheet.dart` | Pick one and Pick again from the controller's filtered library |
| `presentation/widgets/watchlist_movie_search_sheet.dart` | Film and show search for Add title |
| `presentation/widgets/watchlist_friends_viewing.dart` | Friend previews and detail sheet content, preserving each user's badges |
| `presentation/widgets/watchlist_providers_inline.dart` | Availability previews and provider detail content |

The controller exposes read-only library/cache collections and copies of filter
choices. Apply edits with `updateFilters`, search with `setSearchQuery`, and list
changes with named commands. It has no BuildContext or widget navigation. The
screen owns text controllers, app-lifecycle/auth subscriptions and the
post-frame scheduler passed into the controller; disposing it cancels future
publication. Sheets and action feedback belong to the action flow/widgets.

The controller uses AuthProvider's current library and shared movie-provider
cache rather than adding a second app-wide cache. Its injected data service
provides a small boundary for tests. The older `WatchlistActionsController` is a
shared action facade used by other features; it is distinct from this screen's
stateful `WatchlistController`. Do not copy the facade as a template for a new
state owner.

### Adding or changing behavior

- **Card appearance:** change the owning widget; preserve responsive reflow and
  badge borders. Add a widget regression for changed interaction/layout.
- **Filtering/order:** change selection/rules and test resulting visible titles,
  including unknown metadata and movie/show ID overlaps.
- **Data loading/paging:** change the controller/data service. Keep batches
  bounded, reject stale account/filter results, and test errors/disposal. Normal
  browsing enriches visible cards in 20-item batches; availability/friends
  filters may need to inspect the whole library through that bounded queue.
- **An action:** put confirmation/feedback in the action flow, persistence in
  the data service and owned-list changes in controller commands. Update shared
  auth state only after persistence succeeds.
- **Native paging:** run the dedicated Patrol journey in addition to focused
  controller/widget regressions. It must not reinstall the daily development app.

New focused tests go under `test/features/watchlist/`; existing Watchlist tests
remain under `test/`, with shared fakes in `test/support/`. Use strict fictional
fixtures, not live accounts. See [testing](testing.md) for commands and limitations.

## Movie Detail section ownership

`movie_detail_screen.dart` now composes the page and owns its tab/expansion state.
`MovieDetailController` owns core data, optional sections, refresh generations,
viewer guards and disposal. It uses the existing `MovieService` and delegates
independent retry/retained-section state to `MovieDetailSectionsController`.

`MovieDetailActionFlow` coordinates watchlist, favourites, lists, watch logs and
reviews through the existing services and sheets. Saves check the captured viewer
and load generation before publishing into controller state. Watch-log persistence
stays in this flow; widgets receive explicit callbacks.

`MovieDetailHero` owns poster palette/contrast state and the header. `MovieFriendsSection`
owns the full friends sheet and its search/tab state, preserving each avatar's
badge border. Providers, photos, trailers and watch history remain separate widgets.

Movie Detail requests `/movies/:id/images?view=detail` for up to 12 photos and
the total gallery count. Opening a photo, choosing See all or scrolling near the
end of the strip shares one `view=gallery` read through `MovieDetailController`.
The preview stays visible on failure. Servers without a count already return the
whole gallery, so the app skips that second read.
Dormant private dashboard/social/list implementations and an unused rating sheet
were removed. Live rating remains available through the watch-log sheet.

The page is 1,199 lines, down from 3,881 before this batch. This improves navigation
and responsibility boundaries; it does not establish a runtime speedup. See
[performance baselines](performance-baselines.md) for recorded measurements.

## Movie and TV reviews

The detail controllers load a viewer's first four reviews on demand and use
the visible total for both the tab and the See all button. The initial page
belongs to that detail screen. The All Reviews sheet reuses it, requests up
to 20 more on open and follows the next cursor only as the reader approaches
the end. Failed pages retain their cursor for retry. Changing account closes
the sheet and discards pending results. Legacy array responses are complete
and need no continuation. Review pages stay out of the public title cache.

## Movie collections

`MovieCollection.preview` reads three public films for the Movie Detail card.
Opening the collection loads the full viewer-specific progress. When that
response advertises `watchlistBatchSize`, `collection_watchlist.dart` sends
up to 25 selected film IDs per request and checks that each receipt accounts
for exactly those films and the signed-in owner. The Watch the rest sheet
publishes confirmed saves once and keeps failed selections for retry.
Older servers continue to use bounded single-film requests.

## TV Detail ownership

`show_detail_screen.dart` composes the page, tabs, expansion controls and spoiler
preference subscription. `ShowDetailController` owns progressive summary/full
loading, independent section retries, viewer generations, episode progress and
save state. `ShowDetailService` provides injectable access to existing services;
it adds no cache or duplicate API implementation.

Show detail opts into a season index. Only explicit `episodesPending` rows
require an extra read. Installed backend versions returning full seasons still
work. `ShowDetailController` loads the current season first, shares pending
reads and discards responses from a previous viewer or index. The corresponding
`TvSeason` joins public episode metadata to that viewer's progress by episode
ID. No private progress is shared between screens or persisted in this cache.

The authenticated season index also supplies the viewer's optional
`userState.episodeReminderEnabled`. A missing field hides the bell for older
servers and guests. `ShowDetailController` owns private reminder state and
serializes saves through `ShowDetailService`. `ShowEpisodeOptions` renders
the guide, bell and phone permission offer in Episodes. When there is no
released episode left, the other tabs show these below the main actions.
The backend owns the subscription, air-date check and inbox record.
The app reuses the existing show notification route. Delivery is documented
in the backend repository under `docs/episode-reminders.md`.

`ShowViewingTimeline` and `ShowWatchActions` use the same
`TvShowEpisodeProgress` selection. The header opens the episode sheet or
jumps to the relevant season. The primary button marks only the next
released episode through `ShowDetailActionFlow`. Otherwise it opens the
overall show rating. `MediaWatchButtons` shares button layout and Watchlist
state presentation with films. Each page retains its own save callbacks.

The catch-up picker always offers the indexed regular seasons. It loads the
chosen season and up to three earlier seasons at a time for a requested range.
A failed read leaves other seasons available for browsing. Only a validated
`EpisodeCatchUp` prefix can produce a save preview. An individual checkbox
does not prepare a range or display a prompt.

`ShowDetailActionFlow` coordinates watchlist, favourites/ranking, rating, reviews,
lists and episode/season saves with Undo. Responses belong to the initiating
account and load generation. A partially saved season only undoes its successful
subset; repeated episode taps cannot start another save.

The hero, streaming providers, friends, episodes, episode sheet and metadata
sections live in `presentation/widgets/show_*`. Provider tabs own their selection.
Friends retain each user's badge border. Episode progress and the next episode
are computed once for the episode list, rather than once per card.

The page is 930 lines, down from 3,382 immediately before this batch. This is a
responsibility change, not a measured speedup. See the
[TV cleanup record](performance/2026-10-07-tv-detail-cleanup.md).

## Home loading and subscriptions

`home_screen.dart` composes the page, navigation/sheets, scroll controllers,
image warming and visible recommendation tracking. `HomeController` owns trending,
recommendations, Continue Watching, watchlist state and per-movie friend signals.
`HomeDataService` provides injectable access to existing services; it adds no cache.
`HomeWatchPlansController` owns legacy direct/group plan loading, visibility, ordering and
reminder synchronisation through the existing watch-request cache.

Each section has its own `HomeSection` listenable. A friend response updates only
its movie card. `HomeHeroCard` contains the existing hero presentation and explicit
action callbacks. `home_session_updates.dart` scopes notification counts and
recovery messages. The page subscribes to account identity; greeting/profile
updates have their own selector. Notification/profile-only updates do not reload
Home. Activity changes and explicit refresh still invalidate the appropriate data.

Generation and account guards reject late responses and saves after account
changes. Failed optional refreshes retain useful data; denied sections clear private
content. Same-account snapshots retain activity versions and incomplete-load state
so remounts revalidate when necessary. The resume profile-read fix remains intact.
The page is 1,555 lines, down from 2,723 immediately before this batch. See the
[Home cleanup record](performance/2026-10-07-home-cleanup.md) for verification.

## Own Profile ownership

Search and the own Profile route open without the route-wide library gate.
Profile keeps its identity/header and tab controls mounted while the embedded
`LibraryReadinessGate` protects only Taste and Stats from interpreting pending
collections as empty. Diary and Activity retain their independent reads. The
embedded state reuses account-guarded library hydration, retry and saved-copy
recovery. Only Watchlist, Stats, title details, collections and Pick for Us retain
the full-screen guard: their initial state/actions consume saved collections.
Social, messages, notifications, community, reviews, history, Wrapped, people
and Settings use their independent reads. Friend compatibility waits for viewer
favourites within its controller; Settings guards only the genre editor sheet
so an unloaded selection cannot replace saved preferences with empty values.

`profile_screen.dart` composes the header, totals, tabs, routes and scroll
lifecycle. `ProfileController` owns Library extras, ratings, activity filters and
cursor paging, lazy Stats, account/activity subscriptions and review deletion.
Each request checks its account, load generation and section version. Logout
clears private content immediately; old requests cannot restore it.

`ProfileDataService` is injectable access to existing user/show/person services;
it adds no cache. The unused friends load is removed. `ProfileActionFlow` owns
provider/ratings sheets and delayed Continue Watching dismissal with Undo; it
captures the initiating account/load and copies lists before edits. Provider and
Continue Watching loads publish independently and retain useful data on ordinary
refresh failure. Manual profile refresh suppresses duplicate activity-version
reloads while it performs its own explicit load.

Library, Activity, Stats, viewing insights, favourites and tabs have named
widgets. The notification button selects only unread count; notification-only
updates preserve header/Library widget identities and issue no Profile reads.
Stats remains lazy, joins overlapping requests and reuses loaded data on tab
returns; person enrichment remains bounded to four directors. The page is
213 lines, down from 2,160. Existing imports of ProfileFavouritesLibrary remain
supported through the page's export. Friend Profile now has its own owners below.
See [the Profile cleanup record](performance/2026-10-07-profile-cleanup.md).

## Friend Profile ownership

`friend_profile_screen.dart` composes the cover, toolbar, header, totals, actions,
tabs and routes. It updates the existing controller when the viewed user ID
changes, and disposes its listener with the page. The page is 279 lines, down
from 2,142; the unused legacy layout and its private review-card implementation
were removed.

`FriendProfileController` owns the viewed profile, reviews, activity cursor,
fresh/cached friendship status and rating/favourite compatibility. Results are
scoped to both viewer and subject through load generations and section versions.
Changing viewer/subject clears private state, resets tab/paging state and rejects
old responses. Concurrent load-more taps are suppressed. Notification-only
AuthProvider updates do not fetch again. An unavailable initial profile does not
start its additional sections. Same-account ordinary refresh failures preserve
already-useful data; reviews/activity keep their retry state.

`FriendProfileService` exposes existing UserService/FriendService methods without
an added cache. `FriendProfileActionFlow` owns friendship writes, confirmation,
movie search and watch-invite sheets, capturing its initiating viewer/generation.
Old writes cannot publish to a new person/account; stale removal confirmations
cannot start a write. Open shared-rating/invite sheets replace their content when
their initiating profile scope changes. The existing API remains responsible for
permission filtering.

Header/actions/totals/tabs have named widgets, and `buildFriendProfileContent` returns individual
Overview/Activity/Reviews children to the owning lazy ListView. It does not wrap
a whole tab in an eagerly built Column. `friend_shared_ratings_sheet.dart` owns
the bounded comparison sheet. Current badge borders, public-preview list rules,
the incoming-request Accept/Decline exception, milestone access, creator covers,
favourite galleries and rating agreement remain intact. Controller publications
still rebuild the page; extraction is not a claim of section-level rebuild or
retained-memory improvement. See the
[Friend Profile record](performance/2026-10-07-friend-profile-cleanup.md).

## Existing architecture and remaining work

Watchlist is the reference for this cleanup, not a claim that all features have
already migrated. Group Watch Plan still contains a large screen with mixed
responsibilities. Movie Detail, TV Detail, Person Detail, own/Friend Profile and
Home now have explicit section owners. Several shared action controllers forward
existing services directly. AuthProvider delegates prefetch/polling and account-scoped screen data to named
owners, including session recovery. It keeps account/readiness transitions, auth
operations and screen-facing refresh effects; simplify further only where a clear
ownership boundary exists and relevant regressions protect it.

Shared authenticated screen chrome uses `FlixiePageScaffold`,
`FlixieTitleAppBar` and `FlixieSectionHeader`. Immersive detail layouts can retain
their custom scaffold when justified. Use existing theme tokens and the official
Flixie wordmark/icon.

## Review checks

Optional movie/show interviews and extras remain in the movies feature:
`data/title_video_service.dart` owns the anonymous backend read,
`models/title_video.dart` validates title/media/region identity, the existing
detail controllers own loading and stale-response rejection, and
`presentation/widgets/title_videos_section.dart` receives admitted videos and
is stateless: it displays thumbnail/title and optional spoiler labels, and forwards
one-tap playback to the existing player. Empty responses omit the section.
Backend source selection/quota/caching belongs to `FlixieBE/src/services/titleVideos`;
no publisher filtering or secrets live in Flutter. See [title videos](title-videos.md).

Check that the state owner and data entry point are obvious, UI widgets receive
explicit inputs/actions, and extraction has not added duplicate caches or altered
request ordering. Protect account isolation, cancellation, retry and save outcomes
with focused tests. Measure before making performance claims. Follow AGENTS.md
for native tests, deployment and compatibility policy; the archived build 70
contract is retired.

## Social ownership

`social_screen.dart` owns tab composition, legacy route IDs, navigation, account
keys and the refresh signal. Activity, People, Groups and Communities mount on
first visit and retain their state while browsing within the same account.
An account change discards both visible and hidden tab state. The message badge
subscribes to the unread total in `SocialMessagesButton`, independently of the page.

| File, relative to `lib/features/social/` | Owns |
|---|---|
| `presentation/controllers/social_people_controller.dart` | Friends loading, stale-read rejection, single-flight request responses and confirmed cache updates |
| `presentation/controllers/social_groups_controller.dart` | Group/invitation snapshot, refresh generations and confirmed creation/invite outcomes |
| `data/social_groups_service.dart` | Social group cards and pending invites in one viewer-scoped read. Only legacy list responses need inbox and missing member reads. |
| `presentation/widgets/social_people_view.dart` | Directory, pending requests and action feedback |
| `presentation/widgets/social_groups_view.dart` | Group search, navigation, invite actions and create-sheet presentation |
| `presentation/widgets/social_group_controls.dart` | Group search field, invitation summaries and empty states |
| `presentation/widgets/create_group_sheet.dart` | Existing two-step creation form and member selection, bound to its opening account |
| `presentation/widgets/social_activity_view.dart` | First-visit feed mounting, scope retention and feed visibility |
| `presentation/widgets/social_account_sheet.dart` | Close root-navigator feed sheets when their opening account changes |
| `presentation/pages/community_activity_feed.dart` | Community filters/paging/settings, account generations, relationship snapshot and foreground/visible polling |

The Groups tab requests `view=social` from `/groups/user/:userId`. The accepted
count is independent of the five-member avatar preview. The preview stays in
the tab's snapshot and never serves as a chat or Watch Plan roster. Only
confirmed groups enter the shared account cache. Pending invitations come
from the current requests and memberships, independent of inbox paging.

Around Flixie builds post cards as they enter the feed viewport. Saved pages
advance by bookmark cursor even if all the posts on one page have since become
private. Discover and Following poll for the first post’s type and ID using
`view=head` with `limit=1` for older servers. The banner pauses further checks
until the reader refreshes. Full cards remain in place while it is visible.

Opening Following in People requests the first 25 visible profiles. Friends and
Following sort the loaded names alphabetically. Startup and Friends skip
the directory. `GET /community/following/people?view=directory` searches the
full visible directory by name or username. Load more keeps the search and
cursor together. The account cache shares pending reads, rejects stale pages
and preserves confirmed follows and unfollows. Legacy servers still supply an
ID-ordered directory for local filtering when Following is opened.

The app no longer reads, imports or updates stars. Friend search preserves
source order. Around Flixie and Following use Latest by default and offer
Popular. The legacy For you sort applied a boost to starred authors. Home’s
personal film and show recommendations are independent of this sort.

People loads its own friends rather than prefetching activity and groups. The
Friends feed loads activity when visited. Existing shared auth snapshots remain;
this cleanup adds no global cache or new state-management framework. Membership
workers stop scheduling when their owner becomes stale. Feed timers pause for
hidden scopes, disabled ticker branches and app backgrounding; disposal releases
timers, observers and listeners. Older unused FriendsSubView/GroupsSubView files
and dormant inline friends cards were removed. Use the focused Social tests and
opt-in `social` simulator scenario described in the performance ledger.

## Watch Requests ownership

`social/presentation/pages/watch_requests_screen.dart` composes the historical
direct/group Watch Plans retained by the compatibility routes.
Its public detail-route type is re-exported from `watch_request_detail_screen.dart`,
which owns notification-to-group resolution. The controller holds one viewer/route
snapshot, filters, drafts and busy state; `data/watch_requests_service.dart` owns
direct/state/visibility reads and a four-worker group-count projection.

The `presentation/watch_requests/` flows own creation/responses, scheduling,
completion and movie choices separately. They capture their initiating controller
and page context, guard follow-up work, and keep sheets bound to that account.
Widgets under `presentation/widgets/watch_requests/` own list sections, controls
and the bounded calendar prompt. Existing FriendWatchPlanFlow and the separate
GroupWatchPlanV2Screen retain their responsibilities. Account/request changes reset
the page scope; listener disposal and microtask refresh coalescing stay in the page.
See the [cleanup record](performance/2026-10-07-watch-requests-cleanup.md) for
validation and runtime limits.

### Unified Watch Plans — 7 November 2026

New plan creation belongs to `features/watch_plans`; historical direct and group
plans retain their models, data, detail routes and flows above. `/plans` composes
the new hub with earlier plans, and `/plans/:planId` owns unified plan detail.
`watch_plan_list_card.dart` owns the common hub summary for both models.
`watch_plan_preview.dart` preserves every direct participant and the first
actual watch; the compact backend projection supplies only its viewing date,
without private notes or review bodies. See `docs/watch-plan-shared-recaps.md`.
`MovieWatchRequestSheet` in `movies/presentation/widgets/watch_request_sheet.dart`
is a compatibility entry that delegates creation to the unified composer while
preserving the initiating viewer and film/friend/group/cinema context.

| File, relative to `lib/features/watch_plans/` | Owns |
|---|---|
| `models/unified_watch_plan.dart` | Versioned plan, place, schedule, participation, proposal consent, personal log state and attributed attendance reports |
| `data/unified_watch_plan_service.dart` | Actor-authenticated `/watch-plans` reads, cursor paging, revision-bound mutations, independent logging and explicit solo copies; reuses the existing catalogue/people boundary |
| `data/unified_plan_reminders.dart` | Existing reminder-policy scheduling/cancellation for the current viewer's confirmed consent; flexible, missed, reported absent and logged viewings do not schedule reminders |
| `presentation/controllers/unified_watch_plan_controller.dart` | Detail/hub loading, busy/error state and disposal/load-generation guards |
| `presentation/pages/unified_watch_plans_page.dart` | Account-keyed hub/detail composition, action eligibility and orchestration of personal logging, sheets, cache and refresh callbacks |
| `presentation/widgets/unified_plan_composer.dart` | One Film / People / Where / When draft for solo, one/several friends or an existing group, including stable retry identity |
| `presentation/sheets/unified_plan_sheets.dart` | Bounded, scrollable, root/safe-area, account-bound choices for people, place and schedule; Cupertino schedule controls on Apple platforms, Material calendar and explicit numeric time on Android |
| `presentation/widgets/plan_attendance_editor.dart` | The logging viewer's report of who watched or couldn't make it, without editing another person's RSVP or diary |
| `presentation/widgets/unified_plan_providers.dart` | The viewer's own saved-provider matching and loading/retry states; other hosts' subscriptions remain private |
| `presentation/widgets/unified_plan_previews.dart` and `shared/plan_summary_rows.dart` | Home/group plan previews and shared rows/avatars; each user's own badges and dividers only between rows |

The existing account-bound `social/data/watch_request_cache.dart` holds unified
snapshots alongside legacy snapshots, coalesces reads and rejects obsolete
in-flight results. Successful writes remember the returned revision there.
Home's `HomeWatchPlansCarousel`, Social's preview controller and group previews use
this cache rather than introducing another app-wide store. The service follows
all list cursors and rejects a repeated cursor instead of silently showing a
partial list.

Participation and agreement remain distinct state even when **Join & agree date**
submits both for the displayed proposal. Pending invitees do not silently join or
veto people already joining. The organiser explicitly confirms. Replacement
date/place proposals retain the current arrangement until agreement and
confirmation; an invalid home host blocks confirmation. All declines offer an
explicit solo copy with `originalId`, preserving the original history.

`RewatchLogSheet.planAttendance` is an extension slot for the feature-owned
attendance editor. Each person saves only their own watch/rating. Attendance is
an attributed report, not another person's participation response or diary
write; a reported absent person can still log themselves. When a participant
rates, the backend prompts remaining eligible attendees once to log independently.
Pending, declined, personally missed, reported absent and already logged people
are excluded, as are blocked/departed members. An unrated watch sends no prompt;
a later Diary rating follows the exact `MovieWatchEntry.watchPlanId` link and
cannot prompt an unrelated viewing of the same film. Backend transaction and
delivery ownership, the two additive local-only migrations and guarded fixtures
are documented in `../FlixieBE/docs/unified-watch-plans.md`.

Logging is available before a scheduled date. The optional `firstWatch` API
projection identifies the first saved own watch for a shared viewing; its chosen
date is displayed as the actual date and offered as an editable suggestion to
later attendees. Unknown dates remain unknown and separate viewing keeps personal
dates independent. The original schedule remains visible in history. The exact
owned `watchEntryId` links review creation/editing to the saved diary entry.
Typed save failures preserve the draft; failures in post-save refresh or reminder
work cannot report an already committed watch as unsaved.

The composer uses full-ratio mini posters or an overlapping shortlist stack.
Solo place choices omit together/separate wording and host selection. Home's
account-bound carousel projects unified, historical direct and historical group
plans through the existing preview controller, shows up to three with replies
first, and exposes the complete active count only after all sources load. Partial
loads keep retry access instead of claiming an exact total. It replaces the
duplicated Home preview sections while preserving their existing detail routes.

## Shared list saves

The owner editor sends the complete friend selection in one list PATCH.
When the API returns `sharingNotificationsHandled: true`, the list, membership
and sharing notices have committed together. Only older API responses use
the per-friend fallback. Both creation sheets and the editor share the same
50-friend picker. The owner does not count towards the limit.

A confirmed edit closes the sheet immediately. The lists screen owns refresh
and retry feedback. `MovieListsProvider.listForEditing` waits for fresh membership
after a write so a second edit cannot restore an outdated selection.

## Movie List Detail ownership

`movie_list_detail_screen.dart` is the 348-line composition entry point. The list
scope is keyed by viewer, owner and list ID; changing accounts or routes disposes
its provider, metadata controller and action context. Notification-only profile
updates do not change that scope. The page owns sort/contributor choices and wires
individual cards into the existing lazy sliver grid.

| File, relative to `lib/features/movies/` | Owns |
|---|---|
| `presentation/controllers/movie_list_detail_controller.dart` | Membership, optional owner metadata, refresh generations, account/disposal guards and denied-access state |
| `data/movie_list_detail_service.dart` | Injectable metadata reads through existing UserService; no new cache |
| `presentation/controllers/movie_lists_controller.dart` | Existing item snapshots and writes; list-read versions now reject responses predating a confirmed edit and suppress publication after disposal |
| `presentation/movie_list_detail_actions.dart` | Confirmation, navigation, member reads/writes, account-bound root sheets, duplicate-action guards and feedback |
| `presentation/movie_list_selection.dart` | Nonmutating ordering, contributor/poster projections and list metadata formatting |
| `presentation/widgets/movie_list_detail/` | Header, members, controls, poster cards, empty state, friend picker and movie/show search picker |

API membership remains authoritative over route permission hints. Denied access
removes private page content and edit controls; ordinary refresh failure retains
useful metadata. Late owner/search responses cannot replace newer state. Member
writes dismiss their own root sheet rather than the list route. Movie/show IDs
remain independent, and the title picker stays open for multiple additions.

Poster metadata and controls wrap; grid column count adapts to width and text
size. Each user's badges remain in owner, member and contributor avatars. This
screen still fetches the full item collection: lazy card construction is not API
paging. See the [cleanup record](performance/2026-10-07-movie-list-detail-cleanup.md)
for populated simulator observations and validation.

## Account cache ownership

`lib/core/auth/auth_account_cache.dart` is owned by one AuthProvider instance.
It holds screen snapshots, notification dismissals/unread count, friend identity
versions and region-scoped movie streaming availability/preferences. Its `clear`
operation releases all account data and invalidates pending provider callbacks.
Friend versions remain monotonic so existing screen invalidation contracts hold.

AuthProvider keeps its public cache getters and update methods as the screen-facing
facade. It owns Firebase/profile/session readiness, account transitions, notifications,
badge/platform effects and listener delivery. Its session recovery owner implements
retry and refresh orchestration. It clears the account owner before
account transitions and on disposal. An account switch also resets the cached unread
count; badges still use the existing app-owned sync path.

AuthPrefetchCoordinator retains the existing API implementation and warming budget.
The cache owns on-demand streaming-provider single-flight state, checks its reset
generation and region alongside AuthProvider's session guard, and rejects queued
old-account requests after a reset. It adds no global cache, state-management layer
or eager provider fetch. Watchlist keeps its visible-page loading and active-title
pruning; partial refreshes preserve already loaded sections and notification
suppressions.

## Session recovery ownership

`lib/core/auth/auth_session_recovery.dart` is per AuthProvider, with no separate
notifier or global session state. It owns the bootstrap timeout, recovery error,
three scheduled retries (5/15/30 seconds), foreground retry cancellation, token
and profile timeouts, shared profile/resume requests and the two-minute resume
throttle. Reset invalidates old account work and clears pending references;
completion checks identity so old requests cannot release new requests. Disposal
cancels timers and rejects pending results. Underlying SDK/HTTP work is bounded
and its late results ignored; it is not forcibly cancelled.

AuthProvider supplies the current Firebase user, profile loader and explicit
callbacks. The facade retains initial profile/terms/social-signup readiness,
authentication status, account/cache resets, routing notifications and all public
methods. Recovery applies profile results through the facade; a successful resume
increments activity with its refreshed-profile marker, invalidates friends activity,
and restarts the existing notification poller. Home consumes that marker to avoid
a duplicate profile read. A throttled resume only restarts polling.

Temporary failures preserve saved content and use the existing retry UI/schedule.
The same four invalid Firebase session codes terminate the local session through
the facade. Valid tokens are reused; a newer API 401 token refresh cannot be
replaced by an older SDK result. Recovery never starts broad prefetch on resume.
See [the recovery record](performance/2026-10-07-session-recovery.md).


## Person Detail ownership

The 216-line page composes the route, owns its auth subscription and controller
lifecycle, records opens and navigates to movies, shows and photo routes.

| File, relative to `lib/features/movies/` | Owns |
|---|---|
| `data/person_detail_service.dart` | Existing parallel detail/credits reads, images and favourite persistence |
| `presentation/controllers/person_detail_controller.dart` | Route loading/retry, late-result guards, retained merged credits, viewer library sets and favourite busy/account guards |
| `presentation/person_filmography_selection.dart` | Pure typed credit merge, role/media/year/search/personal filters and sorting |
| `presentation/person_detail_action_flow.dart` | Persisted favourite feedback/latest-list update, external links and bounded root-navigator credit sheet |
| `presentation/widgets/person_detail/` | Hero, biography, photos/grid/viewer, stats, known-for cards, filmography controls and credit rows |

Public detail data survives account changes without refetching. Personal library
sets change with the current User snapshot; personal filters reset on viewer
change. A pending old-account favourite cannot publish into the next account,
and an open credits sheet hides its personal rows when its viewer changes.
Successful favourite writes apply to the latest shared list, preserving unrelated
edits. The page disposes its auth listener and owner; biography/search/photo
controllers stay with their named widgets. No new app-wide cache or state package
is introduced. Controller publications still rebuild the page; the measured
before/after record, rather than extraction alone, determines runtime conclusions.
See [the Person Detail record](performance/2026-10-08-person-detail-cleanup.md).


## Group Watch Plan ownership

The shared 241-line V2 page composes standalone/embedded routes, subscribes to auth
and the two refresh signals, and publishes count/backdrop changes. Its route-owned
`GroupWatchPlanController` keeps plans, per-plan members/names, selected plan and
vote drafts. Same-turn refresh notifications coalesce; newer reads may supersede
stalled ones. Account/route epochs and load generations reject stale publication.
A write invalidates pre-write reads without waiting for them. Film choices and
schedule edits can replace the matching active plan from a complete save response,
preserving the roster, selection and other drafts. An incomplete or stale reply,
a concurrent refresh, or a change that needs reminder cleanup triggers a normal
reload. Home and Social still receive refresh signals after a successful save.

`GroupWatchPlanService` exposes existing group/plan/member reads and reminder
cancellation. `GroupPlanViewData` in `group_watch_plan_selection.dart` projects
pure stage/membership rules. `GroupWatchPlanActions` owns account-bound root sheets
and persisted-action feedback. Named `group_plan_*` widgets own the collection,
cards, invitation, voting, proposals, scheduled details, member progress and header.
The existing recap/schedule/shared-poster components remain in use.

No additional cache or state framework is introduced. Each request retains its
own group's accepted members and each user's badge border. Account switches clear
private data and remove old-account sheets. Draft picks are pruned when their
plan/candidate disappears. See [the cleanup record](performance/2026-10-08-group-watch-plan-cleanup.md)
for populated measurements and validation limits.

## Watch Request composer ownership

`features/movies/presentation/widgets/watch_request_sheet.dart` retains the public
`MovieWatchRequestSheet` entry point and composes the invitation sections. The
238-line sheet owns its message input, account binding and controller disposal.
`WatchComposerController` owns recipient collections, movie choices, the schedule
and one-shot submission state. `WatchComposerProviders` shares provider reads only
within that sheet/account/region, rejects superseded recipient responses and
clears its maps when the sheet closes. Membership reads remain fresh per selection;
failed provider reads are evicted for retry.

`WatchComposerService` exposes the existing friends/groups/provider/search/send
operations. `WatchComposerActions` owns root/safe/bounded sheets, navigation and
feedback, with account guards before callbacks. Confirmed sends cannot be retried
because analytics failed. Named `watch_composer/` widgets own recipients, movie
choices, location/provider matching, scheduling controls and submission UI. Avatar
badges are preserved. No new app-wide cache or state framework is introduced.
See [the composer record](performance/2026-10-08-watch-composer-cleanup.md).

## Group Insights ownership

`features/social/presentation/widgets/insights_tab.dart` composes the tab and binds
its group and account to `GroupInsightsController`. The controller owns the period,
loading/error state, overlapping-read sharing, stale-result guards and disposal.
It calls the existing `GroupService.getGroupInsights` through an injectable function;
there is no added repository/service wrapper or persistent cache. The shared API
client already coalesces identical HTTP reads.

Live content, period controls, loading placeholders, pulse metrics, highlight,
review, member and watcher widgets live in `widgets/group_insights/`. Unused signal,
genre-cloud, movie-rail and variant-card implementations were removed after checking
callers. Review identity/content changes reset spoiler disclosure. Empty/error
states keep period selection accessible. Account changes clear private state and
reset the period; unrelated account notifications do not reload.

Keep rating eligibility in the existing `MovieRatingPrivacy` owner and each user's
avatar border in `ProfileAvatarView`. Watcher mappings preserve optional avatar and
badge fields, including legacy URL rendering; reviewer/contributor fields retain
their existing API mapping. The tab is 61 lines (previously 1,489); its 11 owning
files total 1,077 lines, largest 234. See the
[cleanup measurements](performance/2026-10-09-group-insights-cleanup.md).

## Search ownership

`features/movies/presentation/pages/search_screen.dart` owns composition, focus and
navigation. `SearchScreenController` owns the query/mode, 400 ms debounce, loading,
paging and retry state for one mounted screen. Query/mode changes and disposal
invalidate older completions; identical pending work shares its future. Refresh
supersedes old pagination, and failed refresh retries page one while retaining
visible results. SearchService remains the query API. Opening Search, changing an
empty search mode and refreshing its empty state read only local history; Search
no longer loads or renders trending films. There is no additional catalogue cache
or repository layer.

`data/search_history_store.dart` owns the existing five-entry device-local history
key and serialises writes. It is deliberately not account-owned data. The
`presentation/widgets/search/` folder contains query/mode controls, default content,
results and movie/show/person/collection tiles. Each content view passes its scroll
view directly to FlixieRefresh so native iOS refresh keeps a single scroll owner.
The notifications button selects only its unread count. Notification changes
do not rebuild the Search body. Rating privacy stays with MovieRatingPrivacy.

Search keeps optional mode, artwork and caption metadata beside the original
five-string preference. It is pruned on eviction, removal and clearing. No
history lookup needs a catalogue fetch. The two-person selector stays isolated
from ordinary history. The All tab can enhance a strong person match with
up to four credits. `search_credit_selection.dart` uses full credits and media
type plus ID. A known-for overview may describe a verified title. It cannot
add a title. Supplemental credit failure leaves the ranked search intact.

Studio selection opens a bounded sheet and uses a separate search controller
for paged `GET /search/company/:id/movies` results. Returning preserves the
query and company matches. SearchWatchlistController coordinates member writes
with the existing film and show services, checks library readiness and merges
successful changes into the current account. Guests use GuestAccess and
GuestWatchlistStore, including a snapshot refresh for direct Search links.

See the [Search cleanup record](performance/2026-10-09-search-cleanup.md) for the
final validation and populated runtime comparison.

Advanced Search (`/search/advanced`) is a public, independently browsable route.
`advanced_search_screen.dart` owns the two-person flow and existing movie/show
navigation. `AdvancedSearchController` owns selection, request generations,
loading/error/retry and local All/Films/Shows filtering. It reuses
`PersonService.getPersonCredits`; `shared_title_selection.dart` intersects full
cast/crew lists by **media type plus ID**, merges repeated roles and retains
portrait metadata in `models/shared_title.dart`. Known-for previews cannot
create matches. There is no new backend endpoint, database table, account state
or persistent credit cache.

`search_person_picker_sheet.dart` presents the root/safe-area, keyboard-aware,
bounded scrolling choice sheet. Its private `SearchScreenController` reuses
debounce, paging, retry and stale-response guards; submitting a picker query
does not add it to ordinary search history. The other selected person is
excluded. `advanced_search_widgets.dart` owns person fields/portraits and shared
title rows with complete role labels. Result lists are lazy, and dividers occur
only between items. See `docs/advanced-search.md` for isolated local fixtures
and focused checks.


## Signup flow ownership

`authentication/presentation/pages/signup_screen.dart` offers a viewing country
on the email and social profile forms. `models/signup_country.dart` matches
the phone’s region against the existing country catalogue independently of
the app’s English locale. Continue submits the visible country ID with the
profile. A cleared or unavailable choice stays optional.

Signup, Settings and Watchlist service filters use the regional streaming
catalogue in `settings/data/reference_data_service.dart`. Preserve the server's
order. Settings keeps previously saved IDs outside the current catalogue
until explicitly removed. Only the Pick for Us logo lookup uses the legacy
global list. The backend verifies streaming offers with TMDB and handles
regional caching. Keep the JustWatch availability credit in the UI.

`authentication/presentation/pages/signup_journey_page.dart` owns the current
first-task chooser for Watchlist, Favourites, logging, avatar selection
and streaming services.
Each successful task remains available with a completion tick. Saved watches and
reviews return to the chooser; skipping tasks does not complete the account.
Only the chooser's explicit Explore action finishes optional setup (deferred
non-setup guest actions keep their existing handoff behavior).

The router reconstructs an account-bound general journey after a cold start when
setup is unfinished and no specific pending task exists. Terms, missing profiles,
persisted diary drafts and exact watch invitations retain priority. Saved ticks
hydrate through AuthProvider's existing account/activity-guarded library loader
in the background; the chooser's first frame never waits for it. Legacy
`/onboarding` URLs redirect through this flow and preserve only validated internal
destinations. The old six-step page, widgets and unused state/API code were
removed at the user's request on 7 November 2026.

`presentation/controllers/signup_services_controller.dart` owns the retained
country/services/availability state, stale-result guards and explicit persistence.
Draft and saved country IDs take priority over the phone region. The chooser
and watchlist suggestions open the same services step. On country change,
the controller hides the old list immediately, ignores late results and
keeps selections that are available in the new list. While service data
is loading, empty or unavailable, only the selected country is written.

`data/setup_service.dart` requests `GET /utils/streaming-providers/:countryId`
only for a known country. It checks the returned country ID and preserves
the regional order in the preview, full list and search. The backend checks
the country's movie and TV catalogues against streaming offer types and
known provider IDs. It ranks providers with at least five local selections
by selection count and uses regional display priority for ties and other
services. Signup never falls back to a global provider list.

`signup_services_step.dart` and `signup_account_choices.dart` render these optional
controls. Settings retains score/spoiler preferences, Profile retains taste tools,
and Social retains communities. Public favourites, ratings and community joining
still require their own explicit actions. Existing private device taste remains
readable by Home recommendations; the retired wizard's writer is removed.

Focused tests live under `test/features/authentication/` and `test/app/router/`.
Dedicated native continuations are `patrol_test/signup_resume_test.dart` and
`patrol_test/signup_purpose_progress_test.dart`. The October six-step benchmark
[report](performance/2026-10-09-onboarding-cleanup.md) is historical evidence,
not a performance measurement of this replacement.

## Notification inbox ownership

`features/profile/presentation/pages/notification_screen.dart` owns inbox loading,
polling, filtering and action coordination. Its rendered card is
`widgets/notification_inbox_card.dart`, including the inbox visibility/headline
rules. `core/utils/notification_destination.dart` owns destination selection;
`core/utils/notification_profile_badges.dart` resolves each sender's badge data.
Keep changes anchored to these live owners and their focused navigation tests.

The unreferenced legacy `notification_request_card.dart` was removed on 9 October
2026. Do not recreate its separate schedule/action rules: actual Watch Plan
responses belong to the current plan destinations. The evidence and original
source are retained in `docs/performance/2026-10-09-notification-cleanup.md`.

## Settings ownership

`features/settings/presentation/pages/settings_screen.dart` composes settings
sections and navigation. It selects only displayed authentication values rather
than subscribing to every AuthProvider change. `widgets/settings_edit_profile_sheet.dart`
owns the editing session and its save feedback; the public
`showSettingsEditDetailsSheet` entrypoint remains exported from the page for
existing callers. `controllers/settings_username_check.dart` owns cancellable
username validation and stale-response protection. The existing
`SettingsController` remains the API facade.

Country selection, blocked-user management and the episode-spoiler preference
live in `settings_country_picker_sheet.dart`, `blocked_users_sheet.dart` and
`episode_spoiler_setting.dart`. Country reference data is loaded once per editor
opening (retry on failure); no new global cache is introduced. Profile writes
stop before subsequent fields and cache publication when the account changes.

## Movie Lists overview and editor

`features/movies/presentation/pages/movie_lists_screen.dart` owns overview filters,
sort/search and route/menu wiring. Its list provider is keyed to the selected
account ID; existing `MovieListsProvider` retains collection/cache/API ownership.
`widgets/movie_lists/movie_list_grid_card.dart` owns previews and each
collaborator's badge avatar. `movie_list_editor.dart` owns the editor session,
submission feedback and created-list navigation; `list_collaborator_picker.dart`
owns relationship selection/search; `list_editor_layout.dart` keeps actions
reachable while the body scrolls.

`controllers/list_editor_relationships.dart` loads friends/groups only when that
scope is chosen, coalesces overlapping reads and reuses successful results for
that editor session. Errors are retryable, not disguised as empty relationships.
It introduces no global cache. Late responses after disposal/account change are
ignored. The editor stops follow-up member writes/navigation on account changes,
disables repeated save while saving and retains failed drafts for retry.

## Community Discussion ownership

`GenreCommunitiesView` owns directory search, membership updates and the
All/Joined filters. `CommunityShortcuts` shows the first four joined entries
in the same alphabetical order. Shortcuts and directory rows open the same
route and refresh membership on return. Social uses compact Watch plans and
Pick together links inside this tab, retaining the plan preview on other tabs.

`features/social/presentation/pages/community_discussion_screen.dart` owns route
composition, draft/actions, membership confirmation, moderation and focused-reply
scroll/highlight behaviour. `controllers/community_discussion_controller.dart`
owns thread/membership reads, reply paging and request generations. It exposes a
read-only reply-list view, coalesces overlapping first-page reads, and rejects
stale membership/paging responses. Writes explicitly request a fresh reply page.

`widgets/discussion/` contains the standalone discussion composer, author/menu
row, reply display and reply input. The page exports `CommunityDiscussionComposer`
to preserve existing imports. Author widgets retain each user's badge data.
Focus uses a loaded reply before fetching it separately, waits for layout when
needed, and ignores old results after refresh/moderation. No new global cache.
Thread and reply loading indicators are independent; spoiler-hidden discussions
still do not fetch replies until explicitly revealed.

`SpaceCollection` owns Latest and Polls. Changing filters invalidates pending
responses and discards the old cursor. Polls sends `filter=polls` on every page
and hides ordinary threads from older mixed responses while retaining Load more.
`DiscussionPreview` renders the spoiler boundary, excerpt and author with the
original badge data. Opening the full thread handles revealing and voting.

`SpaceCollection` requests `pollPreview=true` and `pollPosters=true` only for
discussion lists, including cursor pages. Older clients can still request a
text-only preview. A preview carries the first three ranked titles and the viewer's
pick if it falls below them. `optionCount` and `totalVotes` cover all titles.
`CommunityPollPreview` ranks legacy full responses locally when `optionCount`
is absent. Opening a discussion still requests the full poll for voting.

### Community Discover, Reviews and People

`SpaceCollection` retains Discover offset paging and People member cursors.
`CommunityDiscover` renders the first ranked result once, then builds the
remaining rows lazily at a width and text scale appropriate to the viewport.
`CommunityMediaControls` shares the filter controls with Reviews. The API
supplies the year from the film release date or show first air date.
The device's rate-first preference still controls film score visibility.

`GenreCommunityFeedScreen` owns review filter, sort, ratings and cursor state.
`GenreReviewCard` keeps spoiler reveal state local to the individual post.
The reviewer's rating and eligible-member average use separate privacy checks.
The public post is the canonical destination for replies. Both tabs use
`CommunityWatchlistButton` and the viewer's library for saved state.

`CommunityMemberRow` uses the public profile for the name and avatar, and
the original post for the optional reviewed title. With `reviewPreview=true`, the People API loads
the latest eligible review for each author in one query per visible page,
using the Reviews feed's visibility and media scope. It returns only post
identity and media title/artwork. Viewer-specific follow status respects
explicit preferences before friendship defaults. Older responses can omit
both additions. Following always requires an explicit action.

## Pick for Us ownership

`features/pick_for_us/pick_for_us_screen.dart` owns the flow and recommendation/
Watch Plan actions. `data/pick_for_us_service.dart` retains the API contract, with
response types in `models/`. `controllers/pick_people_controller.dart` loads only
the selected viewer type, reuses successful results for this flow and isolates
retry errors. Disposed flows ignore late responses; account/service replacement
resets the flow. `widgets/` owns the viewer search/rows and result card. The screen
exports service/models for existing imports. There is no global relationship cache.

### Pick navigation and Social plan preview

The retained shell's five signed-in branches are Home, Search, Watchlist, Social
and Profile. `/watchlist` owns the third navigator and retains search, filters
and scrolling. Its embedded presentation omits the standalone back button;
existing availability-date and check-in URLs remain supported. Library shortcuts
select the tab with `go`, so the bar and visible page stay aligned. Guest tabs
remain Home, Search and You. Native iOS, the Flutter capsule and the tablet
sidebar map the same destinations. Expanded phone navigation has labels; compact
native navigation keeps its accessible icons. At large text sizes the Flutter
capsule uses one full-width selected label below the five accessible controls,
preserving text scaling without splitting every label into narrow fragments.
A native rebuild is needed for the Swift symbols and labels.

`/pick-for-us` is an independent pushed flow. Home's `HomePickActions` follows
the personal cue, with Pick for me (solo) and Pick together
(`company=friend`). The diary shortcut stays in the header. Social
offers the shared entry beside its plans area across all scopes; the bounded,
scrollable header preserves small-phone/enlarged-text access. Each loaded group
offers Pick together with `company=group&groupId=...`. The picker validates that
the initial group is in the current viewer's loaded group list and within the
existing known 2–12-member limit before enabling a request. Opening never starts
a recommendation request. Account/service/entry-mode/group changes reset the
flow; results survive a film-detail round trip. Close returns to the opening
screen, while a direct link can return Home without a prior route. Existing
library readiness and explicit Watch Plan saves remain. Shared and solo film
opens retain `source=pick` and the existing consent-gated choice event. `/plans`
remains an independent pushed hub; legacy request and notification routes remain.

Watch Plans owns `models/watch_plan_preview.dart`,
`presentation/controllers/watch_plan_preview_controller.dart` and
`presentation/widgets/social_watch_plans_entry.dart`. They project the legacy
direct and compact group snapshots plus unified plans from WatchRequestCache, share its in-flight
reads and freshness window, hide mismatched account data synchronously, and keep
failed/partial previews distinct from complete empty results. Social mounts the
same entry above all four scopes, linking the featured plan or full hub. Active
previews exclude the viewer’s saved watch or personal missed response,
even while other participants have not responded. `finishedForViewer` preserves
that distinction for legacy summaries; the hub includes those in Past, and
`UnifiedWatchPlan.isPastFor` owns the corresponding unified classification.
Ratings remain optional: saving an unrated watch also finishes the viewer’s part.
Loads follow visible-tab entry, activity, plan refresh, foreground resume and return
from plan routes. Hidden Social scopes retain the entry; hidden navigation
branches do not initiate preview refreshes. Tablet's secondary column keeps its
people shortcuts without duplicating the new plan preview. Short feed viewports
use a horizontally scrollable audience selector with complete labels; enlarged
preview content remains scrollable under a viewport-relative cap.

Pick's screen analytics name is now distinct. Controlled, consent-gated
`picker_results_returned` and `picker_choice_made` events describe API outcomes
and explicit film-detail opens/successful plan creation. Film-detail navigation
carries `source=pick` into existing downstream action attribution. No title IDs,
viewer names, friend identities or preference text are added to telemetry.

## Add to List ownership

`widgets/add_to_list_sheet.dart` and `widgets/add_show_to_list_sheet.dart` are
compatibility entry points for the shared `add_to_list/media_list_picker.dart`,
which owns selection, membership loading, partial saves and undo. Creation lives in
`widgets/add_to_list/create_media_list_sheet.dart` and reuses
`ListEditorRelationships` for lazy collaborator reads, retries and lifecycle guards.
Personal creation makes no relationship request. Picker state resets on account or
movie replacement. Movie and TV membership now use the ID-only batch endpoint for their media type.

## Batch movie-list membership

`UserService.getMyListsContainingMovie` fetches matching IDs from the authenticated
`/users/:userId/lists/containing/movie/:movieId` endpoint, then intersects those IDs
with list metadata. It never downloads each list's contents or caches membership.
Movie and show detail request `includePreviews=true` to get counts and posters
only for matching lists. Older servers return IDs alone, so detail falls back to
the overview when there are matches. Pickers already have their own metadata
and permissions and use the default ID-only query. Both paths use the signed-in
overview visibility rules. Movie Detail shares the pending `friends-activity?view=detail`
read between friend cards, list previews and the signed-in viewer's review
count. The total follows the review page's author visibility rules and can
include non-friends. Legacy arrays still use the friend summary for the count.
If the count is unavailable the tab loads its first page when visible. A new
session, viewer or movie cache revision keeps refreshes separate.
`MovieListsProvider` propagates membership errors; Add to List shows retry/cancel
rather than presenting failed reads as empty selection. Backend-first rollout is
required. See [the benchmark report](performance/2026-10-09-list-membership-batch.md).

## List overview and Friend Watch Plan

The overview repository returns at most four poster items per visible list and
gets movie/show/item counts through one grouped aggregate. Counts do not depend on
the poster limit. Collaborator and group-member badge data remains in metadata.

Friend Watch Plan keeps stage selection, local review state, compact/header UI and
callback wiring in `friend_watch_plan_flow.dart`. Choices, recap and invitation/
scheduling/attendance have separate widgets; button styling and text styles are
shared. No new cache, subscription or state-management layer was introduced.

### Group Chat and shared reviews

`GroupChatTab` owns composer state and watch-request actions. Its
`GroupChatSession` owns initialization for one account/group and retains the
message stream across rebuilds. Rebinding clears data and invalidates late async
results; repeated notifications for the same owner do not start another load.
`GroupChatService` is the small injectable data boundary, with no shared cache.
`group_chat/group_chat_messages.dart` renders the conversation and routes cards;
`group_chat_request_sheet.dart` owns the fallback detail/reply composer and
its disposal. The 50-message Firestore limit and existing read observer remain.

The public `review_card.dart` entry point retains the card and exports the existing
sheet API. `review/review_detail_sheet.dart` owns expanded content, safety/delete
and optimistic reactions. `review/review_reactions.dart` owns reaction presentation
and chip animation. Safety caching and reaction persistence keep their existing
owners; this is a structural extraction, not a new caching layer.

### Notification inbox lifecycle

`notification_screen.dart` owns app/route visibility and auth subscriptions,
refresh composition, navigation and feedback. `NotificationInboxController` owns
account-scoped loading, its visible-only polling timer, request coalescing,
dismissal/read state and mutation-generation guards. The page publishes its
results to the existing AuthProvider cache only for the current account.
`notification_inbox_actions.dart` coordinates invitation responses and preserves
success when secondary sync fails. `widgets/notification_inbox/` contains the
inbox/filter view and bounded options sheet. Existing NotificationService and
notification destination/visibility/badge helpers remain the shared data rules.

Group Members: `GroupMembersScreen` keys its page by account/group. Its
`GroupMembersController` owns coalesced loading and cached sorted selection;
`widgets/group_members/` owns the member tile, role menu and invitation sheet.
Mutation follow-ups and invitation completion must verify the original page owner.

Media sharing: `MediaChatShare` coordinates the destination chooser and composer.
`MediaShareSession` binds a flow to its originating account, uses existing nullable
recipient caches and checks ownership between send preparation steps. The friend
and group composers under `features/sharing/presentation/widgets/` own their text
controllers. Their suggested notes are hints only: blank notes stay empty through
the send session, leaving the existing media card without a user caption.
`models/chat_share_media.dart` owns the shared movie/TV wire payload;
its model remains exported from the original entry point.

## Watch logging and watch-together plans

`movies/presentation/widgets/rewatch_log_sheet.dart` owns the account-bound editor draft, responsive full-height phone/bounded tablet layout and persistent Save footer. `showMovieWatchLogSheet` is the common presentation entry point; caller action flows retain API writes and cache publication. `watch_companion_picker.dart` reuses `FriendSearchScope` to search friends by name or username and preserves every selected user's badges. `models/watch_log_details.dart` carries the additional editor fields to its owning flow. Movie Detail, Watchlist, History and direct-plan completion share the editor.

Direct single-title plans use the additive `lightweight` flag and exist without an acceptance/date step; multi-title and group planning keep their existing agreement flows. Retrospective companion logs and standalone/edited movie logs use `/watch-requests/log-watch`, with a stable draft ID and a transaction for the actor's watch, rating, spoiler-aware review and optional shared-plan link. Notification log routes point to the precise plan/person viewing, never an unrelated watch of the same film. Backend migration must precede client rollout.

External companions use `movies/models/external_watch_invite.dart`, `data/external_watch_invite_service.dart`, the shared companion picker, and the post-save `external_watch_invite_sheet.dart`. Backend `ExternalWatchInvite` links to the actor’s permanent viewing; it does not model a fake user. Only an authenticated owner can retrieve its sharing token. Recipient preview/claim routes return limited film/date/inviter context, and claiming atomically reserves a single recipient and creates the direct-plan link without creating their watch. `ExternalWatchInviteScreen` then hands off to existing plan completion. `PendingWatchInviteStore` retains the token across account setup/restarts; `/invite?watch=…` reuses the installed app’s existing universal-link path and `/watch-invites/:token` is an internal setup destination. App-store deferred-link attribution is not provided; share copy tells new installs to reopen the link.

Invite-first onboarding: `/guest/watch-invites/:token` is an anonymous read-only preview of the explicitly shared film and inviter; it is not a watch-history endpoint. `WatchInviteSignupContext` keeps that context alongside the established signup form. `PendingWatchInviteStore` retains the explicit Rate now intent, then binds the claimed request ID to the actor account. Required auth/profile creation and current terms still precede claim. The router permits only the invite, its exact viewing and its saved confirmation before optional onboarding; it never marks setup complete. `WatchInviteSavedScreen` hands back to ordinary onboarding afterwards. Other app destinations keep their existing setup guard.


Multi-companion retrospective logs now use one direct Request with explicit
`WatchRequestParticipant` membership, independently of permanent Groups. Single
companion logs retain their existing direct identity; adding another person upgrades
that same viewing. List/state reads include member profiles and badges. Completion
serializes responses per Request and waits for every participant's own response.
`WatchRequest.viewingPeople`/`viewingPersonIds` unify direct and ad hoc membership
for recap, Home and watch-history projection. Existing separately linked historical
requests are preserved; no automatic historical merge or permanent group creation.


## Signed-out Home discovery

`features/guest/presentation/guest_home_screen.dart` owns pull-to-refresh,
independent section retries, detail navigation and the account handoff. It
reads films through `TrendingService.getTrendingMovies` and regional cinema
releases through `MovieService.getNowPlayingMovies`. The guest screen does
not request social, community or curated previews. Signed-in Home shares the cinema rail and spotlight
pager with guest Home. Each screen owns its data and save actions.

`guest_home_welcome.dart` owns the account header, Pip, search, the device
watchlist shortcut and the film-night invitation. Long-pressing Pip opens
the arcade. `compact_trending_carousel.dart` uses Home’s content-sized pager
to feature up to four films with separate landscape art and contain-fitted
portrait posters. `home_cinema_rail.dart` shows up to four
regional releases. `home_title.dart` provides contain-fitted portrait
artwork, metadata and the save control. Titles wrap, and large text can move
featured copy beneath the poster.

`guest_home_sheets.dart` presents all results from either feed. The shared
`home_watch_options.dart` loads regional offers on demand through MovieService
or ShowService and delegates details and saves to the calling screen.
Only verified watch URLs use `WatchProviderLink`. Home supplies its own
save feedback to `GuestAccess.require`. The existing device store owns
persistence, movie and show identity, and account handoff.

Cold app opening is owned by `StartupProjectionGate` in the app router builder.
The native layer and first Flutter frame show the same upright 88-point F on
charcoal; Flutter scales it to 170 points with one continuous projection sweep,
then reveals the existing 180-point wordmark below. Its two-second intro runs
above the mounted router while requests start. Home can prepare usable first-
viewport data and artwork before the 160ms dissolve, within a four-second total
cover budget. Three soft dots indicate pending preparation; Reduced Motion keeps
them static and skips the projection movement. Recovery and direct destinations interrupt it;
lifecycle/ticker visibility pause it without replay. `StartupProjectionFrame`
also owns the steady session/boot composition. Native assets are generated by
`tool/render_projection_launch_test.dart` into ProjectionLaunch (iOS),
projection_launch (legacy Android) and projection_system_f (Android 12).
`StartupProjectionScope` suppresses the former Home-only overlay while preserving
its reveal/completion callbacks, so no second branding sequence runs.
The scope also carries a first-Home preparation callback and actual cover
visibility. `home_startup_preparation.dart` owns bounded data/artwork readiness
and route/account cancellation. Home's first-layout callbacks still run behind
the cover, avoiding a request/reveal dependency cycle; full library hydration is
independent. Recommendation impressions wait until the cover is gone. A timeout
reveals the existing section-level loading, fallback and retry states. This is
a cold-opening refinement and does not run preparation again on a normal return.

The standalone Home fallback reveal is owned by HomeStartupGate. Home mounts beneath a
root overlay; the shared StartupWordmark travels from its native launch bounds
into the measured Home header over 580 ms. The enclosing retained-tab shell uses
NoTransitionPage so an implicit iOS page slide cannot offset that measurement. Reduced motion or an unavailable
header uses a 160 ms stationary fade. The handoff does not wait for plans,
trending, library hydration or image warming. It never reopens for background
refresh or retained tab/account changes, ignores inactive Home branches and
withdraws before a root deep link paints. Personal, library and trending sections
resolve independently; portrait placeholders, short content fades and bounded
size transitions handle arriving data. The saved-film rail reserves its portrait
and two-line title footprint before the first library response, so populated
content does not insert a new section above Trending. Auth SplashScreen still owns
session recovery; no catalogue requests moved into router/auth. The older wordmark
launch exports and `tool/render_startup_brand_test.dart` remain for approved
lettering verification; production launch resources now use the F exports above.
`StartupWordmark` preserves the exact Home/shared lettering. Branding is decoded
before Flutter's first frame; the launch stays charcoal while the revealed app
retains its selected appearance.


On startup AuthProvider requests a compact identity with up to 25 saved films
and four shows for Home and the widget. Preview rows never make
`User.hasLibrarySnapshot` true. Neither the post-frame warmup nor Home reveal
requests full collections. LibraryReadinessGate and actions that need all
collections join one read. Session generations reject late responses from a
different account. Per-collection merging keeps edits made during the read.

Resume uses a compact identity and checks the library revision when full data
is cached. A changed revision triggers a refresh. For servers without revision
support, a cached library is rechecked after six hours. Older clients can
still use the default complete profile response. The API decodes responses
over 32 KiB using Flutter compute.

Offline Library can refresh directly from saved titles and watched flags.
Its diary sync pages through 100 changes at a time, merges by watch-entry ID
and applies removals. The checkpoint advances with a complete, validated
snapshot. A daily reconciliation picks up related changes that do not update
a watch entry. Older servers can still return a full diary list.


### Own-profile weekly film diary

Profile requests the first two viewings in the current week with
`preview=week` and the UTC instants for consecutive local Mondays.
The owner-only response includes rewatch flags for earlier viewings.
If an older server rejects the preview with HTTP 400, the app requests
the legacy diary list and reuses it on opening Diary. Otherwise, opening
Diary supersedes a pending preview and loads the complete calendar.
Returning to Library reuses that calendar until the next refresh.
Library totals count active film models and show rows directly.

`ProfileDiaryScreen` is a private, independently loaded profile route at `/profile/diary`. `ProfileDiaryController` owns the current account, request generation, loading/retry and watch index. `ProfileDataService.movieWatches` uses the existing own-watch endpoint only after the diary opens. This route consumes no library collections, so it bypasses the collection-readiness gate while retaining ordinary authentication/onboarding routing. `diary_selection.dart` owns local calendar grouping, same-day rewatches and undated separation; UTC calendar-day arithmetic keeps week jumps stable across DST. The calendar and watch-entry widgets own presentation, bounded root sheets and existing title/profile links. Controllers reject stale account loads and sheets observe cleared selection on logout. Group attendees are read-only diary context (`groupCompanions`) rather than direct-plan companion edit selections. No public diary contract, TV logging change or startup fetch is added.


Release awareness: `features/movies/domain/release_status.dart` owns validated calendar-date/status rules shared by film and TV detail heroes. `unreleased_status_label.dart` renders the visible state; `unreleased_movie_prompt.dart` owns the root, safe-area confirmation. `showMovieWatchLogSheet` accepts movie identity and optional release metadata and checks new logs before mounting the editor, loading cached metadata for compact payloads; existing edits bypass this new-log prompt. Callers still own persistence and account validity. Whole-show status uses first-air date, separately from episode-level Continue Watching filtering.


## Optional taste setup

`features/taste` owns the post-action Build your taste flow. `TasteService`
uses existing film favourite/rating APIs and recommendation cache invalidation;
`TasteSetupStore` keeps account-scoped device dismissal/progress and activation
notifications. `TasteController` owns search generations, save state and viewer
guards. The page reuses the signup poster grid and existing rating editor. Home
hosts an invitation only after a saved action/library evidence; Profile always
links back. Signup and title action flows only mark eligibility after successful
activity; taste setup never intercepts or delays the original action.


### Pip collection

`features/pip` owns collection API access, account-scoped cached state, refresh on activity/resume, and the shared My Pip sheet. The navigation shell, Settings, diary and shared-watch success screen consume its widgets. Auth changes reset collection state synchronously and reject late responses. Backend entitlements are authoritative; cached data only preserves the last look. `core/app_icon/AppIconService` serialises native changes, combines founder and Cinema Club eligibility, and reports success only after the native callback. See docs/pip-collection.md.

## Referral visibility

`features/referrals/data/referral_prompt_store.dart` owns the account/device frequency cap. `presentation/saved_film_invite_prompt.dart` coordinates an optional post-save companion action through the existing movie-watch API and sharing sheet; `social_invite_empty_state.dart` supplies the Social entry point. It does not duplicate referral award logic. Signup availability drafts live with `OnboardingController` and persist after country/providers; the existing settings/availability services remain the API owners. `core/widgets/preference_switch.dart` represents unknown state without asserting a false saved choice.

Resume refresh presentation: automatic token/profile failures keep saved content
and allow the existing 5/15/30-second recovery attempts to finish quietly. The
persistent saved-content retry status appears only after that sequence fails in
the foreground. Explicit profile refresh, bootstrap and expired-session handling
retain their existing feedback. This does not classify every backend/SDK failure
as a user connectivity problem.

## Tablet Home composition

`features/home/presentation/widgets/home_tablet_layout.dart` keeps a single
scroll and refresh surface. At 680 logical pixels of available width and a
scaled 14px font up to 19px, the personal section and picker actions use the
left column. Discovery uses the right. Cinema, friend activity and plans sit
beneath both. Narrow windows and larger type use the phone reading order.
The tablet navigation rail supplies Pip when present. Other layouts show
Pip beside the greeting.

## Collectible milestone badges

Profile owns `models/milestone_badge.dart`, `data/milestone_badge_service.dart` and the badge picker/display widgets. `ProfileMilestoneBadges` binds requests to viewer/subject generations, refreshes own-profile awards after activity changes and persists at most three ordered selections through the badge endpoint. It is separate from role badges and avatar borders. The backend derives film eligibility from the existing lifetime milestone rules, persists awards independently of later diary edits and enforces earned-only selection, owner writes and existing milestone visibility. See `scripts/seed-dev-milestone-badges.ts` in the backend for guarded local display fixtures.

`MilestoneBadgeCache` owns a five-minute, session-only own-account copy and joins
startup/page reads. Auth selects/clears its owner and invalidates it on activity
and successful resume; saves replace the copy. Revision-scoped requests reject
late account, activity and save responses. Friend profiles always recheck the
server and are never stored in this owner cache. Badge failures stay local to
their controls; the larger milestone detail endpoint still loads on demand.


Guest community discovery: `features/guest/presentation/widgets/guest_communities_section.dart` owns the genre preview, responsive tile rows and bounded browse-all choice sheet. The preview is no longer mounted on guest Home. The widget receives catalogue records and a selection callback, uses shared visibility/icon/palette rules and derives the count from the available catalogue. It introduces no new API, membership write, cache or account state.


Guest watch-together education is owned by `features/guest/presentation/widgets/guest_watch_together_teaser.dart`: a labelled fictional plan, bundled poster, individually badged avatar examples and a bounded explanatory prompt sheet. It performs no API reads, membership writes or live invitations. Guest Home now uses a single film-night invitation in its place.


Around Flixie page entry uses the existing `_pushPage` route policy (instant iOS entry with interactive back). Like its previous direct builder, it does not wait on private library hydration: the feed reads only `/guest/community/activity`. Full feed rows are created by ListView.builder; the embedded preview remains bounded to three. Pagination, retry, public visibility and each activity owner’s profile badges retain their existing pipeline.

Regional title metadata presentation: `features/movies/models/regional_title_info.dart` parses regional responses and owns cinema/home classification selection. `RegionalTitleInfo` renders either the compact hero metadata/badge or the full classification/date section with retry. Film and TV detail pages pass their saved provider country into their heroes; missing ratings do not replace year/runtime or imply an all-ages classification. `RegionalTitleInfoService` shares public hero/details reads in a 32-entry, ten-minute memory cache and removes failed reads for retry. No user state or metadata is persisted by this app cache. The backend's existing bounded-memory regional endpoints remain authoritative; no schema or episode credit import is added.

Person recognition: `selectPreviouslyWatchedCast` in `person_filmography_selection.dart` intersects existing merged cast credits with separate film/show history sets, excludes removed/crew-only entries and returns deterministic public-metadata ordering. `PersonDetailController.previouslyWatched` is scoped to the current viewer and only exposes matches after both history collections are loaded. The person page requests existing AuthProvider library hydration when necessary; the optional section never blocks public credits. `PersonPreviouslyWatched` owns compact full-poster rows and a bounded, root/safe-area See all sheet that observes account changes. No additional credits endpoint or database storage is introduced. Backend person credit identity must include media type, since film/show numeric IDs overlap.

Recognition See all presentation uses `PersonRecognitionSheet` with the existing person's name/profile image and separate film/show counts. It sizes to content under an 85%-viewport cap, keeps the entire body scrollable for short/large-text viewports and uses a labelled Close action. Account guards remain in the presenting section; rows dismiss the root sheet before navigating. No persistent or remote data ownership changed.

Picker presentation: `PickResultCard` consumes feature-owned structured viewer offers/reason codes, prioritises three evidence-backed reasons and keeps the remainder available in disclosure. The screen owns session pass/Undo and the persistent result actions. `PickFineTuneSheet` owns an isolated editable draft and returns values only on Apply; cancellation leaves caller preferences unchanged. Existing provider setup remains the settings owner; `PickServicesCard` reads through `PickForUsService` and refreshes its account-scoped future after the settings sheet closes. No new persistent picker state is added.

Group picker availability: `domain/group_availability.dart` owns provider/access grouping and truthful check/access summaries. `PickGroupAvailability` renders the compact group module and lazily caches authorised group-member identities via the injected feature service; its bounded root sheet owns only temporary region/search UI. The API's provider IDs/access types/countries remain separate from identity metadata. Every known avatar uses the member's profileBadges; loading/failed identities use neutral placeholders. Account changes hide an open sheet before exposing another viewer's state. No global group-members cache or persistent session rows are added.

## Optional feature discovery

`features/discovery` owns the four-slide first-open introduction, static topic
catalogue, optional four-goal chooser, expandable Explore hub, return-use explanations and offline interactive
examples. Existing guest story widgets retain ownership of their fictional
badged people, provider, watch and TV examples. Topic reads make no API requests
or account writes; actual actions hand off to existing feature routes/selectors.
`/explore-flixie` is public and remains accessible through Settings. Old
`/getting-started` links redirect to the public Help Center. Search owns
validated query-mode entry and consumes focus without losing mode or back-stack
state. See `docs/feature-discovery.md` for flows, fixtures and focused checks.

The router uses guest-owned `FirstOpenStore` to check introduction eligibility
without consuming it on a pending redirect. A normal guest's decision stays
pending across startup auth refreshes until `FirstOpenIntroScreen.onShown` runs
after its first frame and persists the seen flag. Deep links and restored members keep
their destination. `/welcome` replays the benefits and `/start-exploring` opens
the goal chooser. The routed analytics consent wrapper defers optional consent
during intro/splash/auth routes without changing collection consent.
Consent gating reads the committed router configuration, with frame-safe delegate
notifications; an incoming Home URL is not treated as a completed startup.

The first-open Little stories presentation is composed by
`presentation/widgets/first_open_slide.dart`; `first_open_examples.dart` owns its
offline picker/watchlist interactions and diary/community artwork. Slide-local
choices survive page navigation in memory, with no account or API state. The
screen owns the PageController, accessible progress controls and existing
signup/sign-in/guest navigation. Flutter Widget Previewer entries are in
`first_open_previews.dart`; bundled poster provenance is in
`docs/welcome-artwork.md`.

## Optional return reminders

`features/return_reminders/data/return_reminder_service.dart` owns the account-bound
preference API and native device context. `ReturnReminderPresence` binds foreground
reports to the active owner and throttles them within the session; the app root
owns its lifecycle. The setting widget owns loading/save/retry state and uses the
existing explicit `NotificationOptIn`. It does not schedule local pushes or own
other notification preferences. The backend owns selection, cooldowns, current
intent checks, single-use claims and delivery. See
`../FlixieBE/docs/return-reminders.md` for consent, local fixtures and rollout.
## Save/log continuation and personal Home

`core/storage/account_guidance_store.dart` records separate save and log introductions
per account on this installation. It claims only after a confirmed product write;
storage failure falls back to quiet feedback. Guest/setup routes retain their
existing signup/setup continuation. `AccountPromptGuard` removes its own sheet on
an account change, without popping another route.

Watchlist owns `watchlist_save_feedback.dart`; Movies owns `watch_log_feedback.dart`.
Both use bounded, root-navigator prompt sheets. The first save explains Watchlist
and offers an explicit Watch soon action. Dismissing it never removes the save.
The first eligible new log shows the committed date, rating and note, with diary
navigation. Reviews/invites/reflections explicitly chosen or required by an
existing flow take precedence. Subsequent saves/logs use a toast with destination
access (or an existing Undo action), without automatic new-log share/invite promos.
Edits do not consume the first-log introduction. No automatic diary redirect is
needed to receive the quiet confirmation.

Home owns `home_personal_selection.dart` and `home_personal_section.dart`. The cue
prioritises explicit Watch soon, confirmed TV progress, a recent diary entry
and a genuine saved film, in that order. An empty viewer can start a search.
`DiaryEntryPreview` is owned by Profile and renders the actual watch
date, including its year, or Date not set. Longer private notes expand explicitly;
review/spoiler bodies are not included in this preview.

`HomeController.latestDiary` participates in account/generation guards, refreshes,
session snapshots and disposal. Its nullable success state can clear a removed
entry. `UserService.getLatestDiaryEntry` opts into `?preview=latest` on the existing
own-diary endpoint. The backend bounds this to one nonremoved entry ordered by
creation time and ID; ordinary diary clients retain their full viewing-date order.
No schema migration is needed. An older server that ignores the query is supported
by client-side owner/removal filtering and latest-created selection.


## Home composition and bounded previews

`home_screen.dart` owns the signed-in layout and navigation. The header keeps
the launch wordmark, Diary and notifications. `HomeGreeting` links to a visible
plan in the existing `today` state, or to plans needing attention. A date-only
plan never gets an invented start time. The lower `HomeWatchPlansCarousel`
retains the account-scoped preview, creation and full-list actions.

`home_personal_section.dart` chooses the leading cue. `homeRecentDiaryDay`
allows the current local viewing day and the previous thirteen calendar days.
If Watch soon takes over, the existing TV widget moves below discovery so
in-progress actions retain their state. The episode button requires confirmed
progress. The options sheet offers catch-up, management and removal. Diary
remains available in the header without a second preview.

On phones, `home_discovery_section.dart` follows the greeting and precedes
the personal cue. Trending opens first unless the viewer requested For you
or the chart is unavailable and personal picks are ready. Both tabs stay
mounted. Only the selected source receives input and runs animations.
`compact_trending_carousel.dart` displays the daily chart in cinematic mode.
`home_spotlight_carousel.dart` measures up to four For you pages with
wrapping titles. Both share `home_carousel_dots.dart` so each film has a
labelled 44-pixel navigation target. Only the selected,
visible recommendation qualifies for impression tracking. The shared
`home_watch_options.dart` looks up regional offers on demand. Signed-in saves
keep the existing separate film and show keys and account guards. Guest saves
use the device store. See all retains rich source browsing. For you also
links to tuning, editorial picks and challenges without preloading those feeds.

`home_recommendation_context.dart` filters friend evidence before showing
a score and preserves the actor’s badges. The full reasons and evidence open
in the existing context sheet. Trending observes the selected film’s friend
activity and warms one neighbour after reveal. Watchlist access stays in main
navigation. Home no longer preloads the separate watchlist availability tab.

`home_cinema_rail.dart` shares four portrait releases across signed-in and
guest Home. `CinemaRating` omits invalid, missing and hidden scores. The full
regional list retains save, detail and trailer controls.

`home_friends_section.dart` requests three activities from the past 14 days and
displays up to two after visibility and deduplication checks. `HomeActivityStory`
passes the existing ActivityTile reaction picker, counts and comments to
`HomeCommunityPreview`. The public feed remains separate. Both views honour
spoilers, rating privacy and each actor’s avatar border. Changes in friendship,
account or blocking invalidate an open post. Lists own between-entry dividers.

`pip_popcorn_builder.dart` paints only the six moving popcorn kernels; the official
character is a transparent project asset. Its animation runs once per mount, pauses
with Home's TickerMode and resolves immediately under reduced motion. It performs
no product state write and does not run a perpetual retained ticker.


Home activity previews share `home_community_preview.dart` across friend and
public sections. Pure type-specific labels, supplied scores, spoiler-safe
excerpts, list artwork selection and list links belong to
`presentation/models/home_activity_presentation.dart`. Sections retain feed
loading, viewer/block guards and navigation; full posts retain their existing
spoiler and social controls. `ProfileAvatarView.contentSize` opts into a fixed
image size with each actor's selected border outside it; existing `size` callers
keep their total-dimension contract. Offline examples are in
`home_activity_previews.dart`.


Home’s Watch soon card uses `watch_soon_home_card.dart` in the Watchlist feature. It owns the split poster layout, Log film action and bounded sheet for watch options and priority removal. WatchSoonSection keeps account-aware controller wiring, navigation and logging callbacks; a menu opened before an account change cannot remove another account’s priority. WatchlistProvidersInline exposes an opt-in compact summary while retaining its complete provider detail sheet and honest offer types; existing callers retain their full provider row. Home’s single newest-priority selection and ordinary Watchlist section are unchanged. See `docs/home-watch-soon-classic-split.md`.

## Public Flixie Picks

`features/flixie_picks` owns public API parsing, paginated reading routes and Home
presentation. PostgreSQL EditorialPost in FlixieBE owns independent draft and
published snapshots; Admin Flixie Picks owns authoring. The original bundled JSON
and poster files remain explicit test/provenance fixtures, not runtime post data.
The feature composes existing Watchlist services, library hydration, rating and
review editors for explicit movie/show actions. It owns temporary busy/error and
account-bound presentation state; Movies and Watchlist retain persistence and
editor ownership. Public reading performs no private API reads. See
`docs/flixie-picks.md` for storage, artwork, routes, fixtures and focused checks.


Home's recommendation data service opts media-aware clients into films plus
series with includeShows=true. MovieShort.homeKey namespaces membership,
selection, watched state, hiding/Undo and setup ordering; navigation/save actions
use the actual media type. Existing show/episode and movie logging flows retain
ownership. Backend show selection lives in recommendation/showRecommendationService
and pure mixing in mixedRecommendationSelection. Private show-dismissal feedback
is separate from movie feedback. See backend docs/mixed-home-recommendations.md
for compatibility, migration and guarded local fixtures.

Picks article collections own their bounded guest selection in
`data/pick_collection_store.dart`, orchestration in
`presentation/controllers/pick_collection_controller.dart`, existing media API
composition in `data/pick_collection_service.dart` and the native route/page.
`PickCollectionSignupContext` composes into the existing auth forms. Router
handoff is restricted to the exact pending article/chooser and still requires
profile/terms. GuestDiaryStore only pauses an earlier pending task; its drafts
are retained. No generic signup wizard or new activity tables are introduced.
