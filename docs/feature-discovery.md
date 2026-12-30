# First opening and optional feature discovery

On a fresh installation's normal guest launch, `/welcome` shows four swipeable
benefit slides using the approved **Little stories** design: Pick for Us;
film/TV watchlists, service filtering and episode progress; personal picks that
learn from ratings, recommendations and favourites; then friends, watch plans and communities. **Sign in**, **Create account** and **Keep
exploring** are available immediately. Account creation stays primary on every
slide; a separate Next arrow, tappable progress dots and swiping provide slide
navigation. Each slide scrolls independently. Viewing the introduction creates
no account, interest preference or notification permission.

The first slide has an explicitly labelled, offline Pick for Us example: Just me
or With friends changes the scenario, and Try another mood switches Hoppers /
Past Lives. These are illustrative film picks, with no API request, live provider
claim or TV-picking promise. With friends also shows an illustrative
“Dougasaur recommends this” line, not a real account endorsement. The watchlist's
Films / TV shows controls switch
between Past Lives, Interstellar and Hoppers, or a saved Severance example. The
third slide leads with **Your picks. Getting smarter.** and explains that rating
films, recommending films you love and saving favourites help Flixie learn taste.
A separate short paragraph explains that favourite actors and directors help
shape the next pick too. Its labelled Aftersun diary example has reversible
**Rate 8/10**, **Recommend** and favourite controls below the poster/title row.
Each updates the personal explanation beside a Past Lives suggestion; Recommend
shows a check when selected and uses a stable label at larger text sizes.
Switching it off restores any remaining favourite/rating explanation. These
actions remain widget-local and make no recommendation request, saved rating,
saved recommendation or account change. The heading
and copy precede the compact example, with scroll access at larger text sizes.
There are 16 logical pixels between the diary card and its helper line and
between that line and the next suggestion. Regional wording uses the existing
`context.l10n` resources: US English shows favorites/favoriting, while UK English
shows favourites/favouriting. As elsewhere in the app, this follows device/app
English preferences independently of the account provider/cinema country.
Providers describe availability rather than learning taste. A Grand
Budapest Hotel plan and Comfort watches discussion demonstrate the final benefit,
with official Pip artwork as decorative companions. Example choices survive
swiping away and back during the same intro; they do not become account settings.

`guest_welcome_seen_v1` records the first actually displayed welcome on a normal
guest launch. A pending redirect does not consume it. The decision remains
pending across repeated startup auth refreshes until the welcome renders a frame.
Restored members and explicit destinations intentionally resolve the introduction
without showing it. Returning guests and restored members do not repeat it;
sign-out does not restart it.
Existing installations with the seen flag retain it. Direct title, invite and
authentication destinations take precedence. Persistence failure falls back to
browsing. Guest Home's **Explore what you can do** replays the slides on request.
The existing analytics consent sheet is deferred during the intro, splash and
authentication routes; collection stays disabled until consent.

Consent deferral observes the committed router configuration, including its empty
initial state. The requested Home URL can still be resolving to Splash/Welcome,
so it is not sufficient evidence to show consent. Delegate changes are coalesced
into a subsequent frame to avoid rebuilding a parent during route restoration.

The four goal choices are retained at `/start-exploring`, linked from the Explore
hub. They open search, the local guest diary, show-filtered search, or an
explanation of Pick for Us. Skip returns Home without clearing a pending action.
Account creation and sign-in remain explicit choices.

**More ways to enjoy Flixie** opens a root, safe-area, scrollable choice sheet for
communities, challenges, games and personalisation. It also links to the complete
Explore hub and reasons to return. The sheet finishes closing before navigation.

`/explore-flixie` is public and also available from Settings under Support.
Six expandable sections contain 29 independently accessible topics; one section
opens at a time. `?topic=tv` opens a topic directly; unknown topic values fall back
to the overview. The story tour stays at `/why-flixie`. Older `/getting-started`
links redirect to the current guides in Help Center.
Private destinations still use the production router’s authentication, terms and
setup checks. No additional private route is made public.

