# iPhone Flixie widgets

Small and medium WidgetKit widgets open `flixie:///search?focus=1`. Search
focuses its input, selects an existing query and displays the keyboard. The focus
request is consumed so later widget taps work while the app is already running.
Sign-in, terms and onboarding remain required; the search destination is retained.

The router consumes the one-shot focus flag with declarative `go` navigation to
the internal Search location, retaining a valid requested search mode. Do not use
imperative route replacement for this cleanup: with a retained shell tab and a
custom-scheme launch, it can save an invalid tab address and prevent Search from
reopening after the user leaves it. The Search controller/query stays mounted.

The Search widget is a launcher, not an editable home-screen field. It contains
no user data. The extension also includes the Watchlist widget described below,
which requires shared App Group storage and cached poster downloads.
`FlixieSearchWidget` is embedded in Runner with bundle ID
`com.flixie.flixieApp.SearchWidget`. Its version comes from the generated Flutter
configuration, matching Runner. Release signing needs an Apple App ID and
provisioning profile for this extension as well as Runner; check the existing
Fastlane export/signing flow before uploading a release containing it.

After installing a new iOS build, long-press the Home Screen, choose Edit / Add
Widget, search for Flixie and add Search Flixie. Tap anywhere on it. Verify both
sizes, a terminated app, an already running app on another tab, repeat taps after
dismissing the keyboard, an existing query, and signed-out sign-in recovery.
Use a dedicated local simulator and fictional accounts for testing. An installed
older build does not include this widget. Native target additions require a new
iOS build/install; hot reload alone cannot install the extension.

Focused automated checks:

```sh
flutter test test/search_widget_focus_test.dart test/search_screen_requests_test.dart test/setup_destination_test.dart
flutter test test/app/router/search_widget_navigation_test.dart test/navigation_structure_test.dart test/navigation_retap_region_test.dart
flutter test test/app/router/signed_in_search_widget_navigation_test.dart test/app/router/library_readiness_test.dart test/app/router/ios_glass_navigation_test.dart
flutter analyze lib/features/movies/presentation/pages/search_screen.dart lib/core/auth/setup_destination.dart lib/app/router/router.dart test/search_widget_focus_test.dart
```

Validation on 4 October 2026: six focused tests passed, focused Dart analysis
passed, and the arm64 iPhone simulator extension compiled successfully. No live
development app was attached to DTD for reload. Full Runner embedding, widget
gallery appearance, native layout and real-device keyboard behavior remain to
be verified with a new local iOS install before release.

Navigation fix on 26 November 2026: reproduced the empty-Search/tab-return lock
with the production router. All 19 focused checks pass after the fix, covering
cold/warm custom-scheme launches, repeated tab returns before a search, preserved
query/controller and Shows mode, repeated widget focus, request behavior, setup
destinations and existing tab state/retaps. Focused router/test analysis is clean.
No running debug app was available for hot reload; native widget-gallery and
physical-device checks were not repeated. This fix is local and has not been
uploaded to TestFlight. Evidence: `build/verification/search-widget-navigation-20261126/`.

TestFlight follow-up on 28 November 2026: the user confirmed that leaving
widget-launched Search for another tab still prevents Search reopening in the
TestFlight app. The archived **2.0.12 (183)** source independently confirms both
older behaviors: Search remains inside the full-screen library gate, and widget
focus cleanup still uses `context.replace`. The local fixes described above and
in `test/app/router/library_readiness_test.dart` are absent from that archive;
they require a new TestFlight build before they affect an installed release.

Added four signed-in regressions in
`test/app/router/signed_in_search_widget_navigation_test.dart`. They cover the
native cold-start route through unresolved auth and a warm widget launch, using
both the native iOS navigation method-channel callbacks and Flutter fallback
controls. A held fictional library stays pending while users leave empty Search,
return repeatedly, submit Alien, and retain the query/results. Library completion
and another widget tap preserve the controller and restore keyboard focus.
All **31 focused checks** across signed-in/guest widget navigation, library
readiness, native navigation, focus, search requests and setup destinations pass;
scoped analysis is clean. Initial new-test runs exposed missing preference setup
and platform-override cleanup in the fixture, both corrected without changing
app behavior. No additional runtime implementation change, full regression run,
physical-device verification or TestFlight upload was performed. No running
debug app was available to refresh.

Released on 28 November 2026 in **2.0.12 (184)** after the user's explicit
TestFlight request. The isolated candidate carries both Search fixes and the
tighter activity spacing on verified 183. Apple confirms VALID /
IN_BETA_TESTING with exact notes and a COMPLETE receipt at 15:46:23 UTC.
125 focused candidate checks and strict scoped analysis pass. The unrelated
local own-Profile loading change is excluded. Evidence and immutable artifacts:
`build/releases/ios/2.0.12-184/`.

