# Flixie mobile logo installation

The softened After Hours F was installed in both mobile projects on 18 September
2026. Its geometry and the existing text wordmark are preserved.

## Current icon: Vivid Purple — selected 14 November 2026

User selected **A · Vivid purple** from the three gradient icon mockups. The
default icon now has the approved #BA94FF → #9552FF → #7534E8 gradient (stops
0%, 52%, 100%; vector from (4,0) to (98,100) in a 100-unit canvas) and the
app-background **#151522 F**. This supersedes the earlier same-day dark-background
proposal below. The official two F paths and translation remain exact.

`assets/brand/app-icon.svg` is the editable master. Run
`swift scripts/refresh-app-icons.swift` from the repository root. It checks that
the F colour matches `FlixieColors.background` and refreshes the shared icon,
iOS default/dark and legacy icons, Android legacy/round and adaptive resources,
and store exports. Android's background is a vector gradient with the exact
same stops; its foreground becomes #151522. iOS tinted and alternate Pip icons,
Android monochrome/themed silhouette and splash artwork retain their roles.

Current exports and verification:
`output/flixie-vivid-purple-app-icons-2026-11-14/`. The 1024px Apple export is
byte-for-byte identical to selected mockup A. All 38 PNG dimensions/colour modes,
SVG paths and Android gradient/layer references pass focused verification.
Apple's default/dark/tinted catalog compiles for iPhone/iPad; Android's legacy,
adaptive, round and themed resources compile/link against API 36. No native
launcher reinstall, app archive or store upload was performed for this selection.

**Next build:** include the selected Vivid Purple assets when freezing or
overlaying the next release candidate. Previously uploaded build 179 still
contains its earlier icon; Apple receives this icon with the next binary.

## Earlier background correction — 14 November 2026 (superseded)

User explicitly requested matching the icon to the current app background after
the app moved away from its older purple surface. The default and dark F icons
were changed to **#151522**, matching `FlixieColors.background`, instead of #120A24 and
the former dark-appearance #0A0616. The editable source is
`assets/brand/app-icon.svg`; its two F paths and foreground colour are unchanged.

The focused renderer originally refreshed this dark-background option. Its
earlier output is retained for history; the renderer now generates the selected
Vivid Purple option above. The historical September output pack/generator below
is not the current launcher source.

Earlier standalone exports and verification are under
`output/flixie-current-app-icons-2026-11-14/`. All 38 PNG dimensions, colour modes
and opaque square-icon corner colours were checked; SVG geometry equality was
verified against the previous source. Apple's `actool` compiled the updated
default/dark/tinted catalog successfully. Its sandbox CoreSimulator/log warnings
were nonfatal; no simulator install or new app archive was needed for this check.

The Vivid Purple selection above supersedes this option for the next build.
Uploading the separate search creative does not change a binary's icon.

## Installed surfaces

- iPhone/iPad app icon: default, dark and tinted appearances in Runner/Assets.xcassets/AppIcon.appiconset. Opaque 1024px inputs, system-applied masking.
- Android: legacy launcher sizes, round icons, adaptive icons (API 26+) and monochrome themed icons (API 33+).
- iOS native launch screen and Android native splash (including Android 12+ day/night): centred transparent F on midnight. Flutter loading screen continues with the same 192px canvas and retains session recovery/retry behaviour.
- About & Credits: F above the preserved original wordmark.
- Android foreground, background and scheduled notifications: white alpha silhouette `ic_stat_flixie`, including Firebase manifest defaults and all local notification paths. A keep rule protects the string-referenced resource from release shrinking.
- Existing general-purpose `assets/icon/flixie_icon_1024.png` updated; new transparent `flixie_f_transparent.png` added. Original text logo and third-party provider marks unchanged.

## Source and regeneration

Editable vectors: assets/brand/after-hours-f.svg and assets/brand/app-icon.svg. `scripts/refresh-brand-rasters.cjs` uses Node + sharp to refresh Flutter PNGs and native splash rasters. Native launcher resources come from output/flixie-after-hours-app-icons-softened. Its tools/generate.cjs and tools/verify.cjs regenerate and validate the export pack; copy the Apple catalog and Android res contents into their native folders after regeneration.

The obsolete flutter_launcher_icons configuration was removed because it referenced a missing source and would lose appearance/themed layers. Do not run that older generator over the installed native resources. The legacy splash.jpg is retained as original wordmark artwork but no longer used by the loading screen.

## Store updates

### Apple

Use **App Store Connect**, not Certificates, Identifiers & Profiles in the Apple Developer portal. The icon is embedded in the uploaded build; there is no separate replacement image field for the normal iOS app icon.

1. Archive and upload a new build with a higher build number using the existing release process.
2. App Store Connect → Apps → Flixie → select the iOS version under Distribution → Build → select that processed build.
3. Complete the version submission and submit for review. The public icon follows the released version. TestFlight uses the uploaded build.
4. Refresh any screenshots or previews containing the old symbol. If custom product pages or icon experiments exist, review their artwork separately.

Reference: https://developer.apple.com/help/app-store-connect/manage-app-information/add-an-app-icon

### Google Play

1. Play Console → Flixie → Grow users → Store presence → Main store listing → Graphics → App icon.
2. Upload `output/flixie-after-hours-app-icons-softened/stores/google-play-512.png` (512 × 512 RGBA PNG, opaque artwork, under 1 MB). Save and submit the listing changes for review through Publishing overview; publish after approval if managed publishing is enabled.
3. Upload a new Android App Bundle with a higher version code through the desired testing/production track. This updates installed launcher icons and splash screens; the listing image alone cannot do that.
4. Check localized/custom listings and active store-listing experiments for separately overridden icons, and replace old-symbol feature graphics/screenshots where present.

Reference: https://support.google.com/googleplay/android-developer/answer/9866151?hl=en-GB

## Verification and limits

Installed Apple asset catalog compiled successfully with actool for iPhone/iPad; installed Android resources compiled and linked against API 36 with aapt2. Focused Dart analysis passed. Startup and notification tests passed, plus splash layout checks on small/large phones, landscape and tablet at 200% text scaling.

No signed release build was uploaded or published. Real-device launcher caching, system tinting and notification delivery should be checked on the next install. A custom layered Liquid Glass/Icon Composer document is not included; the supplied Apple catalog contains conventional default/dark/tinted artwork.


## Asset and dependency cleanup — 31 October 2026

The unused legacy `assets/splash/splash.jpg` remains as original artwork but is
excluded from the runtime bundle. Startup artwork in `assets/splash/pip/` remains
bundled. Lossless IDAT recompression of 43 runtime PNGs preserves the exact
filtered pixel stream, dimensions and every non-IDAT chunk; saved 1,737,532
bytes. Excluding the JPEG saves another 118,814 bytes (1,856,346 bytes total
before store packaging). Per-file evidence: `app-size-cleanup-evidence.json`.

Removed unused `flutter_secure_storage` and `home_widget` dependencies. Widget
sync continues through Flixie's own `flixie/watchlist_widget` native channel,
App Group and native widget implementations. Removed the retired development
icon generator dependency. Calendar, audio, Firebase, sharing, import and
unreleased-feature dependencies remain. CocoaPods integration refreshed;
Flutter bundle builds and 18 focused widget/calendar/startup/Christmas asset
checks pass. Native plugin savings need a fresh release build to measure.
