# Privacy-minimised product analytics

This document records Flixie's approved Analytics implementation. It is an
engineering inventory, not legal advice.

## Complete registration platform totals — 20 December 2026

The normal
authenticated account-creation request includes `signupPlatform`: website
`web`, native `ios` or `android`; older/unsupported clients are `unknown`.
The backend saves it in a separate private account relation in the same
transaction, supplies only aggregates to the protected admin overview and removes
it on account deletion. Public profiles do not include it. It is not a PostHog
or Firebase event, does not enable collection, does not use an analytics identity
and does not store referrers, campaign links, device identifiers or IPs. Existing
optional signup events remain separate and consent-gated without replay.
Historical sources remain Unknown.

## Consent

Firebase Analytics collection defaults to disabled in both native apps.
The versioned local preference `analytics_consent_v3` records `accepted` or
`declined`. The latest v1 or v2 refusal remains in effect. An earlier opt-in
requires a new choice before any collection. Unknown and declined consent
keep collection disabled. The initial prompt offers separate, equally sized
Decline and Allow analytics controls. A saved decision prevents the prompt from
being shown again.

Users can change their choice at any time through **Settings → Share usage
analytics**. Withdrawing consent disables future collection. Analytics failures
or preference-storage failures never interrupt app actions.

## Approved events

| Event | Trigger | Permitted parameters |
| --- | --- | --- |
| `app_first_open` | A fresh native release installation allows analytics for the first time | None |
| `signup_viewed` | Signup screen is presented | Existing controlled acquisition attribution; `signup_platform`: `app` or `web` |
| `signup_started` | Valid signup form proceeds to the signup request | Existing controlled acquisition attribution; `signup_platform`: `app` or `web` |
| `signup_completed` | Firebase/backend signup and avatar selection succeed | Existing controlled acquisition attribution; `signup_platform`: `app` or `web` |
| `onboarding_started` | Onboarding screen is first presented | None |
| `favourite_selected` | A new onboarding favourite is selected | `favourite_count` (1–5) |
| `onboarding_completed` | Onboarding data and completion request succeed | `favourite_count` (1–5) |
| `watchlist_item_added` | A movie/show is successfully added | `source`: `home`, `movie_detail`, `show_detail`, or `watchlist` |
| `watchlist_item_removed` | A movie/show is successfully removed | `source`: `home`, `movie_detail`, `show_detail`, or `watchlist` |
| `movie_favourited` / `movie_unfavourited` | A movie favourite change succeeds | None |
| `show_favourited` / `show_unfavourited` | A show favourite change succeeds | None |
| `movie_added_to_watchlist` / `movie_removed_from_watchlist` | A movie watchlist change succeeds | None |
| `show_added_to_watchlist` / `show_removed_from_watchlist` | A show watchlist change succeeds | None |
| `movie_added_to_list` / `movie_removed_from_list` | A movie custom-list change succeeds | None |
| `show_added_to_list` / `show_removed_from_list` | A show custom-list change succeeds | None |
| `rating_saved` | A movie/show rating is successfully saved | `source`: `movie_detail`, `show_detail`, or `watchlist` |
| `friend_request_sent` | Friend-request API call succeeds | None |
| `friend_connected` | Friend request is successfully accepted | None |
| `watch_invitation_sent` | Friend/group watch invitation succeeds | `recipient_type`: `friend` or `group` |
| `watch_invitation_accepted` | Watch invitation is successfully accepted | `recipient_type`: `friend` or `group` |
| `watch_scheduled` | A proposed watch time is successfully accepted | `recipient_type`: `friend` or `group` |
| `referral_invite_shared` | The native referral share sheet completes | None |
| `referral_qualified` | A referred user completes onboarding | None |
| `reward_unlocked` | The two-sided Movie Match reward unlocks | None |
| `taste_match_viewed` | A user views an unlocked taste match | None |
| `matched_movie_invitation_sent` | A watch invitation is sent from a matched movie | None |