## TestFlight build 91

Uploaded 1.0.1 (91) on 4 October 2026. Registered and provisioned the widget
extension with Apple, then verified its inclusion, matching version and strict
signature in the final IPA. Widget gallery appearance and physical device
keyboard behavior still need verification using the new TestFlight build.


## Watchlist widget — 5 October 2026

The local widget extension defines **Flixie Watchlist** alongside **Search Flixie**.
Both small and medium Watchlist widgets open `flixie:///watchlist`; the medium
(wide) widget displays up to four active saved movies/shows in the Watchlist's
default newest-saved-first order. Removed entries and watched shows are excluded.
Tapping anywhere, including a poster, opens Watchlist. Empty and signed-out
states explain the next action; unavailable posters show the title.

Runner publishes only the account identifier and four title/poster records through
`flixie/watchlist_widget` to App Group `group.com.flixie.flixieApp`.
Native code downloads at most four TMDB w185 images into the shared container;
the extension reads local images and never receives authentication tokens.
AuthProvider synchronizes changed snapshots after profile/watchlist updates.
Sign-out and account changes immediately replace the snapshot and delete old
images; an obsolete download cannot publish after a newer snapshot.
WidgetKit controls the timing of reload requests, so updates are not guaranteed
instantaneously or while the app has not refreshed its watchlist.

Both targets now declare the shared App Group entitlement. Before signing a new
physical-device/TestFlight build, register this group in Apple Developer and
associate it with both `com.flixie.flixieApp` and
`com.flixie.flixieApp.SearchWidget`; regenerate their provisioning profiles.
The former no-App-Group requirement above applies only to the original search
launcher. A full native rebuild/install is required for this addition.

Focused regressions: `test/watchlist_widget_sync_test.dart` and
`test/setup_destination_test.dart`, retaining `test/search_widget_focus_test.dart`.
They cover recent ordering, mixed films/shows, four-item limit, removed/watched
exclusion, add/remove updates, unchanged snapshot deduplication, account switching,
logout clearing and recovery of the Watchlist destination after setup.

Validation on 5 October: 22 focused Flutter checks passed with auth recovery and
existing Search widget tests; focused Dart analysis was clean. The standalone
widget target and full arm64 simulator Runner build passed. Xcode extracted the
new Watchlist shortcut metadata. The development app was restored to its usual empty-entitlement
ad hoc simulator signature, launched, and reconnected to Flutter tooling
(on Sign In after installation) after App Group signing experiments were refused.
Shared-container/poster rendering, gallery appearance, iPad/large-text rendering
and physical Action Button execution remain unverified.

Release signing on 5 October: the user approved App Group registration and profile
refresh. Registered group.com.flixie.flixieApp and associated it with Runner and
SearchWidget, preserving Runner's existing group.com.flixie.app.widgets group.
Regenerated both App Store profiles and exported version 1.0.1 build 92.
Verified both final IPA signatures, matching build numbers and the shared group
through Apple's Security framework; Runner also retains production push, Apple
sign-in and its associated domain. The local codesign XML display option does not
decode the current DER entitlements, so Security.framework provided the entitlement
dictionaries for validation.

TestFlight upload succeeded on 5 October at 12:05:41 UTC. App Store Connect
visibly lists version 1.0.1 build 92 as Processing; install availability awaits
Apple processing. No external beta review or App Store submission was made.

### Pip artwork — 12 October 2026

Search and Watchlist small/medium widgets now include a 32-point static popcorn
Pip beside the existing wordmark. `FlixieSearchWidget/Artwork/widget-pip.png`
is a 160px native copy of the approved startup artwork, registered only in the
widget extension resources. It is decorative and excluded from accessibility
announcements. No new timeline refresh, account field, App Group or permission
is needed. Native extension compilation and resource-bundle verification pass.
A new app build/install is required; widget-gallery rendering on physical iPhone
is still unverified. No release is requested by this artwork change.

Following the user’s reload request, rebuilt and installed the normal development
app on the iPhone 17 Pro simulator and visually verified Pip in the existing
Home Screen Search widget. Fixed artwork loading to decode the bundled PNG with
`UIImage(contentsOfFile:)`; SwiftUI’s named image lookup expected an asset catalog
and left the standalone PNG invisible. The corrected native app build passes.
Physical iPhone rendering remains unverified; no release or deployment was made.
