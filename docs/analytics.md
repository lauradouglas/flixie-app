# Flixie analytics

## Unified Watch Plans — local implementation, 27 December 2026

Flutter and web use the existing consent gate for `watch_plan_created`,
`watch_plan_accepted`, `watch_plan_voted`, `watch_plan_scheduled`,
`watch_plan_logged`, `watch_plan_completed` and `watch_plan_repeated`.
Creation and repeat are recorded only on a saved draft. Agreement alone does
not count as organiser confirmation. A first personal log can finish the plan.
A completion here measures the client seeing the last log complete the plan.
It does not cover all possible completion paths, such as a final missed response.

`watch_plan_invite_preview` means opening the share preview on native or
loading a valid invitation in a browser. It cannot establish delivery.
Native dimensions are source, plan type and a size bucket (one, two, small for
3–5, large for 6–21). Web uses the existing page and campaign categories.
The unified calls omit title, plan and person identifiers, URLs, invitation
tokens, ratings, venue and free text. No new user tracking or database joins.
These are opted-in counts of actions, not a linked cross-person funnel.

## Catalogue views by platform — 21 December 2026

The catalogue dashboard
compares opted-in detail opens on the website, iOS (including iPadOS) and Android.
It counts opens, not unique viewers or completed watches. The website sends
`website_page_viewed`. Native apps reuse `content_opened` and `person_opened`.
Older app versions contribute to the platform totals through the SDK operating
system. Views without IDs cannot appear in item rankings. Missing sign-in status
stays unknown.

In builds with v3 consent, the detail screens snapshot the sign-in state at
navigation. Only PostHog receives the following additional event properties.

| Detail | Event | Public catalogue properties |
| --- | --- | --- |
| Movie | `content_opened` | `movie_id`, `movie_title` |
| Show | `content_opened` | `show_id`, `show_title` |
| Person | `person_opened` | `person_id`, `person_name` |

Each includes `content_type`, `app_platform` (`ios` or `android`), a fixed
`$screen_name` and, when available, boolean `is_authenticated`. The ID must be
positive and fit a signed 32-bit integer. Names come from the matching public
detail response. Failed loads and early exits can send just the ID without
a label. Rebuilds, retries and additional sections never repeat a view.
Withdrawal cancels pending events, even if the user later opts back in.
No new API request, analytics event type, account identity or profile is needed.

## Native signup platforms

The app sends `signupPlatform` in the authenticated signup request. Optional
analytics use `signup_platform` only after consent. Both use
`core/auth/signup_platform.dart` to distinguish iOS, Android, web and unknown
platforms. The choice of sign-in provider does not change the platform.
Historical native analytics used `app`. Events dropped while consent was
unknown or declined are never replayed.

## App versus web sign-ups — 6 December 2026

Owner requested the sign-up source and explicitly selected **Analytics only**.
The existing consent-gated sign-up viewed, started and completed events now carry
`signup_platform`: `app` for the native app, `web` for the website. The central
dispatchers derive the value, ignoring caller overrides. No account identifiers,
form fields, account metadata or new analytics identity are added. Existing
successful-completion triggers, failure handling and deduplication are retained.
Unknown/declined consent suppresses collection; later acceptance does not replay
earlier sign-ups. The app dispatches through the existing Firebase and PostHog
backends; no new GA4 custom dimension was configured.

Saved and verified the favourite PostHog insight **Flixie — Sign-ups: App vs Web**
(`8005001` / `ce7nhuSH`):
https://eu.posthog.com/project/311417/insights/ce7nhuSH .
It compares `signup_completed` and `website_signup_completed` event totals over
30 days with internal/test filtering enabled. Distinct existing completion event
names include older app builds without requiring historical property backfill.
These are consented event totals, not all registered accounts or verified unique
people. No website completion event has been observed as of 6 December; an empty
Web result does not establish zero website registrations. No dashboard delivery,
subscription, Slack destination or internal exclusion was changed. The connection
cannot check governed metrics because `data_catalog:read` is unavailable; this
new report is an explicitly documented event comparison.

The report is saved live. The new parameter is implemented and tested locally;
website deployment and a new native app release remain pending. No backend or
database deployment is required. Isolated fake analytics backends cover the new
labels and OAuth attribution without production events or account fixtures.

## Download reporting and first-open Slack alerts — 9 November 2026

Owner requested first-open alerts and daily store-download totals, then selected
plain totals (no AI summary), requested a dedicated downloads channel, and chose
Apple first. Created private Slack `downloads` (`C0CGA7P4ZT3`), retaining the
existing `analytics` channel and milestone destination. PostHog bot membership
and the first actual analytics message were independently read back:
https://flixieworkspace.slack.com/archives/C0CGA7P4ZT3/p1794257832690819 .

### Apple daily report — enabled

The existing AppStoreConnect source now has 528 download report rows and a
successful daily sync (latest checked sync: 9 November at 01:37 UTC). Saved
insight `7232863` / `S9IXeDbL`, **Flixie Apple downloads — latest daily totals**,
shows the latest seven available report dates, first-time downloads, redownloads
and processing dates:
https://eu.posthog.com/project/311417/insights/S9IXeDbL .

The query selects the maximum processing date for each report day before summing
its dimensional rows. Raw source inspection confirmed overlapping report
revisions; counting all rows would duplicate totals. Updates and restores are
excluded, and first-time downloads remain separate from redownloads. Missing
report days are not manufactured as zeroes. A category with no rows within an
available report day shows zero reported downloads. Apple store aggregates do
not depend on optional in-app analytics consent or establish person-level
signup conversion. The saved SQL follows its date picker, with a 30-day default;
the standalone verification query is `scripts/analytics/apple_download_totals.sql`.

Subscription `65481`, **Flixie Apple downloads — daily**, is enabled for
`C0CGA7P4ZT3|downloads` through integration `91025`, daily at **09:00
Europe/London**. Saved readback confirms next delivery **10 November 2026 at
09:00 UTC**, `summary_enabled: false`, and no immediate subscription test.
It runs in PostHog without depending on the owner's Mac. The first ordinary
analytics message was posted and verified; the scheduled subscription's first
delivery is still future and is not claimed as delivered.

Verified report dates 1–7 November: **17 first-time downloads, 1 redownload**.
Latest available day, 7 November (processed 8 November): zero reported
first-time downloads and redownloads. Report/processing dates remain visible
because store figures lag the current date.

### First opens — destination enabled, app release pending

New destination `01a1c216-e854-0000-f764-fc33557a63f7`, **Flixie first opens**,
routes only `app_first_open` to `downloads`, with the existing internal/test and
confirmed-founder exclusions enabled. Created disabled, successfully invoked
with mocked external calls, then enabled and independently read back. No
synthetic app event or real first-open test notification was ingested/sent.

The new event carries no custom properties. `FirstOpenAnalyticsStore` records a
local eligibility marker at the start of bootstrap, before other preference
writes. Any pre-existing app preference marks an upgraded installation as
ineligible. A fresh pending installation waits for explicit consent, survives
an undecided restart, and claims its marker before dispatch. Decline discards
eligibility so later settings opt-in cannot replay it. Repeated opt-in and app
restarts do not repeat the event. Storage failures fail closed. Dispatch is
best-effort and favours at-most-once alerts; a provider failure after the claim
can lose an alert. Restored preferences can suppress it; a reinstall/storage
reset can become another installation, so these are not unique people.