`?view=returning` offers My films, My people and A little fun. These explain useful
return occasions and link to the relevant topic. They do not claim a friend has
responded, a title has become available, an episode has aired, a plan exists, or a
reward was earned. There is no pretend account-activity feed, notification consent
or saved interest preference. Existing Home feeds remain the real activity source.

The existing one-time guest save confirmation now offers **See where to watch**.
Saving succeeds before this optional explanation. The existing device explanation
flag, Keep browsing and View watchlist behaviours are retained; later saves use
the existing lightweight feedback. No additional modal is stacked over the save.

Search accepts a validated `mode` query (`all`, `movies`, `shows`, `people`,
`companies`, `collections`). Consuming `focus=1` replaces that route while keeping
its mode and navigation stack. Re-entering a retained Search tab applies the
explicit requested mode even if the viewer changed the filter previously.

## Ownership and fixtures

`lib/features/discovery/` owns the catalogue, first visit, hub, return occasions,
choice sheet and local examples. It owns no API, account cache or background job.
Existing guest story examples supply the bordered fictional people, shared watch,
provider, TV and community treatments. Other examples use bundled Alien,
Interstellar, The Dark Knight and Jurassic Park posters, plus existing Pip art.
All illustrative activity, availability, scores and entitlements are labelled.
The first-open slide artwork lives in `first_open_examples.dart`; its state is
local and its poster assets are bundled (see [artwork sources](welcome-artwork.md)).
`first_open_previews.dart` provides Flutter Widget Previewer entries for all four
benefits, including larger-text picker and personal-taste examples. The rest of Explore retains its existing
example artwork and feature coverage.
Examples mutate only widget-local preview state and never save a watch, review,
vote, message, service, unlocked look or notification choice.

No database seed is needed for these offline examples. The rerunnable test
fixture in `test/features/discovery/support/discovery_fixture.dart` uses the real
router and search UI, fictional/in-memory preferences and a GET-only MockClient.
It never creates a Firebase identity or accesses production data. Native tests use
the same fixture on a dedicated simulator. Real provider setup still opens the
existing account-bound selector and requires an explicit save there.

## Focused checks

```sh
flutter test test/features/discovery test/features/guest/why_flixie_test.dart \
  test/features/guest/guest_router_test.dart test/features/guides/how_to_guides_test.dart \
  test/search_screen_requests_test.dart test/search_screen_updates_test.dart \
  test/navigation_structure_test.dart test/settings_country_test.dart \
  test/features/return_reminders test/analytics_controller_test.dart \
  test/features/guest/first_open_test.dart \
  test/app/router/watch_invite_startup_test.dart \
  test/core/analytics/acquisition_attribution_test.dart
scripts/test-patrol.sh -d DEDICATED_DEVICE --target patrol_test/discovery_test.dart
```

Widget coverage includes all topics at small phone/large phone/landscape/tablet
sizes, doubled text, optional sheet navigation, isolated previews, preserved guest
intent, show-filtered search on first/repeated entry and return navigation, and the
real one-time post-save hint. The native journeys cover four first-open slides →
guest browsing, and goal choices → real TV search → More ways → arcade explanation
→ TV example, rejecting API writes.
Native captures are written to the test app’s temporary `flixie-discovery-proof`
folder for all four benefits, goal choices, return occasions and TV. They contain
fictional data only.

Optional reminders are separate from these slides and examples. The saved,
account-bound **Occasional check-ins** preference is off by default in Settings;
it does not request phone permission automatically. See
`../FlixieBE/docs/return-reminders.md` for ranking, budgets and rollout dependencies.
This work does not measure retention uplift. Validate useful first/return actions
with newcomers using the existing activation/retention study. No deployment or
mobile release is implied.

## Verification on 4 November 2026