Raw event-name strings are confined to the analytics module. Events are ignored
unless consent is accepted. Lifecycle funnel events are deduplicated within the
running app session.

From the local 20 December implementation, native signup events derive
`signup_platform` as `ios` or `android`; Flutter web uses `web`, and unsupported
native desktop targets use `unknown`. Earlier native events used `app` and are
not backfilled. The platform values apply to new events only.

`signup_platform` is a coarse runtime-derived optional event property, not an account
field, user property or identifier. The website's corresponding
`website_signup_viewed`, `website_signup_started` and
`website_signup_completed` events use `web` through the separate browser consent
gate. Returning sign-ins do not become new sign-ups. Neither surface replays
registrations that happened before analytics consent. New labels require the
website deployment and app release described in `analytics.md`.

`app_first_open` instead uses a persistent installation marker. Existing app
preferences prevent upgrade backfill, unknown consent defers dispatch, and a
decline suppresses later replay. No account is required. It is claimed before
best-effort dispatch to prevent duplicate alerts and is disabled in
debug/profile/web/emulator bootstrap. Reinstalls and restored preferences mean
it is not an authoritative download or unique-person count. See
`analytics.md` for the pending app-release requirement.

## Automatic Firebase collection

When consent is accepted, Firebase may collect its documented automatic events
and basic app, device and usage diagnostics, including events such as
`first_open`, `session_start` and `app_open`. Flixie does not manually log those
events. Review Firebase's current documentation and console data-retention
settings before each release.

## Advertising and identifiers

- Android disables Analytics collection by default, advertising-ID collection,
  and default ad-personalisation signals in `AndroidManifest.xml`.
- iOS disables Analytics collection by default, IDFV collection, and default
  ad-personalisation signals in `Info.plist`.
- Flixie does not set Firebase Analytics `userId`.
- Flixie does not add `AdSupport.framework` or request App Tracking
  Transparency permission.
- Google Signals, advertising features, ad personalisation and cross-app
  tracking must remain disabled in the Firebase/Google Analytics console.

## Prohibited Analytics data

Never add account or Firebase IDs, member names, usernames, email addresses,
reviews, messages, search terms, friend names or IDs, exact location or user
input to analytics. Keep all public catalogue IDs and labels out of Firebase
Analytics. See the narrow PostHog exception below.

## Release-owner review

Before distribution, the owner should review:

- App Store Connect privacy answers for Usage Data/Product Interaction,
  Diagnostics, Device ID or other categories Firebase's current behaviour makes
  applicable.
- Google Play Data safety answers for analytics, app interactions, diagnostics
  and any device identifiers Firebase's current behaviour makes applicable.
- Firebase and Google Analytics retention, data-sharing, Google Signals and
  advertising settings.
- The published external privacy policy, updating it before distributing this
  build so it accurately explains consent and Firebase Analytics.

## PostHog

PostHog receives the same allowlisted events and screen names as Firebase when
`POSTHOG_PROJECT_TOKEN` is supplied. No setup or requests occur before consent.
Native automatic initialization is disabled. Replay, automatic lifecycle/rage
click capture, feature-flag preloading and person profiles are disabled. No
account identification is sent. The SDK adds installation/device/session metadata;
configure IP geolocation and retention in the project settings before release.
After v3 opt-in, native `content_opened` and `person_opened` events can include
the public catalogue ID and title or cast/crew name, native platform and
sign-in status in PostHog. These fields identify the viewed page. No account
identifier, search text, route, parent ID or watch history accompanies them.
See the catalogue table in `analytics.md`. Provider failures are isolated.

Slack receives consented app events through PostHog's server-side destinations
and aggregate dashboard subscriptions. Those counts represent opted-in app
usage, not all accounts or authoritative backend transactions. The separate
Apple download report in the private downloads channel uses aggregate App Store
Connect reports, independently of app analytics consent. It includes no
individual downloader identities and must not imply person-level conversion.
Review PostHog, Slack and Firebase disclosures in the external privacy policy
and store forms before distributing a configured build.