Bootstrap enables this marker only in release-mode native iOS/Android outside
Firebase emulators; debug/profile/web runs do not produce it. Existing automatic
lifecycle collection remains disabled. Signup is not required. New runtime
instrumentation needs the next app release; no binary was built or deployed by
this setup. The destination is ready, but current released clients do not emit
the new event.

Verification: 54 focused Flutter cases passed across the new ten-case first-open
suite, PostHog backend, analytics controller and acquisition attribution tests.
Targeted Dart CLI analysis found no issues. Dart MCP analysis had no configured
roots, so the equivalent scoped CLI analysis was used. DTD discovery/connection
found no running apps, so no hot restart was available for this bootstrap change.
Fixtures are isolated preferences and fake analytics backends; no DB seed or
real account activity was required. No full regression or golden update.

### Google — deferred by the Apple-first choice

The existing service account can now read the Play overview install exports:
direct November retrieval returned HTTP 200. A local read-only verification also
combined October/November overview reports without dimensional double counting;
latest Google report day was 5 November. No permission changes were needed.
GoogleCloudStorage imports still require a separate HMAC setup, and the current
GooglePlayConsole connector covers vitals rather than acquisitions. No Google
warehouse source, recurring import, Codex automation or Slack schedule was
created. The new daily report is explicitly Apple-only.

## Pick destination and outcome events — 7 November 2026

The retained `/pick-for-us` branch now records screen name `Pick`, replacing its
generic Flixie fallback. `picker_opened` records visibility entry, including a
return to the retained tab, without recording retaps or rebuilding as new opens.
It carries no additional dimensions. `picker_results_returned` records a successful completed
picker response with `company` (solo/friend/group), `venue` (streaming/cinema)
and bounded `result_count` (0–3 fresh films after session exclusions). It is a returned-response event, not an
impression: a request can finish while another tab is visible. Failed/stale
requests do not emit it. `picker_choice_made` records `company`, `venue` and
`choice_action`: `view_film` for an explicit detail open, or `plan_created` only
after the plan composer reports successful creation. Opening/cancelling the
composer does not claim a created plan. These events use the existing consent,
allowlist, anonymous-installation and no-replay policy, with no catalogue IDs,
participant identities, provider selections or mood/preferences collected.

Detail opens from the picker carry `source=pick`; existing subsequent save/log
events can retain that source. This supports aggregate outcome reporting, not
proof that opening a film led to watching or enjoying it. Shared-plan logging
retains its established plan attribution. No dashboard, PostHog configuration,
owner exclusion or delivery schedule is changed by this implementation.

## Founder exclusion — verified 3 November 2026

Owner explicitly requested that her activity not count. She confirmed iPhone 16
Pro and completed a live Search → Profile → Search challenge. A narrowly scoped
lookup matched one anonymous installation; its exact distinct ID is stored only
in PostHog project 311417's internal/test filter, not as an account/person profile
or a device-model exclusion. The existing cohort exclusion remains in place.
The added HogQL keep-condition is `distinct_id != '<confirmed owner ID>'`.
Retrieve the actual value from project settings for authorised reporting; do not
guess owner identity from engagement, geography or phone model.

Enabled `test_account_filters_default_checked` and `filterTestAccounts` on all
15 distinct saved insights used by weekly dashboard 1036187 and product dashboard
1035487 (eight shared insights). Complete-query readback confirmed only that flag
changed; series, dates, presentation and dashboard membership were retained.
Existing weekly subscription uses these saved insights; no message/test delivery
or schedule change was made. Other reports that explicitly disable filtering,
raw event inspection and standalone SQL do not automatically become owner-free.
Explicitly apply the same exact-ID keep-condition to custom SQL.

Verification for complete days 19 October–2 November: 514 owner screen events
are zero with internal filtering enabled; 1,175 other screen events across 90
tracked identities remain. Recomputed mature signup/action baseline is 19/29
within 24 hours, useful days 1–7 return 2/15, and exact Day-7 screen return 2/15.
These remain consented anonymous-installation measures, not verified accounts.
Historical audit figures without exclusion are superseded by this correction.

This is reversible reporting exclusion, not event deletion or an ingestion block.
It covers historical and future events using the confirmed installation ID.
Reinstallation/storage reset, another phone, and website browsers can have other
IDs and require separate verification. Do not blanket-exclude TestFlight users,
all iPhone 16 Pros, or enable person profiles to solve this.

Automatic approval review initially rejected a broad recent-ID lookup because it
could expose unrelated users' identifiers. The successful alternative first
verified an aggregate-only, model/time-bounded challenge and then retrieved only
its single matching installation ID. No unrelated person IDs were returned.

`AnalyticsController` is the single entry point for product analytics. Feature
code must not call `FirebaseAnalytics` directly. Event names are
`lowercase_snake_case`, describe a completed product action, and are emitted
only after the corresponding mutation succeeds.

Analytics respects the existing explicit consent choice. Failures are swallowed
so analytics can never interrupt the product. Debug builds print concise
`[Analytics]` lines.

## Privacy and parameters

Never send account names, usernames, email addresses, referral codes, user IDs,
group names, message/review text, participant IDs or Watch Plan IDs. The generic
dispatcher strips catalogue IDs and labels, including parent IDs. Only the
v3 native PostHog detail events above can add the current public item. Firebase
continues to get the shared parameters only. Unknown sources become `unknown`.

Canonical content types are `movie` and `show`. Detail-open sources are defined
once by `DetailSource`: `search`, `trending`, `just_for_you`,
`friends_watching`, `friend_activity`, `watchlist`, `watch_history`, `list`,
`group`, `watch_plan`, `person_credits`, `shared_link`, `notification`, and
`unknown`. Other events retain their existing controlled sources where needed.

## Event contract