All 99 focused checks in the expanded command above pass. This includes one-time
entry, restored members/sign-out, direct links/invites, authentication Back,
explicit reminder opt-in/retry/account switches and deferred analytics consent.
The iOS-specific regression
reproduced a query-only navigation problem in the existing InstantSwipePage
behaviour. Explore now supplies a query-aware page identity, preserving each
push's identity; other routes use their existing keys. The new regression checks
the actual Explore → Reasons to return → TV sequence with iOS pages.

Native journeys: 2 passed, 0 skipped on Flixie Profile Patrol / iOS 27.0;
`build/ios_results_1793794670100.xcresult`. Retrieved native captures are in
`output/discovery/` (benefit-1 through benefit-4, first-visit, reasons-to-return,
tv-example). These were checked for readable hierarchy, full portrait artwork,
first/final account choices, full four-goal access and the interactive episode
outcome. The final diary benefit wording specifies private notes, since watches
may appear in shared activity. Tablet/landscape/doubled-text coverage is widget-based; Android and
physical-device visuals were not checked. Targeted Dart MCP analysis and diff
whitespace checks pass. No IDE development app was connected for hot reload;
native verification rebuilt and installed the implementation on the dedicated
simulator. No full regression suite or release was run.

### Little stories implementation verification

The approved visual redesign passes 59 focused checks across the introduction,
guest welcome/auth Back, discovery hub/router and analytics consent. The new
regressions cover retained local picker/watchlist choices, immediate primary
signup on every slide and the existing small-phone/tablet/landscape/doubled-text
matrix. Both updated native journeys pass, with zero skips, on Flixie Profile
Patrol / iOS 27.0 (`build/ios_results_1793803823158.xcresult`). Intro interactions
make no API requests; the subsequent discovery journey remains GET-only.

Visual review used five actual Flutter widget renders with the real bundled
fonts and icons: four benefits and the TV watchlist state, saved under
`output/discovery/little-stories/flutter-*.png`. These are widget renders rather
than OS screenshots; temporary simulator captures were unavailable after the
runner completed. Targeted static analysis and formatting pass. No development
app was connected for hot reload; the dedicated native run rebuilt the new code.
No full regression suite, backend deployment or store upload was performed.

4 November release verification: build **2.0.8 (151)** is accepted by Apple
(`VALID`) and available to internal TestFlight testers (`IN_BETA_TESTING`), build
ID `43ba0609-fae5-4696-8d4b-a9b742804519`. Includes the reproduced cold-start fix;
public App Store remains 2.0.7. Evidence: `build/releases/ios/2.0.8-151/`.

4 November follow-up release: **2.0.8 (152)** is `VALID` and
`IN_BETA_TESTING`, Apple build ID `3c71e514-4764-4c76-94ea-d71ef005aa80`. It
inherits the exact 151 first-open fix and changes only the shared Trending limit
to twelve. 87 focused checks and changed-file analysis pass. To reproduce a
fresh download after build 150 may have prematurely saved the seen flag: sign
out, use iOS Settings > General > iPhone Storage > Flixie > Delete App, reinstall
152 through TestFlight and open normally. Expected: Little stories first, then
Home/analytics consent after Keep exploring. Public App Store remains 2.0.7.


### Explicit taste actions and regional wording — 4 November 2026

Approved smarter-picks refinement implemented with Rate 8/10, Recommend and
Favourite actions in the local Aftersun example. The two-paragraph explanation
matches the approved mockup. Added 16px gaps above/below the example-action hint
and full-sentence UK/US resources via existing locale resolution. The wizard
changes pass 48 focused intro/discovery/locale checks, including a mounted
GB → US → GB transition with retained selections, responsive reflow and no
account activity writes. Seven changed/generated/test Dart files have no analysis
errors. Four native journeys pass with zero skips: GB normal, GB enlarged,
US normal and optional discovery. Result `build/ios_results_1793826531515.xcresult`;
final captures and scoped source evidence: `output/discovery/smarter-actions/`.
Normal UK/US and enlarged selected captures were reviewed. No connected IDE app
was available for hot reload; native verification rebuilt the final implementation.
No new TestFlight/backend deployment or analytics instrumentation was performed.
