# Regional English

Flixie follows the device/app language preferences. The first English preference
selects US copy for `en-US`; other English regions use British copy. If there is
no English preference, British English is the fallback. This choice is independent
of the account country used for cinema releases and provider availability.

`lib/l10n/app_en.arb` is the British English template. `app_en_GB.arb` and
`app_en_US.arb` contain explicit regional versions. Flutter's `gen-l10n` generates
the typed `AppLocalizations` accessors. `MaterialApp.router` registers the app,
Material and Cupertino delegates; `context.l10n` subscribes widgets to locale
changes. Isolated legacy widget fixtures without delegates retain British copy.
The iOS bundle also declares English, UK English and US English.

The first pass covers 146 messages across favourites, profiles, onboarding,
settings, Home, community descriptions, action feedback and locally composed
notification headlines. Examples include favourite/favorite, customise/customize,
personalisation/personalization, colour/color, humour/humor and
cancelled/canceled. User-facing app copy uses film/films in both regions, per the user’s choice on
30 October 2026. Proper names such as The Movie Database and actual film titles
keep their supplied wording.
Backend-generated push/email prose and third-party descriptions are outside this
client-copy pass. There is no new in-app language setting.

Use `context.l10n.<message>` for regional app copy. Add the full sentence to all
three ARB files, with placeholders for names, titles and counts, then run
`flutter gen-l10n`. Do not rewrite arbitrary rendered text or replace letters at
runtime. User content and title/name placeholders must retain their exact values.
API paths, stored identifiers, analytics events and enum values keep their existing
spelling. Avoid branching on translated labels when a domain identity is available.

Focused verification:

```sh
flutter test test/l10n/regional_english_test.dart test/favourite_editing_test.dart test/profile_favourites_library_test.dart test/features/guest/guest_favourites_teaser_test.dart test/features/guest/why_flixie_test.dart
scripts/test-patrol.sh -d <dedicated-test-device> --target patrol_test/favourites_test.dart
```

The locale tests change device preferences from GB to US while the widget remains
mounted, verify S/Z and other spellings, preserve “The Favourite” as a title, and
exercise favourite toggling and filter identity in both regions. The native
fixture explicitly exercises film/show ranking saves and reopening for GB and US,
with mocked API data and no real accounts. Changing the active simulator's language
is optional; the native test fixture chooses its own locale.

## Verification record — 30 October 2026

- Core locale/favourites/guest checks: 23 passed.
- The 258-test selection covering changed copy initially found three old movie
  text expectations; these were corrected. A 57-test rerun of those affected
  files plus locale tests passed.
- Four other failures reproduce against the saved pre-change source: Pick for Us
  retry punctuation (em dash vs hyphen), external guest invite's stale signup
  button expectation, community parent-comment tap visibility, and the existing
  shared-chip source guard. Their assertions were not weakened or skipped.
- App analysis reports no errors or warnings; existing informational lints remain.
- Development app hot restart succeeds; Dart tooling reports no runtime errors.
- Native search-widget and watchlist-intent labels also use films. These two
  native string changes take effect on the next native build.
- Native favourites regression: 9 passed, 0 failed, 0 skipped on the dedicated
  Flixie Profile Patrol simulator. Includes UK/US film and show ranking save/reopen,
  replacement, cancellation and failed-save retry. Result bundle:
  `build/ios_results_1793361161018.xcresult`.


4 November 2026 — First-opening smarter-picks copy now uses five additional full
sentence resources for its description, actors/directors paragraph, example-action
hint, selected favourite explanation and film-title tooltip. US English uses
favorites/favoriting; UK English uses favourites/favouriting. The existing locale
resolution and account-country separation are preserved. The same mounted intro
switches GB → US → GB without resetting example choices; the title placeholder
is passed unchanged. Discovery fixtures now supply real localization delegates
with an explicit GB default and support an explicit US locale or device-driven
resolution for that regression. Combined locale/intro/discovery checks pass 48/48.