| Event | Successful trigger | Parameters |
|---|---|---|
| `campaign_link_opened` | Consented tagged app arrival | controlled UTM labels |
| `signup_viewed` | Consented signup form appears | signup entry/action, optional UTM labels |
| `signup_started` | Signup submission begins | signup entry/action, optional UTM labels |
| `signup_completed` | Account creation succeeds | signup entry/action, optional UTM labels |
| `taste_signal_added` | Onboarding taste choice is added | `signal_type` |
| `taste_profile_completed` | Taste onboarding succeeds | `signal_count` |
| `content_opened` | Movie/show detail data opens | `content_type`, optional `genre`, `source` |
| `person_opened` | Person detail data opens | `source`, optional `parent_content_type` |
| `watchlist_added` | Watchlist add succeeds | `content_type`, `source` |
| `watch_logged` | A new watch entry succeeds | `content_type`, `source`, optional watch-plan attribution |
| `rating_added` | Rating save succeeds | `content_type`, `source`, optional recommendation attribution |
| `review_created` | Review creation succeeds | `content_type`, `source` |
| `recommendation_given` | An explicit recommendation decision is successfully saved | `content_type`, `source`, `recommendation_choice`, optional recommendation attribution |
| `recommendation_impression` | A recommendation card is actually presented | recommendation attribution fields below |
| `recommendation_opened` | Presented recommendation opens | same recommendation parameters |
| `recommendation_saved` | Presented recommendation is saved | same recommendation parameters |
| `recommendation_watched` | A watch is logged from a recommendation | same recommendation parameters |
| `friend_invite_sent` | Referral/friend invite share starts | `invite_method`, `source` |
| `friend_invite_opened` | Referral link reaches signup | `invite_method`, `source` |
| `friend_invite_converted` | Referred user qualifies | `invite_method`, `source` |
| `friend_connected` | Friendship succeeds | `source` |
| `group_created` | Group creation succeeds | `group_type`, `source` |
| `group_joined` | Group invite acceptance succeeds | `group_type`, `source` |
| `group_message_sent` | Group message send succeeds | `group_type`, `source` |
| `watch_plan_created` | Watch request creation succeeds | watch-plan dimensions below |
| `watch_plan_accepted` | A participant successfully accepts | watch-plan dimensions below |
| `watch_plan_scheduled` | A date is successfully agreed/saved | watch-plan dimensions below |
| `watch_plan_completed` | The backend transitions the whole plan to completed | watch-plan dimensions below |
| `share_created` | Generated share image reaches platform sheet | `share_type`, optional media fields, `source` |
| `shared_link_opened` | An attributed shared link opens | `share_type`, optional media fields, `source` |
| `shared_link_signup` | Signup from an attributed link succeeds | `share_type`, `source` |

Recommendation impressions are deduplicated by source, algorithm, version,
content and position. Detail opens and consecutive screen views are also guarded
against rebuild duplicates. The Recommendations area is part of Home, so it is
measured as a recommendation funnel rather than a fake navigation screen.

## Personalised recommendation funnel

The funnel is `recommendation_impression` → `recommendation_opened` →
`recommendation_saved` → `recommendation_watched` → `rating_added`. Every
recommendation event uses the same fields:

- `content_type`
- `recommendation_source` (`just_for_you`)
- `position`
- `recommendation_algorithm`
- `recommendation_version`
- optional `recommendation_reason`
- optional `predicted_score`

The current primary algorithm is `weighted_taste_profile`, version `v1`. That
name reflects the backend's weighted taste-profile scorer. Legacy responses are
identified as `legacy_tmdb_similarity` or `popular_fallback`; all current
implementations use the centrally defined baseline version `v1`.

`recommendation_reason` comes only from backend machine-readable `sourceTypes`:
`taste_profile`, `rewatch`, `popular_exploration`, `legacy_tmdb_similarity`, or
`popular_fallback`. Human-facing explanation strings are never sent to
Firebase. `predicted_score` uses the backend's existing recommendation `score`
and is omitted when the backend does not provide one.

Attribution is carried in the movie-detail route, so watchlist, watch and rating
actions during that detail journey retain the original recommendation context.
Quick watch/rating actions directly on Just For You retain it as well. It is not
persisted across sessions: reopening a saved movie later from Watchlist is a
Watchlist journey because the current API/schema does not store recommendation
provenance with the saved item.

## Watch-plan funnel

The funnel is `watch_plan_created` → `watch_plan_accepted` →
`watch_plan_scheduled` → `watch_plan_completed` → `watch_logged`.
Watch-plan events include `content_type`,
`plan_type`, `participant_count`, and `source` whenever the successful API
response provides them. The opaque plan UUID is safe for funnel correlation;
participant user IDs are never sent.

- `plan_type` is `friend` for a direct one-to-one request and `group` for a
  group/conversation request.
- `participant_count` is the total intended audience including the creator.
  Direct plans therefore have 2 participants. Group plans use the creator plus
  every invitee response row, including people who have not responded yet.
- `source` describes the action surface. Creation normally uses
  `movie_detail` (or `recommendations` for the movie-match shortcut), direct
  notification actions use `notification`, and lifecycle actions use
  `watch_plan` or `group`.

Acceptance, scheduling, and completion events are emitted only from successful
mutations, never while loading existing state. Completion is emitted only when
the returned request changes to the completed state. A final `watch_logged`
with `source = watch_plan` is emitted only when the optional follow-up actually
creates a movie watch entry; merely confirming a plan as watched is not treated
as a library watch entry.

## Friend-invite acquisition funnel

The consented-user funnel is `friend_invite_sent` → `friend_invite_opened` →
`shared_link_signup` / `friend_invite_converted` → `friend_connected`.

- `friend_invite_sent` means the native share sheet was opened for an invite.
  `invite_method` is `referral_link`; `source` identifies settings, social, or
  the movie share journey.
- `friend_invite_opened` and `shared_link_opened` mean the installed app
  received `https://www.flixie.co.uk/invite?code=...`. Router-level
  deduplication prevents repeated redirects from logging duplicate opens.
- `shared_link_signup` means signup completed with a validated referral code.
- `friend_invite_converted` means that signup was associated with the referral.
- `friend_connected` is separate: the backend transaction successfully created
  or found the inviter/invitee friendship.

The referral code is an opaque random backend identifier. It is carried in the
link and signup request but is deliberately not sent to Firebase Analytics.
Before signup completes it is stored in SharedPreferences so a cold-start
redirect or ordinary app restart can restore the signup route. It is cleared
after successful referred signup and whenever an existing account becomes
authenticated, preventing attribution from leaking into a later account.

The backend validates that the referral code belongs to a real user and creates
the friendship in the same database transaction as the new profile. Existing
friendships are checked first, so retries do not create duplicates. Current
referral codes are reusable inviter codes rather than individual expiring
invites; consequently Flixie cannot distinguish two separate shares made by
the same inviter or report invite expiry/replay.

Installed-app universal/app links are configured in the iOS entitlement and
Android manifest. Deferred deep linking is not currently implemented. If the
app is absent, the website must preserve the code through App Store/Play Store
installation using a supported deferred-link provider or an Android Install
Referrer plus an equivalent iOS attribution solution. No such client SDK or
install-referrer handling exists in this repository, so invite → install
attribution must not be reported as complete. The deployed website must also
serve valid `apple-app-site-association` and `.well-known/assetlinks.json`
files; those deployment assets are not present in this repository.

Live verification on 11 August 2026 found that both
`/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json`
return the website HTML shell with `content-type: text/html`, not association
JSON. Universal Links and verified Android App Links therefore cannot be
considered configured in production yet. The website deployment must serve the
real files directly, without an SPA fallback or redirect. The AASA file needs
the production Apple Team ID/bundle ID and `/invite*` path; `assetlinks.json`
needs package `com.flixie.app` and every production Play signing SHA-256
certificate fingerprint.

Because analytics collection requires explicit consent, an invite open that
launches the first-run consent prompt is held only in memory and emitted if the
user accepts. It is discarded if they decline. Firebase reports therefore
represent the consented subset, while the backend referral relationship remains
the source of truth for acquired accounts and friendships.

Detail attribution is carried explicitly in the route query and parsed by
GoRouter. Missing or unrecognised values resolve to `unknown`; the app never
infers attribution from global previous-route state. Person links from movie or
show credits additionally carry the parent catalogue ID and type in the route.
Only the parent type is eligible for analytics.

## Screens

The GoRouter observer centrally records meaningful names such as Home, Search,
Watchlist, Social, Friends Activity, Group Detail, Profile, Notifications,
Lists, Watch History, Movie Detail, Show Detail, and Person Detail.

## Firebase setup

In Firebase Analytics, register useful event-scoped custom dimensions such as
`content_type`, `source`, `recommendation_source`, `recommendation_algorithm`,
`recommendation_version`, `recommendation_reason`, `invite_method`,
`group_type`, `plan_type`, `share_type`, and `parent_content_type`. Register
`position`, `participant_count`, and `signal_count` as custom metrics only if reports need them. Do not register
free-text titles as custom dimensions.

To validate Android DebugView:

```sh
adb shell setprop debug.firebase.analytics.app com.flixie.app
flutter run
# Disable afterwards:
adb shell setprop debug.firebase.analytics.app .none.
```

For iOS, open `ios/Runner.xcworkspace` in Xcode and add
`-FIRAnalyticsDebugEnabled` under Scheme > Run > Arguments Passed On Launch,
then run the app. Replace it with `-FIRAnalyticsDebugDisabled` afterwards.
Events may take a short time to appear in Firebase DebugView; the local
`[Analytics]` debug lines confirm the app-side contract immediately.

Privacy hardening (17 September 2026): the event dispatcher strips `watch_plan_id`, `content_id`, `parent_content_id`, and `person_id` from every event. Callers may keep those values for local app logic; they are not sent to Firebase. Historical events are unaffected by this code change and must be considered when updating published privacy disclosures.

## PostHog configuration and Slack

Firebase and PostHog share the base event contract. PostHog alone receives
the optional catalogue details described above. PostHog is a
no-op without a project token. Release builds default to the configured EU project
311417 public ingestion token; debug/profile builds require an explicit token so
local testing does not pollute product metrics. Pass an empty
`--dart-define=POSTHOG_PROJECT_TOKEN=` to disable PostHog in a release build. Native mobile setup is configured manually after
consent; do not add a native token or automatic screen observers. Flutter web
PostHog setup is not included (it requires a separately configured JS SDK).

Build/run with your project's public ingestion token (never a personal API key):

```sh
flutter run --dart-define=POSTHOG_PROJECT_TOKEN=phc_YOUR_PROJECT_TOKEN --dart-define=POSTHOG_HOST=https://eu.i.posthog.com
```

Use `https://us.i.posthog.com` for a US project. A new native build is necessary
after adding the plugin; hot reload cannot install native dependencies or change
compile-time defines. Test in a separate development PostHog project: decline and
check no events, allow then complete a signup/watchlist action, inspect the live
events, withdraw consent in Settings and verify later actions emit nothing.
No database fixtures are needed: use existing fictional local test accounts.

Requested Slack setup (pending project/channel connection):

- Create a Flixie dashboard with daily signup completions, taste-profile
  completions, watchlist additions, watches logged, ratings and completed watch
  plans. Add a daily Slack subscription; agree its delivery time with the owner.
- Create a Slack destination filtered to `signup_completed`,
  `taste_profile_completed` and `watch_plan_completed`. Suggested message:
  `Flixie: {event.event} completed`. Include no account or content identifiers.
- Authorize PostHog's Slack app and invite it to the chosen channel. Test with
  fictional local activity and confirm delivery. Keep webhook/bot credentials
  in PostHog, never in the mobile app.

References: [Flutter SDK](https://posthog.com/docs/libraries/flutter),
[Slack event destination](https://posthog.com/docs/cdp/destinations/slack),
[dashboard subscriptions](https://posthog.com/docs/product-analytics/subscriptions).


### Connected setup status — 19 October 2026

- Connected EU project: `311417` (currently named Default project), with approved
  timezone **Europe/London**.
- Dashboard: [Flixie product analytics](https://eu.posthog.com/project/311417/dashboard/1035487).
- Daily report insight: [Flixie daily activity summary](https://eu.posthog.com/project/311417/insights/v5IupSUU), six consented event totals over the last day.
- Existing private Slack channel: `analytics` (`C0CB4GVB35W`).
- Owner selected daily delivery at **09:00 Europe/London**, with a test delivery
  and an AI-written summary (AI credits approved).
- PostHog-to-Slack integration `91025` is connected. PostHog was added to the
  private analytics channel with explicit owner approval.
- No app events have arrived yet. Saved queries follow the app's documented
  event contract; live ingestion and native delivery remain unverified.
- Daily insight subscription `53375` is enabled with an AI summary. Next delivery
  verified as **20 October 2026 at 09:00 Europe/London** (`08:00Z`).
- Test delivery `01a15379-ca7f-7f7e-b6bb-56b2255f13db` completed; report and AI
  summary were verified in Slack:
  [test report](https://flixieworkspace.slack.com/archives/C0CB4GVB35W/p1792401868796669).
- Key-event destination `01a1537a-52f2-0000-2776-f694422af070` is enabled for
  `signup_completed`, `taste_profile_completed`, `watch_plan_completed`. Its exact
  message configuration passed a simulated invocation before enabling. No fake
  product events were ingested or posted as real milestones. The default person
  name/link template is replaced with an event-name-only message.
- Live app ingestion remains unverified: no updated release has been deployed.
  The native simulator build verifies compilation, not event receipt.

Native verification: arm64 iOS simulator build succeeded on 19 October 2026 via
Xcode after Flutter's generic simulator command hit a multi-architecture parsing
failure. No app was deployed, installed or relaunched. Focused analytics tests:
23 passed; targeted Dart analysis clean.


### Release distribution — 19 October 2026

Analytics-enabled 2.0.5 (128) was built and submitted to Apple and Google Play
production. Both signed artifacts contain the expected EU project token and
native automatic initialization remains disabled. Apple is WAITING_FOR_REVIEW
with automatic release after approval; Google production submission was accepted.
Public availability is not yet verified. Internal TestFlight build 128 is
IN_BETA_TESTING and can generate real events after the tester allows analytics.
The external privacy disclosure was updated and independently verified live before
store submission. See `docs/fastlane.md` and the retained per-store release records.


### Feature usage and product benefit — 19 October 2026

Owner requested search/movie/show usage, most-clicked controls and most-used
functionality, with emphasis on actionable product benefit. The existing PostHog
dashboard now has verified seven-day charts for screen visits, movie/show opens,
discovery source, and completed watchlist saves/watches/ratings/favourites.
Real app ingestion is verified (initial sample: 5 movie opens, 2 show opens,
2 saves, 2 ratings, 1 watch); too small to infer feature popularity. Prior setup
notes saying no events have arrived are superseded by this check.

New local app instrumentation, pending a release after build 128:

- `search_completed`: successful current first-page search responses only;
  `search_mode`, bounded `result_count`, `has_results` (0/1). Includes debounced
  searches, resubmissions, mode changes and refreshes, not every keystroke.
  Stale responses, failures and pagination do not count as completed searches.
- `search_result_opened`: movie/show/person result tap or collection/studio
  selection, with mode, result type and one-based result position. Collection
  opens count after guest access succeeds. No query, title, catalogue ID or
  account identifier is sent. Studio selection means switching the search,
  rather than opening a studio detail page.
- `detail_action_tapped`: enabled movie/show action-row buttons (watchlist,
  favourite, list, plan, share, show rating) and movie activity rate/log-watch
  controls. This measures intent, separate from successful mutation events.
- `detail_tab_selected`: explicit change to overview, reviews, activity,
  details or episodes; tapping the already-selected tab does not count.

Three prepared dashboard charts for search results, detail actions and detail
tabs clearly state that they require the next build. Existing 09:00 Slack
subscription still sends its original six-metric daily summary; no extra
scheduled Slack messages were created by this change.

Consent gating and privacy allowlists remain in force; no replay/coordinate
heatmaps or automatic input capture enabled. Screen visits are not unique
accounts. Content IDs remain stripped, so an anonymous-installation journey
cannot establish conversion for the same film/show. Existing data cannot
backfill missing search/tap events. No new local database fixtures required:
controller tests use fictional Alien search results and in-memory services.


**Release follow-up — 19 October 2026:** Extra feature analytics shipped in signed
2.0.5 (129) artifacts and submitted to both stores at the owner's request.
Apple129 VALID and internally available in TestFlight; public submission is
WAITING_FOR_REVIEW with release after approval. Google production129 submitted
with UK/US changelogs, independently verified. Public rollout remains pending
verification; no claim of new-event ingestion yet. Hourly monitor updated to129
and will notify here/#analytics per existing authorization. See docs/fastlane.md.


### Weekly Slack report — 19 October 2026

Owner requested adding search activity/most-used features to the summary, then
changed cadence to weekly. Active subscription53397 sends the weekly dashboard
1036187 to private #analytics (C0CB4GVB35W), Monday09:00 Europe/London, first
26October2026 09:00Z. Seven-day dashboard filter applies to all eight exported
insights: activity outcomes, screens, movie/show interest, successful actions,
discovery sources, search/empty results, detail buttons and tabs. AI summary
retained as previously approved, with guidance on consent, sample size, taps vs
completed actions, build129 coverage and evidence-based product improvements.
Consumes PostHog AI credits as before. Daily subscription53375 is paused and its
AI summary disabled; its history remains. No immediate test report was requested
or sent. All eight dashboard queries verified; new search/tap charts currently
empty pending rollout/usage. Key-event destination and store-live notifications
remain separate from this weekly reporting change.


### Search-result/iOS diagnostic — 19 October 2026

No production search_result_opened or search-origin content_opened events observed
in fresh24-hour queries; only two search responses received (one empty).
PostHog has no active ingestion warnings. No runtime tracking defect reproduced:
added actual Search screen movie/show/person tap regression in the existing
Patrol journey harness; verifies navigation, type/mode/position payloads and
withdrawal blocking events while retaining navigation. Focused journey/analytics
suite31 tests passed; diagnostic code analysis clean.

Native iOS SDK verification passed on a newly created disposable simulator via
`tool/verify_ios_analytics.dart`: real platform plugin sends screen,
search_completed, search_result_opened and detail_action_tapped after consent,
none before consent or after withdrawal. Receiver is loopback with a fake project
token; no synthetic production events ingested. SDK uses $os_name=iOS in native
payloads; the diagnostic checks that field. Simulator was cleaned up afterwards.
Production source/plugin registration and signed129 configuration were checked;
no production code changes or release needed by this diagnostic.

**Remaining verification:** Fresh production query including both $os and
$os_name still contains Android traffic only. Physical iPhone unavailable to
local tooling. Requested owner update/opt-in/search/result tap on iPhone to verify
actual production receipt. Prior acceptance of Firebase-only consent does not
auto-accept the newer PostHog consent. Native loopback success does not establish
production iOS receipt, installed-version correctness or the phone's consent.


### Store downloads alongside signups — requested 23 October 2026

Owner explicitly requested Apple/Google download imports in PostHog311417 and
weekly #analytics subscription53397. No warehouse sources or stored source
credentials existed at preflight. Apple connectorAppStoreConnect supports analytics
download reports but needs an Admin key; existing release configuration is
documented as App Manager. Secure connect URL prepared:
https://eu.posthog.com/project/311417/data-warehouse/connect?kind=AppStoreConnect
Limit app_ids to6779375028. Owner requested help creating the key. Await user
creation/entry through secure PostHog form; never collect private keys in chat.

GooglePlayConsole native source covers quality/vitals, not acquisition. Download
CSV reports require the Play developer reports bucket and report-read access.
GoogleCloudStorage source exists but requires HMAC credentials; no stored ones
found. Google exports may require UTF16 conversion before warehouse ingestion.
Play Console browser currently signed out. Need authenticated console/report
bucket discovery before configuring a verified import. Do not import upgrades or
re-downloads as new downloads; avoid double-counting country/device dimensional
exports and monthly restatements. Apple's connector retains report restatements:
select latest processing date per report date/dimensions before summing.

**Status:** Pending store report authorization. No connector or download chart
created, no fake download events, no change to weekly delivery yet. Signups remain
consent-only activity outcomes, not total server account creation. Final report
must label definitions, freshness/delays and aggregate comparison limitations.


### Download connection progress — 23 October 2026

The new Apple Admin key C837DJ432Q was moved beside the existing release key and validated with read-only Apple API requests: app access and analyticsReportRequests both returned HTTP 200 (no report requests yet). The release key remains unchanged. Automatic approval review blocked passing private-key contents as a PostHog tool argument because of credential logging risk. The secure PostHog connection page is open with Issuer ID, Key ID and App ID populated; the user must enter the private key and save credentials there. No warehouse source has been created yet.

Google Play Console independently exposes the Flixie October install exports in bucket `pubsite_prod_8927337084708858516`, including `stats/installs/installs_com.flixie.app_202610_overview.csv` and the country breakdown. Prefer one export family only to avoid double counting. Programmatic bucket access and recurring ingestion remain to be configured. The weekly subscription has not yet been changed to claim download coverage.


### Secure Apple source created — 23 October 2026

User approved standard secure setup. Created AppStoreConnect source `01a16a36-34e0-0000-bb3b-79f4888e42ca`, prefix `flixie_apple`, restricted by App ID `6779375028`. Metadata tables completed their first sync. Standard setup left analytics tables disabled; enabled `analytics_app_store_downloads` (`01a16a36-3537-0000-c197-83098ff99141`) explicitly with incremental processing_date/date, primary keys app_id/processing_date/_line, seven-day lookback, daily sync. Initial reload accepted and Running; no table/columns yet. Detailed analytics and sales remain disabled. Do not claim downloads ingested until actual rows verified.

Google service account read-only bucket check returned HTTP403 storage.objects.list denied. Console confirms existing app-level permissions only; account-wide “View app information and download bulk reports (read-only)” is unchecked. Requested action-time approval to enable this specific account-wide read permission (includes future apps, excludes financial data); no permission changes made yet. Weekly Slack subscription unchanged pending verified data and charts.


### Latest verified state — 23 October 2026

Apple first download sync completed without error but has no table/rows yet. Read-only Apple API now lists two analytics report requests (previously zero), confirming report generation was requested; no download counts are claimed. Daily polling is enabled.

User explicitly approved the Google account-wide read-only bulk-report permission. Enabled and saved it for the existing flixie-play-upload service account; reopened the permissions screen and verified it remains checked, with financial/admin/edit permissions unchanged at account level. Evidence screenshot: `/private/tmp/flixie-google-report-permission-saved.png`. Both storage.objects.list and direct storage.objects.get still return HTTP403 after save and a subsequent retry; propagation delay is possible, not proven. Google recurring import remains unconfigured; it will also need a secure supported credential/normalization route after access succeeds. The weekly dashboard and Slack subscription have not been changed to imply download data is available. Next: verify Google bucket access, configure ingestion, wait for Apple rows/columns, validate latest-revision deduplication and metric definitions, then add download chart(s) to weekly reporting alongside consented signup counts.


### Recheck and weekly signup summary — 23 October 2026

Apple API independently confirms both ONGOING and ONE_TIME_SNAPSHOT requests have App Downloads Standard report definitions, but both report instance lists are empty. This establishes a report-generation wait, rather than a zero-download count. Triggered another PostHog download-schema reload; do not claim imported download rows. Google bulk report bucket listing still returns HTTP403 after the approved account-wide read-only permission. No extra access changes made.

Verified weekly subscription 53397 exports insight6672261, whose first series is signup_completed. Updated and re-read its summary_prompt_guide (495 characters) to explicitly summarize consented signup totals and require verified download charts, dates, definitions and freshness, treating unavailable download data as unavailable rather than zero and prohibiting person-level conversion claims from store aggregates. Eight chart selections, Slack #analytics, Monday09:00 UK schedule and AI summary remain enabled; next delivery 26October2026 09:00Z. No test delivery requested or sent. Actual download charts remain blocked by missing Apple report instances and denied Google report access; existing source is configured but the acquisition-reporting task is incomplete.


### Contextual signup first actions
The contextual signup route retains `signup_started` / `signup_completed` from
the real auth flow and uses existing `watchlist_added`, `rating_added`,
`review_created` and `watch_logged` events with `source: onboarding` after
successful persistence. Episodes use the parent show ID and content type `show`
(the existing content contract supports movies/shows). Optional extra saves use
the same action event. `onboarding_started` is retained; a skipped taste step
does not emit `taste_profile_completed`.

Measure signup completion first, then conversion to a useful action by the same
identified account within the session/24 hours. Compare first-action time and
7-day return using existing app/session activity, and segment by the first action
event. Signup alone is not activation. Existing event fields do not identify every
entry-point variant; avoid claiming a precise entry-point comparison without an
explicitly approved analytics contract extension.

## Campaign and signup attribution — 31 October 2026

Implemented locally in the mobile app and `../../flixie-corp/flixie`. User confirmed
Instagram ads will point to `/download`. The website was deployed on 31 October 2026 (see deployment evidence below);
the app instrumentation still needs a future store release. Website visits/store clicks and app signup attribution
are separate; this is not a complete ad click → store install → signup measurement.
No install-referrer SDK, iOS deferred linking, cross-device identity or person
profiles were added. Do not call untagged traffic “direct” or claim historical backfill.

`campaign_link_opened` carries `utm_source`, `utm_medium`, `utm_campaign` and
`utm_content`. Only controlled values in `AcquisitionAttribution` are accepted;
unknown campaigns/creatives become `unknown`, unknown sources are ignored.
Raw URLs, click IDs (including `fbclid`), referral codes and arbitrary text are
never collected. Relative router locations, existing `flixie:///` app links and HTTPS links on
flixie.co.uk or www.flixie.co.uk are supported. Consecutive identical campaign labels are
suppressed across router redirects within the running app; this counts attributed
app arrivals, not every external click. A different valid campaign replaces the
previous one. Untagged internal navigation does not replace attribution.

Before consent, campaign labels are held only in memory. Acceptance emits the
pending arrival and permits local storage; refusal/withdrawal discards attribution
and removes storage. After acceptance, the last tagged campaign survives app
restarts for at most 30 days from capture (read on startup). Storage/analytics
failures do not block signup. Completion and logout clear attribution. A restored
campaign does not manufacture a new arrival event. Signup attribution is frozen
when the form opens; returning through login/social auth retains that attempt's
origin. A new explicit signup entry replaces it. This is a within-installation
journey; it cannot link browsers, devices or reinstallations.

`signup_viewed`, `signup_started` and `signup_completed` carry the same campaign
labels plus controlled `signup_entry_point` and `signup_action`. View means the
signup form appears with consent (or consent is granted while it remains open),
not exposure to every Create account prompt. Start remains a valid form submission,
not a CTA tap. Completion remains successful profile/account creation, not an
attempt. Rebuilds/retries do not duplicate the screen's lifecycle events. The
legacy no-argument lifecycle methods retain their original once-per-controller
behaviour. New form instances represent new attempts.

Explicit entry points cover Home, welcome, guest profile, Why Flixie, login,
social auth, movie/show detail, guest diary/watchlist, curated lists, referral links
and protected routes. Shared account sheets classify their **opening route**
before awaiting the choice (including search, games and community) rather than
inferring it later from a global previous screen. Actions describe the requested
feature without sending the title or its ID. Unknown/missing entry points remain
`unknown`. Review exact allowed labels before preparing future campaigns.

### Instagram links ready for handoff testing

| Placement | URL |
|---|---|
| Paid diary creative | `https://www.flixie.co.uk/download?utm_source=instagram&utm_medium=paid_social&utm_campaign=launch&utm_content=diary_video` |
| Paid watchlist creative | `https://www.flixie.co.uk/download?utm_source=instagram&utm_medium=paid_social&utm_campaign=launch&utm_content=watchlist_video` |
| Organic bio | `https://www.flixie.co.uk/download?utm_source=instagram&utm_medium=organic_social&utm_campaign=launch&utm_content=bio` |
| Organic Story | `https://www.flixie.co.uk/download?utm_source=instagram&utm_medium=organic_social&utm_campaign=launch&utm_content=story` |

These are website landing links. **Tagged `/download` visits show store buttons
instead of automatically redirecting**, so visitors can make an optional analytics
choice; downloading never requires consent. Untagged visits retain automatic
device routing. `/android` and `/iphone` remain HTTP redirects and do not execute
page analytics. Do not use them when measuring landing-page/store-click funnels.
The native app records campaign labels only when a tagged link reaches it. Merely
installing after a store click does not preserve them; no website-to-app identity
stitching or install attribution is claimed. Verify published links in physical
iOS/Android Instagram before spending on ads. Use only shipped label values.

### Website instrumentation

The official PostHog browser SDK is dynamically imported only after explicit
website consent, separately from the app's choice. Production collection is
restricted to the production build on `https://www.flixie.co.uk`; local previews
never send product data. `website_page_viewed`, `website_campaign_landed` and
`website_store_clicked` contain controlled page categories, campaign labels and
`store` (`ios`/`android`). A final SDK `before_send` allowlist removes full URLs,
referrers, click IDs, private text and unknown events. Auto-pageviews, autocapture,
replay, flags, surveys, exception/performance/heatmap/dead-click collection and
person profiles are disabled. Browser SDK anonymous identity/session fields remain
for within-browser funnels. No Meta pixel or ad-platform conversion reporting.

Website labels persist for up to 30 days after acceptance; restored labels do not
fabricate campaign arrivals. Refusal clears them. Analytics choices at the page
footer lets visitors withdraw. Browser storage/SDK errors do not block navigation.
An immediate click while the SDK is still loading may go unmeasured; store access
is never delayed for tracking. Attribution is measured only among consenting
visitors and cannot recover pre-consent page navigation or cross-browser journeys.
The privacy disclosure now describes website/app campaign measurement.

### Saved dashboard reports

Added to [Flixie weekly analytics](https://eu.posthog.com/project/311417/dashboard/1036187),
retaining its existing eight tiles and seven-day date filter:

- Campaign arrivals: insight `8Eb6xoFi`, source/medium/campaign.
- Signups by campaign creative: `YIR1nxKm`, source/campaign/creative.
- Signups by entry point: `prQtcv8b`, entry/action.
- Signup conversion by entry point: `BMehcjLe`, ordered viewed → submitted →
  completed, within 24 hours, attributed to first entry point in the funnel.
- Website campaign visits: `S8XqhYzS`, source/medium/campaign.
- Website store clicks by creative: `U2u70oQ5`, campaign/creative/store.
- Website campaign to store conversion: `N4vvP7Wi`, ordered arrival → store click
  within 24 hours, by source. Store clicks are not installs.

These are descriptive event/funnel reports, not governed Data Catalog metrics
(the connection does not expose catalog read/write scopes). Totals are consented
events; funnel actors are anonymous app installations or website browsers,
not authoritative accounts.
Null breakdowns include older builds and untagged journeys. Do not interpret them
as organic/direct traffic. Saved queries were executed successfully; no synthetic
production events were sent. New arrivals/funnel data await website/mobile rollout. Existing
weekly Slack subscription selection/cadence was not changed or tested here.

### Validation

91 focused app/signup/route tests passed. After the last consent/custom-scheme
refinement, all 34 analytics/acquisition tests passed again and targeted Dart
analysis was clean. Local app hot restart and final hot reload succeeded. Three
wider existing guest-router tests still expect visible Home/Discover labels and
fail against the already-existing icon-only/Search navigation; assertions were
retained. No full regression or Patrol reinstall was run for this instrumentation
change. Fictional Alien/title routes and controlled campaign URLs are the fixtures;
no database seed or real account modification is needed.

Website TypeScript, campaign/privacy/expiry/SDK-failure checks, production build
and all existing SEO/HTTP/download/media-share/watch-invite checks passed. The
real browser SDK was tested behind intercepted network routes: no pre-consent
analytics, then exactly page/campaign/store events with matching labels and no
URLs/referrers/click IDs, successful store navigation. An iPhone Instagram simulation also reached the
App Store after refusal with zero analytics requests. Desktop/390px controls fit;
at 320px with 200% root text the new consent panel remains bounded/scrollable with
44px-or-larger controls. Existing site navigation overflows at that extreme; it
was not changed. Browser screenshots and intercepted payload proof are under
`output/playwright/analytics/`. Impeccable's detector returned no findings.

No mobile release, production synthetic event, ad launch or new reporting
schedule was performed. The website was subsequently deployed as recorded below.

### Website production deployment — 31 October 2026

User authorised website deployment only and explicitly wants to keep the newly
approved app release without resubmitting it for analytics. Corporate commit
`a95b2968339b76b250e276b18181f8018f8af5f3` was pushed to main and deployed through
[successful Azure workflow 41215784499](https://github.com/lauradouglas/flixie-corp/actions/runs/41215784499).
CI TypeScript, focused campaign checks, build, SEO/HTTP/download/share checks and
Azure upload all passed. The existing workflow's release-channel notification
also succeeded; no separate Slack message was sent. Live HTTPS readback confirms
analytics choices on `/download` and the updated privacy disclosure. Website
reports can now collect consented traffic; native signup-source reports await a
future planned app release. Website store clicks still are not attributed installs
or signups. Evidence: `output/website-analytics-deploy-2026-10-31/`.

Post-deployment browser verification passed against the real live bundle: no
pre-consent requests, then the three expected website events with Instagram/launch/
diary_video labels and successful Play Store navigation. All analytics/store
requests were intercepted; no fictional production events were submitted. Decoded
payload proof: output/website-analytics-deploy-2026-10-31/live-check.json.


## Availability-alert watch outcomes — 3 November 2026

Implemented locally; collection requires an app build containing this change.
Grouped push → inbox attribution additionally requires the additive backend token
fields in `availabilityPushBatch`, `availabilityAlerts` and `movieAvailabilityDigest`.
No deployment, app distribution, historical backfill or extra alerts are included.

| Event | Trigger | Properties |
| --- | --- | --- |
| `availability_alert_opened` | Availability push tapped, after navigation/account readiness | `alert_kind`, `alert_scope`, `open_surface: push` |
| `availability_alert_title_opened` | Availability inbox item opened, or a film selected from its date-filtered Watchlist | `alert_kind`, `alert_scope`, `open_surface` |
| `availability_alert_watch_logged` | Matching film log or newly watched episode successfully saved within seven days | Above plus `content_type`, `watch_kind`, `time_to_watch` |
| `episode_watched` | Successful new episode watched-state save, including each successful episode in season/catch-up actions | `content_type: show`, `source: show_detail`, `episode_count: 1` |

`alert_kind`: `subscription_available`, `new_episode_release`,
`new_season_release`, `watchlist_digest`, `watchlist_movie_digest`.
`alert_scope`: `single`/`grouped`. `open_surface`: `push`/`inbox`;
matched grouped selections retain the push origin on the outcome, while the
selection event itself records the inbox surface. `watch_kind`: `film_log` or
`episode_progress`. `time_to_watch`: `within_24h` or `days_1_to_7` (up to seven
elapsed days inclusive). A push summary is an open, not a title selection.
A direct successful watch log from a filtered daily-digest row can convert
without fabricating a title-open event. Watchlist watch saves now also emit the
canonical `watch_logged` event; this expands coverage compared with older builds.

Matching is device-local and account-scoped, and only runs after accepted
analytics consent. A bounded SharedPreferences record holds at most 100 recent
alert/title records; entries older than seven days or dated in the future are
discarded on access. Sign-out, account changes and declining consent clear it.
It survives a process restart for the same signed-in account. Duplicate opens
do not reset the window. Each matching alert/title converts at most once; when
several opened alerts match one save, only the latest eligible one is reported
and the matching older entries are consumed. New-episode alerts require the
exact episode; new-season alerts require an episode in that season. Failed saves,
already-watched episodes, unwatch and Undo actions do not create conversions.
An Undo does not retract an already recorded successful save.

Film/show/episode IDs, notification IDs, account IDs, opaque attribution tokens,
title/provider names and raw payloads are never included in these event payloads.
The existing global analytics ID stripping remains in place. Backend tokens are
128-bit truncated SHA-256 values of notification IDs, used only for local
transport correlation; summaries carry at most 32. The dated inbox digest also carries a bounded film-to-token map, used only
locally to check that a selected film was actually in the opened push batch.
Films added to the daily digest later can produce inbox-origin outcomes, but
are not credited to an earlier push that did not include them. Internal raw
source IDs remain stripped before FCM delivery. Existing payloads remain navigable; older summaries
without tokens cannot be reliably linked to their later inbox selection.
Standalone inbox opens still support inbox-origin outcomes.

### Reading retention value

Use an ordered unique-person funnel from `availability_alert_opened` to
`availability_alert_watch_logged` with a seven-day conversion window and outcome
filter `open_surface = push`. Split by single/grouped and film/episode outcomes.
Report inbox-origin outcomes separately. Count people, not conversion event count
divided by push event count: one grouped alert can lead to several saved watches.
Exclude immature cohorts from complete seven-day reporting. Do not include the
generic SDK `$push_notification_opened` as an availability-specific denominator.

This measures successful logging/marking watched after opening an alert, not
provider playback, actual viewing time, delivery rate, causality or cross-device
conversion. Backdated film diary entries can still be logged after an alert.
Consent exclusions, anonymous device identity, cleared app storage, account
switches, old payloads and the bounded local store can reduce observed outcomes.

Regression fixtures are fictional and offline: `test/core/analytics/availability_alert_attribution_test.dart`,
`test/availability_alert_navigation_tracking_test.dart`, and episode save/partial
failure/Undo coverage in `test/features/movies/show_detail_action_flow_test.dart`.
No production data seed or live test push is needed for these analytics checks.

Validation: focused Flutter navigation/consent/save checks passed (118 tests),
with the final ten attribution checks rerun successfully after the exact-film
grouped-digest refinement. Thirteen backend availability/delivery/digest checks
passed; TypeScript and focused Dart analysis are clean. No connected development
app was available for hot reload; no live FCM/native-device delivery validation
or deployment was performed.


## Pre-release review — smarter-picks welcome, 4 November 2026

Assessment requested; analytics implementation remains unchanged.

Two concrete gaps were verified in source:

- FirstOpenIntroScreen opens signup with `entry=first_open`, but
  AcquisitionAttribution.entries omits that value. SignupScreen passes it to
  signupAttribution, so the controlled value becomes `unknown`. Correct this
  mapping/allowlist and regression-test the real welcome → signup route before
  production. Existing signup view/start/completion events can be reused.
- `recommendation_given` has an approved event contract and dispatcher method,
  but neither the app nor backend calls it. Its presence in the contract table
  above is not evidence of emitted events. A successful rating save can be
  tracked without exposing its Recommend/Don't recommend preference. Add a
  success-only controlled preference measurement, including the choice, without
  inventing completed actions from a button tap or failed request.

Suggested measurement additions: controlled welcome/recommendation revision
metadata and a boolean for actually displayed friend context on the existing
recommendation funnel. Carry relevant context to the real resulting action;
reapply allowlist/privacy checks and do not include friend identities or title IDs.
These are proposals, not approved changes. Verify ingestion after consent before
claiming the events are live. Focus on signup → actual taste-building action
within 24 hours, then useful days 1–7 return, retaining founder/test exclusions
and the existing anonymous-installation measurement limits.

The first-boot analytics consent prompt is deliberately deferred during welcome
and authentication. Preserve this: do not collect unconsented slide/demo taps or
replay them retroactively as consented behavior. Example Rate/Recommend/Favourite
controls must not emit real rating/recommendation/favourite completion events.
Read-only review used the PostHog instrumentation skill and current
[product analytics guidance](https://posthog.com/docs/product-analytics/best-practices);
no SDK, live project settings, dashboards, alerts or notifications were changed.


## Implemented release-readiness changes — 4 November 2026

User explicitly approved all three recommendations. These are local client
changes awaiting a new release; they are not a claim of verified live ingestion.

### Welcome signup attribution

`first_open` is now an approved signup entry. Signup view/start/completion carry
`welcome_version: smarter_picks_v2` for that entry. The same attribution snapshot
is retained across the existing in-session social-auth handoff; successful signup
clears it so another entry cannot inherit the revision. Other signup entries do
not invent welcome exposure. No welcome/demo interaction event was added.

### Successfully saved recommendation preferences

The existing `recommendation_given` event now represents a saved explicit
preference, with controlled `recommendation_choice: recommend | avoid | neutral`.
`not-recommend` is normalised to `avoid`; unrecognised choices are ignored. A score
save without a recommendation choice emits only `rating_added`. An explicit
No opinion choice is `neutral`; an absent optional watch/review preference is
not fabricated as neutral or positive.

Instrumentation runs after successful persistence in film/show rating flows,
Home/detail/watchlist watch saves, watch-plan completion, reviews, contextual
signup/guest-diary saves and signed-in taste setup. Rating plus opinion produces
two distinct events describing the same committed action; a watch with an
optional score emits its preference once through the watch event path. Failed
requests and preview/example toggles emit no completed-action event. Count
positive recommendations by `recommendation_choice = recommend`, not by the
unfiltered event total. Successful taste/setup favourites also reuse the existing
favourite events so first real taste-building activity is measurable.

### Recommendation revision and friend context

The existing Home Just For You attribution carries
`recommendation_experience_version: friend_context_v1` and
`friend_context_shown: 0 | 1`. The latter is card-level presence of at least one
eligible friend-context row after the viewer's rating-privacy filter. A hidden
rating-only endorsement is 0; a visible explicit recommendation/favourite remains
1. This is not a separate view count for every friend row or proof that the viewer
read it. Other-device relationship changes still follow the feature's existing
fetch/revocation behavior.

The snapshot follows impression → open → saved/watch/rating/opinion/favourite
through the existing detail-route context. Quick actions snapshot context when
invoked; bookmark attribution is captured before its asynchronous request.
Old or malformed routes omit unknown friend flags rather than asserting 0. No
friend names/IDs, opinion prose or catalogue IDs are emitted. Values are numeric
0/1 to work with both existing Firebase and PostHog sinks. The backend scoring
`recommendation_version: v1` is deliberately unchanged: the new key describes the
client experience, not an invented server algorithm revision. The guided picker
is outside the existing Just For You attribution funnel.

Impressions attempted before consent no longer consume the deduplication key.
An actually presented card can emit a later consented impression; accepting
consent does not replay the earlier observation. These changes preserve the
existing deferred first-boot/auth consent prompt. Welcome/signup steps completed
before consent remain unrecorded; the signup funnel therefore covers consented
activity, not every fresh installation. Existing anonymous-installation and
founder/test exclusion limitations continue to apply.

Validation: 172 focused analytics, attribution, rating, taste, auth and first-open
checks pass. Changed source/test analysis reports no errors. One dedicated native
journey passes with no skips, proving demo isolation, welcome/signup attribution,
real save failure/retry and withdrawal. Native result
`build/ios_results_1793828012703.xcresult`. Evidence, pre-change snapshots and
scoped patch: `output/analytics-release-readiness/`.
Two auth assertions against an obsolete heading also failed in an isolated
pre-analytics baseline. They now assert the actual welcome screen and route;
edge-swipe/reduced-motion/draft assertions remain. No tests were skipped.
