# Flixie command reference

App, backend and admin dashboard | 3 November 2026

A practical reference generated from the current local repositories. Commands were checked against scripts and documentation, not executed as a blanket validation. Prerequisites, credentials and external services still matter. This covers repository workflows and includes a complete npm-script inventory plus a specialist-tool index; it cannot enumerate every possible operating-system or third-party CLI option.

## 1. Read this first

Commands are for macOS/zsh unless stated otherwise. Run each block from the directory named above it. Replace ALL_CAPS placeholders before running; do not paste them literally. Run long-lived services in separate terminals. Ctrl-C stops most foreground services.

LOCAL means development only; CHECK means analysis or testing; DEVICE means it may reinstall an app; BUILD creates artifacts; PUBLISH changes an external service; DATA can change database or fixture state. Commands in the publication section are reference material, not authorization to run them.

Never commit .env files, keys, tokens, emulator exports or database dumps. Keep local and production configuration separate. No production credential values are included. Use focused tests while editing. Run the full regression suite only when explicitly requested or in CI. Build 70 compatibility is retired; historical instructions suggesting it is mandatory are superseded.

## 2. Directories and first setup

Set paths once in your terminal. Change FLIXIE_ROOT for another checkout.
```sh
export FLIXIE_ROOT="/Users/lauradouglas/Development/FLIXIE/Flixie-App-Code"
cd "$FLIXIE_ROOT/flixie-app"
flutter --version
flutter doctor -v
flutter pub get
flutter devices
flutter emulators
# Backend: use Node 22+ and the checked-in lockfile.
cd "$FLIXIE_ROOT/FlixieBE"
node --version
npm --version
npm ci
# Admin frontend dependencies.
cd "$FLIXIE_ROOT/flixie-app/admin-dashboard"
npm ci
```
Flutter is pinned to 3.44.0 in regression CI. Native iOS needs Xcode and CocoaPods; Android needs its SDK and JDK 17. Firebase emulators need Java 21. Follow existing .env.example files and obtain missing configuration securely; copying an example does not provision a database. Do not overwrite existing local configuration.

## 3. Everyday local development

LOCAL - app root. Start Docker Desktop first. The launcher reuses the existing local PostgreSQL database, starts Firebase and the backend, restores local fixtures and runs Flutter.
```sh
cd "$FLIXIE_ROOT/flixie-app"
scripts/dev.sh -d DEVICE_ID
# Android emulator uses 10.0.2.2 automatically.
FLIXIE_ANDROID_EMULATOR=true scripts/dev.sh -d ANDROID_DEVICE_ID
# Services only, for an IDE-managed Flutter session.
scripts/dev.sh --services-only
scripts/dev.sh --help
```
While Flutter is running: r = hot reload, R = hot restart, h = interactive help, q = quit. Initialization/environment changes require restart. The LOCAL banner identifies development Firebase. Profile/release builds use production services. Do not use --profile as a local-mode shortcut.

Launcher shutdown stops only services it started; existing services and the shared database remain. Firebase logs: .local/firebase/logs/. Exported emulator data: .local/firebase/data/. VS Code local launch entries use the same services task.

## 4. Start services separately and inspect local health

LOCAL - only when you need separate terminals. Keep existing backend .env.local with USE_LOCAL_DATABASE=true and a loopback LOCAL_DATABASE_URL. The launcher expects an existing container named postgresql by default; the legacy compose file names a different container. Do not create a competing database just to start the app.
```sh
docker ps -a
docker start postgresql
# Terminal 1, app root:
cd "$FLIXIE_ROOT/flixie-app"
scripts/start-firebase-local.sh
# Terminal 2, backend root:
cd "$FLIXIE_ROOT/FlixieBE"
npm run seed:firebase:local
npm run dev
# Terminal 3, app root:
cd "$FLIXIE_ROOT/flixie-app"
scripts/run-local.sh -d DEVICE_ID
# Android alternative:
FLIXIE_ANDROID_EMULATOR=true scripts/run-local.sh -d ANDROID_DEVICE_ID
# Backend verification (with services running):
cd "$FLIXIE_ROOT/FlixieBE"
node scripts/verify-firebase-local.cjs
curl --fail --silent --show-error http://127.0.0.1:3000/utils/countries
lsof -nP -iTCP:3000 -sTCP:LISTEN
lsof -nP -iTCP:9099 -sTCP:LISTEN
```
Firebase ports: Auth 9099, Firestore 8185, Storage 9199, UI http://127.0.0.1:4000. Use the documented local fixture login in docs/firebase-local-development.md. Emulator mode does not isolate TMDB or every external integration. Physical iOS/LAN access is not enabled by this loopback setup.

## 5. Devices and native troubleshooting

LOCAL / DEVICE - inspect IDs before choosing a target. Use a dedicated test device for Patrol.
```sh
flutter devices
xcrun simctl list devices available
xcrun simctl list runtimes
xcrun simctl list devicetypes
open -a Simulator
xcrun simctl boot SIMULATOR_UDID
adb devices
adb shell getprop ro.product.model
# Physical Android only: forward local services over USB.
adb -s ANDROID_SERIAL reverse tcp:3000 tcp:3000
adb -s ANDROID_SERIAL reverse tcp:9099 tcp:9099
adb -s ANDROID_SERIAL reverse tcp:8185 tcp:8185
adb -s ANDROID_SERIAL reverse tcp:9199 tcp:9199
```
For USB forwarding run with localhost host selection, not FLIXIE_ANDROID_EMULATOR=true. A simulator already booted may reject another boot command harmlessly. Investigate the exact process/port before stopping it; do not kill arbitrary shared services.

## 6. Flutter formatting, analysis and focused tests

CHECK - app root. Replace example paths for your feature.
```sh
cd "$FLIXIE_ROOT/flixie-app"
dart format lib/features/watchlist test/features/watchlist
flutter analyze lib/features/watchlist test/features/watchlist
flutter test test/features/watchlist/watchlist_controller_test.dart
flutter test test/features/watchlist
flutter test test/watchlist_screen_states_test.dart test/watchlist_recommendation_batch_test.dart
flutter test test/auth_recovery_test.dart test/core/auth/auth_session_recovery_test.dart
flutter test --plain-name "TEST_NAME" test/PATH_test.dart
# Coverage for a focused selection:
flutter test --coverage test/features/watchlist
# Full suite: only when requested / in CI.
scripts/test-regression.sh
```
Coverage output is coverage/lcov.info. New tests mirror feature ownership. Do not regenerate goldens to hide unexpected differences; review changed images first. The regression script runs analysis plus coverage tests. Backend tests are separate.

## 7. Patrol and notification checks

DEVICE - Patrol reinstalls Flixie. Never select your everyday installation. App root; local signup requires running local backend/Auth.
```sh
dart pub global activate patrol_cli 4.8.0
scripts/test-patrol.sh -d DEDICATED_DEVICE_ID -t patrol_test/watchlist_paging_test.dart
scripts/test-patrol.sh -d DEDICATED_DEVICE_ID -t patrol_test/favourites_test.dart
scripts/test-patrol.sh -d DEDICATED_DEVICE_ID
scripts/test-signup-patrol-local.sh DEDICATED_IOS_PATROL_UDID
scripts/test-notifications.sh
# Adds local database integration; inspect fixture prerequisites first.
scripts/test-notifications.sh --local-db
```
Patrol package is pinned to 4.10.0; CLI 4.8.0. Critical device journeys include favourites/ranking, activity-sheet navigation, profile galleries and watchlist paging. Check patrol_test/ for other targets. The signup wrapper currently guards dedicated iOS simulators. Mocked/native fixtures do not prove live provider login or real push delivery.

Android auth persistence uses a separate named demo project and native runner. Run Auth emulator in its own terminal, then build and execute on the dedicated Flixie_Patrol AVD:
```sh
firebase emulators:start --only auth --project demo-flixie-session --config scripts/auth-session-emulators.json
# Separate terminal, app root:
cd android
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest -PflixieWidgetTestRunner=androidx.test.runner.AndroidJUnitRunner
cd ..
bash scripts/test-android-auth-session.sh emulator-5554
```

## 8. Backend development and checks

CHECK / BUILD - backend root. npm run build cleans dist, generates Prisma client and compiles. npm start is a production-mode entry point, not the daily local command.
```sh
cd "$FLIXIE_ROOT/FlixieBE"
npm run dev
npm run typecheck
npm test -- src/controllers/notificationController.test.ts
npm run test:admin
npm run test:notifications
npm run lint
npm run build
# Full backend verification for release/suite/infrastructure changes:
npm run test:ci
```
The format script currently targets src JavaScript/JSON, not all TypeScript. Local E2E commands in the npm inventory require configured, isolated database fixtures and may write test data. Do not assume npm start:local has the same environment-loading path as the dev launcher.

## 9. Guarded local database migrations

DATA - backend root. Verify the target before migration. Preserve the existing local database. Never run production migrations from local development tooling.
```sh
cd "$FLIXIE_ROOT/FlixieBE"
npm run db:verify:development
npm run migrate:status:development
# Apply existing pending migrations locally.
npm run migrate:development
# Create a migration from an intentional schema change.
npm run migrate:create:development -- --name descriptive_change
# Create SQL for review without applying the new migration.
npm run migrate:create:development -- --name descriptive_change --create-only
# Apply locally and regenerate client.
npm run db:deploy:local
# Regenerate client without applying migrations.
npm run fixie:flixie
```
Prisma migrate dev can request a reset when schema drift exists. Stop and investigate rather than accepting a reset of useful data. The generic migrate:postgres and db:deploy scripts use .env and are production-sensitive; they are listed later for operators, not for local setup. No reset/drop/import command is needed for normal startup.

## 10. Representative local fixtures

DATA / LOCAL - backend root. These examples use repository-documented entry points; read individual guards and prerequisites. Movie-opinion fixtures include Alien, The Odyssey, Spider-Man and Obsession with friendship/following overlap, privacy and spoilers.
```sh
cd "$FLIXIE_ROOT/FlixieBE"
npm run seed:firebase:local
# Deliberately reset fixture password; signs local sessions out.
npm run seed:firebase:local -- --reset-password
npm run seed:dev:activities
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-movie-opinions.ts --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-movie-opinions.ts
# Optional original local avatar source, replace directory:
npm run seed:avatars:local -- --source /ABSOLUTE/PATH/TO/flixie_avatars
```
Fictional accounts only. Some fixtures depend on existing local profiles/catalogue/avatar data; a seed refusal is not permission to import production accounts. A filename beginning seed-dev does not by itself prove isolation. The specialist index below lists additional scripts to inspect before use.

## 11. Admin dashboard

LOCAL - frontend root. Copy .env.example to .env.local only if missing, then supply the approved web Firebase configuration/API URL. VITE_* values ship to the browser and must contain no secrets.
```sh
cd "$FLIXIE_ROOT/flixie-app/admin-dashboard"
npm ci
npm run dev -- --port 5178
npm test
npm run build
npm run preview -- --port 5178
# Separate terminal, backend root: guarded admin API on localhost:3002.
cd "$FLIXIE_ROOT/FlixieBE"
NODE_ENV=development AUTH_ENABLED=true node -r ts-node/register scripts/admin/preview-api.ts
# Fictional admin report fixtures; apply relevant local migrations first.
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/admin/seed-local.ts
# Curated-list fixtures and persistence verification:
NODE_ENV=development USE_LOCAL_DATABASE=true node --env-file=.env.local -r ts-node/register scripts/admin/seed-curated-lists-local.ts --prepare-schema
NODE_ENV=development USE_LOCAL_DATABASE=true node --env-file=.env.local -r ts-node/register scripts/admin/verify-curated-lists-local.ts
```
Demo mode keeps fictional edits in browser memory. Live admin endpoints require linked database-backed AdminAccess. Local verification can write fixture revisions/audit entries. Read backend docs/admin-release-checks.md before publishing.

## 12. iOS and Android release preparation

BUILD - app root, with authorized signing configuration. Use a new build number higher than every uploaded build. BUILD_NUMBER below is a placeholder, not a current recommendation.
```sh
cd "$FLIXIE_ROOT/flixie-app"
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
bundle config set --local path vendor/bundle
bundle install
ruby scripts/test-fastlane.rb
bash scripts/test-ios-release-guard.sh
# Signed artifacts, no upload:
bundle exec fastlane ios build build_number:BUILD_NUMBER
bundle exec fastlane android build build_number:BUILD_NUMBER
# Prepare Xcode release configuration after local/Patrol work:
sh scripts/prepare-ios-release.sh
open ios/Runner.xcworkspace
# Inspect the signed exported IPA:
python3 scripts/validate-ios-ipa.py /ABSOLUTE/PATH/TO/Flixie.ipa
```
Configure fastlane/.env from its example securely. Keep .firebase.json and native production configuration intact. iOS requires signing certificates/profiles. Android requires google-services.json, key.properties and the upload keystore. Artifacts: build/ios/ipa/*.ipa and build/app/outputs/bundle/release/app-release.aab. A local build does not publish or deploy the backend.

## 13. Store screenshot capture and review

DEVICE / BUILD - dedicated screenshot devices only. App root. Capture uses fixtures, not live auth/backend verification. Do not run concurrent Patrol capture in one checkout.
```sh
bundle exec fastlane ios screenshots
bundle exec fastlane ios screenshots device:DEDICATED_SIMULATOR_UDID
bundle exec fastlane android screenshots
bundle exec fastlane android screenshots type:sevenInchScreenshots
bundle exec fastlane android screenshots type:tenInchScreenshots
bundle exec fastlane ios prepare_screenshots
bundle exec fastlane android prepare_screenshots
# Selective recapture needs an existing complete set:
python3 scripts/store-screenshots.py ios --scenes 06-interstellar 08-rating
# US English capture/presentation:
python3 scripts/capture-store-preview.py --locale en-US
python3 scripts/capture-store-preview.py --platform android --locale en-US
bundle exec fastlane ios prepare_screenshots locale:en-US
bundle exec fastlane android prepare_screenshots locale:en-US
# Focused tooling checks:
python3 scripts/test-store-screenshots.py
python3 scripts/test-prepare-store-screenshots.py
python3 scripts/test-regional-store-screenshots.py
flutter test test/store_screenshot_fixture_test.dart
```
Review generated HTML galleries/full-resolution PNGs under fastlane/store-presentation*/. UK and US assets have separate roots. Screenshot upload is a separate publication action and requires review of the finished set.

## 14. Publication and production operations

PUBLISH / DATA - run only for an explicitly authorized release, after checks and review. Credentials and exact current deployment configuration are required. No commands here were executed when producing this guide.

App root; uploads are distinct from processing, review and rollout:
```sh
bundle exec fastlane ios beta build_number:BUILD_NUMBER
bundle exec fastlane android draft build_number:BUILD_NUMBER
bundle exec fastlane android draft build_number:BUILD_NUMBER track:both
bundle exec fastlane android promote build_number:BUILD_NUMBER
bundle exec fastlane ios submit build_number:BUILD_NUMBER
bundle exec fastlane android submit build_number:BUILD_NUMBER
bundle exec fastlane ios upload_screenshots
bundle exec fastlane android upload_screenshots
# For reviewed US assets, add locale:en-US to screenshot upload lanes.
```
beta uploads to TestFlight; internal automatic groups may receive processed builds. Android draft is not a tester rollout. submit lanes are review/publication operations: inspect current Fastfile options before invoking. Do not upload an already accepted build number again.

Admin Hosting commands run from admin-dashboard/, with a verified dedicated target so the main website is preserved. A preview channel is also an external publication:
```sh
firebase hosting:sites:create ADMIN_SITE_ID --project PROJECT_ID
firebase target:apply hosting admin ADMIN_SITE_ID --project PROJECT_ID
npm test
npm run build
firebase hosting:channel:deploy admin-review --only admin --project PROJECT_ID
firebase deploy --only hosting:admin --project PROJECT_ID
```
Backend root: npm run migrate:postgres applies migrations to the database selected by .env; npm run db:deploy also regenerates the client. These require a reviewed production migration plan and separate authorization. Deploy compatible migrations before dependent code. The checked-in Dockerfile is a build recipe, not proof of the current production deployment procedure. No universal backend deploy/rollback command is documented here; use the approved hosting pipeline. Never guess a production target.

## 15. Troubleshooting and useful Git commands

App or backend root as appropriate. Review local changes before switching branches or staging.
```sh
git status --short
git diff --stat
git diff -- PATH_TO_FILE
git log -5 --oneline
git switch -c codex/DESCRIPTIVE_BRANCH
rg --files lib test
rg -n 'SEARCH_TEXT' lib test
# Dependency inspection:
flutter pub deps
flutter pub outdated
# Run only when stale generated build output is the actual problem:
flutter clean
flutter pub get
# iOS dependency repair, when Pod changes require it:
cd ios
pod install
cd ..
```
flutter clean removes build output and requires a rebuild. Prefer pod install over a blanket pod update. If local auth/chat fails, check all emulator processes and run verify-firebase-local.cjs. If a release guard rejects a Patrol target or local API, prepare the iOS release configuration again. Do not change production Firebase configuration to fix local startup. Preserve existing work; no reset --hard, clean -fd, database reset or automatic golden replacement is part of this guide.

## 16. Complete npm command inventory

All scripts registered at generation time. Run from the named root. Descriptions come from the actual package command; inspect the expanded command before supplying flags. Mutation/publication risk depends on environment. Historical build-70 checks are optional legacy coverage, not a release requirement.

### Backend: FlixieBE

**clean**
```sh
npm run clean
```
Runs: `node -e "const fs = require('node:fs'); fs.rmSync('dist', { recursive: true, force: true }); fs.rmSync('.tsbuildinfo', { force: true });"`

**build**
```sh
npm run build
```
Runs: `npm run clean && npx prisma generate && npx tsc && cp ./src/config/config.json ./dist/config/config.json`

**start**
```sh
npm run start
```
Runs: `NODE_ENV=production node dist/server.js`

**start:local**
```sh
npm run start:local
```
Runs: `NODE_ENV=development node -r dotenv/config dist/server.js`

**dev**
```sh
npm run dev
```
Runs: `NODE_ENV=development nodemon`

**sync:tv**
```sh
npm run sync:tv
```
Runs: `ts-node src/scripts/runTvSync.ts`

**keywords:sync**
```sh
npm run keywords:sync
```
Runs: `ts-node src/scripts/syncTmdbKeywords.ts`

**recommendations:metadata:backfill**
```sh
npm run recommendations:metadata:backfill
```
Runs: `ts-node src/scripts/backfillMovieRecommendationMetadata.ts`

**recommendations:metadata:dry-run**
```sh
npm run recommendations:metadata:dry-run
```
Runs: `ts-node src/scripts/backfillMovieRecommendationMetadata.ts --dry-run`

**recommendations:taste:refresh**
```sh
npm run recommendations:taste:refresh
```
Runs: `ts-node src/scripts/refreshUserTasteProfiles.ts`

**recommendations:taste:dry-run**
```sh
npm run recommendations:taste:dry-run
```
Runs: `ts-node src/scripts/refreshUserTasteProfiles.ts --dry-run`

**avatars:seed**
```sh
npm run avatars:seed
```
Runs: `ts-node src/scripts/seedAvatars.ts`

**avatars:verify**
```sh
npm run avatars:verify
```
Runs: `ts-node src/scripts/verifyAvatars.ts`

**badge:manage**
```sh
npm run badge:manage
```
Runs: `ts-node src/scripts/manageProfileBadge.ts`

**usernames:audit**
```sh
npm run usernames:audit
```
Runs: `ts-node src/scripts/auditUsernames.ts`

**migrate:postgres**
```sh
npm run migrate:postgres
```
Runs: `node --env-file=.env ./node_modules/prisma/build/index.js migrate deploy`

**db:verify:development**
```sh
npm run db:verify:development
```
Runs: `NODE_ENV=development node --env-file=.env.local -r ts-node/register src/scripts/assertDevelopmentDatabase.ts`

**migrate:create:development**
```sh
npm run migrate:create:development
```
Runs: `npm run db:verify:development && NODE_ENV=development node --env-file=.env.local ./node_modules/prisma/build/index.js migrate dev`

**migrate:development**
```sh
npm run migrate:development
```
Runs: `npm run db:verify:development && NODE_ENV=development node --env-file=.env.local ./node_modules/prisma/build/index.js migrate deploy`

**db:deploy:local**
```sh
npm run db:deploy:local
```
Runs: `npm run migrate:development && npm run fixie:flixie`

**migrate:status:development**
```sh
npm run migrate:status:development
```
Runs: `npm run db:verify:development && NODE_ENV=development node --env-file=.env.local ./node_modules/prisma/build/index.js migrate status`

**db:deploy**
```sh
npm run db:deploy
```
Runs: `npm run migrate:postgres && npm run fixie:flixie`

**migrate-dev**
```sh
npm run migrate-dev
```
Runs: `npm run migrate:create:development`

**draft-migrate**
```sh
npm run draft-migrate
```
Runs: `npm run migrate:create:development -- --name rename-migration --create-only`

**format**
```sh
npm run format
```
Runs: `prettier --write "src/**/*.{js,json}"`

**lint**
```sh
npm run lint
```
Runs: `ESLINT_USE_FLAT_CONFIG=false eslint "src/**/*.ts" --ignore-pattern "src/generated/**"`

**test**
```sh
npm test
```
Runs: `node scripts/run-tests.cjs`

**fixie:flixie**
```sh
npm run fixie:flixie
```
Runs: `npx prisma generate`

**test:compat:build70**
```sh
npm run test:compat:build70
```
Runs: `node scripts/run-tests.cjs src/services/build70Compatibility.test.ts src/controllers/pickForUsController.test.ts src/data/users.reviews.test.ts src/routes/friendActivityReaction.test.ts src/services/requestService.friendAcceptance.test.ts src/data/movieViewingIdentity.test.ts src/services/communityMentions.test.ts src/controllers/recommendationRefreshCompatibility.test.ts`

**seed:dev:activities**
```sh
npm run seed:dev:activities
```
Runs: `NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-activities.ts`

**seed:admin-activity:local**
```sh
npm run seed:admin-activity:local
```
Runs: `NODE_ENV=development node -r ts-node/register scripts/admin/seed-activity-local.ts`

**test:admin**
```sh
npm run test:admin
```
Runs: `node scripts/run-tests.cjs src/routes/adminRoutes.test.ts src/services/adminPresentation.test.ts`

**typecheck**
```sh
npm run typecheck
```
Runs: `tsc --noEmit --incremental false`

**test:ci**
```sh
npm run test:ci
```
Runs: `npm run typecheck && npm test`

**test:watch-plans:e2e:local**
```sh
npm run test:watch-plans:e2e:local
```
Runs: `NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/test-watch-plans-e2e.ts`

**test:group-watch-plans:e2e:local**
```sh
npm run test:group-watch-plans:e2e:local
```
Runs: `NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/test-group-watch-plans-e2e.ts`

**test:community-replies:e2e:local**
```sh
npm run test:community-replies:e2e:local
```
Runs: `NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/test-community-reply-digests.ts`

**test:notifications**
```sh
npm run test:notifications
```
Runs: `node scripts/run-tests.cjs src/controllers/notificationController.test.ts src/services/pushDeliveryService.test.ts src/services/messagingService.push.test.ts src/services/watchRequestNotificationService.test.ts src/services/watchRequestNotificationService.recap.test.ts src/services/requestService.friendAcceptance.test.ts src/services/communityListNotifications.test.ts src/services/communityMentions.test.ts src/routes/community.test.ts src/services/build70Compatibility.test.ts src/middleware/accountAccessRegression.test.ts src/services/groupInvitationResponse.test.ts src/services/groupInvitationTransaction.test.ts src/routes/communitySpaces.test.ts`

**seed:firebase:local**
```sh
npm run seed:firebase:local
```
Runs: `NODE_ENV=development node -r ts-node/register scripts/seed-firebase-local.ts`

**seed:avatars:local**
```sh
npm run seed:avatars:local
```
Runs: `NODE_ENV=development ts-node scripts/seed-local-avatars.ts`

**test:referrals:e2e:local**
```sh
npm run test:referrals:e2e:local
```
Runs: `NODE_ENV=development USE_LOCAL_DATABASE=true node --env-file=.env.local -r ts-node/register scripts/test-referrals-e2e.ts`

**referrals:shorten:local**
```sh
npm run referrals:shorten:local
```
Runs: `NODE_ENV=development USE_LOCAL_DATABASE=true node --env-file=.env.local -r ts-node/register scripts/shorten-referral-codes-local.ts`

### Admin: flixie-app/admin-dashboard

**dev**
```sh
npm run dev
```
Runs: `vite --host 127.0.0.1`

**build**
```sh
npm run build
```
Runs: `tsc && vite build`

**preview**
```sh
npm run preview
```
Runs: `vite preview --host 127.0.0.1`

**test**
```sh
npm test
```
Runs: `node --test tests/*.test.mjs && vitest run src/App.test.tsx src/api.test.ts src/SocialStudio.test.tsx src/social/model.test.ts src/social/render.test.ts src/social/carousel.test.ts src/social/layout.test.ts src/social/builtins.test.ts src/social/contentControls.test.ts`

## 17. Specialist script index

These are discoverable tools, not a batch to execute. Many are one-off capture/maintenance scripts with hardcoded fixture or device assumptions. Inspect the file and its argument parser before invoking; even --help is not guaranteed side-effect-free on legacy tools. For Python generally use python3 FILE; for shell use bash FILE; follow the documented runner for TypeScript. Test files are checks, not app entry points.

### App shell and Python tooling

- `scripts/add-launch-soundtrack.py`
- `scripts/audit-composer-baseline.py`
- `scripts/audit-group-plan-baseline.py`
- `scripts/audit-insights-baseline.py`
- `scripts/audit-runtime-baseline.py`
- `scripts/audit-search-baseline.py`
- `scripts/capture-group-chat-before.py`
- `scripts/capture-group-detail-memory.py`
- `scripts/capture-group-memory.py`
- `scripts/capture-insights-memory.py`
- `scripts/capture-launch-video.py`
- `scripts/capture-lifecycle-baseline.py`
- `scripts/capture-notification-inbox-before.py`
- `scripts/capture-onboarding-baseline.py`
- `scripts/capture-person-memory.py`
- `scripts/capture-poster-scroll.py`
- `scripts/capture-runtime-baseline.py`
- `scripts/capture-search-memory.py`
- `scripts/capture-shared-viewing.py`
- `scripts/capture-startup-baseline.py`
- `scripts/capture-store-preview.py`
- `scripts/capture-tablet-layout.py`
- `scripts/check-google-oauth.py`
- `scripts/check-launch-video.py`
- `scripts/compare-poster-scroll.py`
- `scripts/dev.py`
- `scripts/dev.sh`
- `scripts/physical_runtime/bridge.py`
- `scripts/physical_runtime/capture_startup.py`
- `scripts/physical_runtime/prepare.py`
- `scripts/physical_runtime/summarize_home_trace.py`
- `scripts/physical_runtime/summarize_lifecycle.py`
- `scripts/play-store-release.sh`
- `scripts/prepare-ios-release.sh`
- `scripts/prepare-store-screenshots.py`
- `scripts/probe_runtime_transport.dart`
- `scripts/refresh-brand-rasters.cjs`
- `scripts/render-launch-video.py`
- `scripts/render-store-creative-assets.py`
- `scripts/repo-baseline.py`
- `scripts/run-local.sh`
- `scripts/runtime_ios_fixture.py`
- `scripts/seed-guest-diary-simulator.py`
- `scripts/slack/notify-ci.cjs`
- `scripts/start-firebase-local.sh`
- `scripts/store-screenshots.py`
- `scripts/test-android-auth-session.sh`
- `scripts/test-fastlane.rb`
- `scripts/test-google-oauth.py`
- `scripts/test-ios-release-guard.sh`
- `scripts/test-notifications.sh`
- `scripts/test-patrol.sh`
- `scripts/test-prepare-store-screenshots.py`
- `scripts/test-regional-store-screenshots.py`
- `scripts/test-regression.sh`
- `scripts/test-signup-patrol-local.sh`
- `scripts/test-slack-notifications.rb`
- `scripts/test-store-screenshots.py`
- `scripts/test_dev.py`
- `scripts/validate-ios-ipa.py`
- `scripts/validate-ios-release.sh`

### Backend fixture and operator tooling

- `scripts/admin/apply-curated-challenges-local.ts`
- `scripts/admin/apply-milestone-badges-local.ts`
- `scripts/admin/benchmark-local.ts`
- `scripts/admin/configure-christmas-theme-local.ts`
- `scripts/admin/discover-christmas-movies.ts`
- `scripts/admin/preview-api.ts`
- `scripts/admin/promote-christmas-list-local.ts`
- `scripts/admin/provision-admin.ts`
- `scripts/admin/seed-activity-local.ts`
- `scripts/admin/seed-christmas-list-local.ts`
- `scripts/admin/seed-curated-lists-local.ts`
- `scripts/admin/seed-local-login.ts`
- `scripts/admin/seed-local.ts`
- `scripts/admin/smoke-local.ts`
- `scripts/admin/verify-content-removal-local.ts`
- `scripts/admin/verify-curated-challenges-local.ts`
- `scripts/admin/verify-curated-lists-local.ts`
- `scripts/admin/verify-curated-reward-bundles-local.ts`
- `scripts/audit-local-original-languages.ts`
- `scripts/backfill-local-show-keywords.ts`
- `scripts/benchmark-activity-pages-local.ts`
- `scripts/benchmark-backend-batch-local.cjs`
- `scripts/benchmark-backend-batch-local.ts`
- `scripts/benchmark-concurrent-screens-local.cjs`
- `scripts/benchmark-concurrent-screens-local.ts`
- `scripts/benchmark-group-activity-local.cjs`
- `scripts/benchmark-group-activity-local.ts`
- `scripts/benchmark-group-activity-window-local.cjs`
- `scripts/benchmark-group-activity-window-local.ts`
- `scripts/benchmark-list-membership-local.cjs`
- `scripts/benchmark-list-membership-local.ts`
- `scripts/benchmark-list-overview-tv-local.cjs`
- `scripts/benchmark-list-overview-tv-local.ts`
- `scripts/check-compact-metadata-cache.cjs`
- `scripts/check-dev-anime-community.ts`
- `scripts/check-dev-genre-communities.ts`
- `scripts/prepare-runtime-database.cjs`
- `scripts/profile-detail-db.cjs`
- `scripts/profile-login-endpoints.cjs`
- `scripts/profile-profile-db.cjs`
- `scripts/reporting/test_reports.py`
- `scripts/run-tests.cjs`
- `scripts/runtime-benchmark.ts`
- `scripts/runtime-http-server.cjs`
- `scripts/runtime-movie-list-fixtures.ts`
- `scripts/runtime-person-fixture.ts`
- `scripts/runtime-search-fixture.ts`
- `scripts/runtime-watch-plan-fixtures.ts`
- `scripts/seed-dev-activities.ts`
- `scripts/seed-dev-all-communities.ts`
- `scripts/seed-dev-anime-community.ts`
- `scripts/seed-dev-availability-alerts.ts`
- `scripts/seed-dev-cinema-watches.ts`
- `scripts/seed-dev-community-mentions.ts`
- `scripts/seed-dev-community-polls.ts`
- `scripts/seed-dev-community-spaces.ts`
- `scripts/seed-dev-creators.ts`
- `scripts/seed-dev-feed-discovery.ts`
- `scripts/seed-dev-following.ts`
- `scripts/seed-dev-genre-communities.ts`
- `scripts/seed-dev-genre-polls.ts`
- `scripts/seed-dev-group-watch-plans.ts`
- `scripts/seed-dev-keyword-communities.ts`
- `scripts/seed-dev-milestone-badges.ts`
- `scripts/seed-dev-movie-opinions.ts`
- `scripts/seed-dev-multi-watch.ts`
- `scripts/seed-dev-og-pip.ts`
- `scripts/seed-dev-pick-journey.ts`
- `scripts/seed-dev-picker-groups.ts`
- `scripts/seed-dev-popcorn-catch.ts`
- `scripts/seed-dev-private-communities.ts`
- `scripts/seed-dev-profile-highlights.ts`
- `scripts/seed-dev-rating-sources.ts`
- `scripts/seed-dev-referral-watch.ts`
- `scripts/seed-dev-rewatch-reflections.ts`
- `scripts/seed-dev-topic-communities.ts`
- `scripts/seed-dev-trending-markets.ts`
- `scripts/seed-dev-trending-show-friends.ts`
- `scripts/seed-dev-watch-avatars.ts`
- `scripts/seed-dev-watch-plan-dates.ts`
- `scripts/seed-firebase-local.ts`
- `scripts/seed-home-community-preview.ts`
- `scripts/seed-local-avatars.ts`
- `scripts/seed-notification-paging-local.cjs`
- `scripts/seed-runtime-auth.cjs`
- `scripts/shorten-referral-codes-local.ts`
- `scripts/slack/notify-ci.cjs`
- `scripts/start-runtime-benchmark.cjs`
- `scripts/test-community-polls-e2e.ts`
- `scripts/test-community-rating-pairs-local.ts`
- `scripts/test-community-reply-digests.ts`
- `scripts/test-community-spaces-local.ts`
- `scripts/test-group-watch-plans-e2e.ts`
- `scripts/test-guest-games-local.ts`
- `scripts/test-popcorn-catch-local.ts`
- `scripts/test-popcorn-challenges-local.ts`
- `scripts/test-popcorn-firestore-local.ts`
- `scripts/test-private-communities-e2e.ts`
- `scripts/test-referrals-e2e.ts`
- `scripts/test-runtime-auth.cjs`
- `scripts/test-runtime-benchmark.cjs`
- `scripts/test-runtime-startup-config.cjs`
- `scripts/test-watch-plans-e2e.ts`
- `scripts/verify-chat-cost-local.cjs`
- `scripts/verify-firebase-local.cjs`
- `scripts/verify-prisma.ts`

### Backend catalogue maintenance

- `src/scripts/assertDevelopmentDatabase.ts`
- `src/scripts/auditUsernames.ts`
- `src/scripts/backfillChatIdentities.ts`
- `src/scripts/backfillMovieCollections.cjs`
- `src/scripts/backfillMovieRecommendationMetadata.ts`
- `src/scripts/benchmarkWatchRatingJourneys.ts`
- `src/scripts/create_postgres.sh`
- `src/scripts/devActivitySeedSafety.ts`
- `src/scripts/localAuthFixture.ts`
- `src/scripts/localAvatarAssets.ts`
- `src/scripts/manageProfileBadge.ts`
- `src/scripts/measureContinueWatching.ts`
- `src/scripts/measureFriendActivityBatch.ts`
- `src/scripts/measureGroupActivity.ts`
- `src/scripts/measureGroupInsights.ts`
- `src/scripts/notificationDatabaseFixtures.ts`
- `src/scripts/prepareAnimeKeywords.ts`
- `src/scripts/refreshAnimeShowVotes.ts`
- `src/scripts/refreshUserTasteProfiles.ts`
- `src/scripts/runAvailabilityAlerts.ts`
- `src/scripts/runSeasonReleases.ts`
- `src/scripts/runTvSync.ts`
- `src/scripts/seedAvatars.ts`
- `src/scripts/seed_db.sh`
- `src/scripts/shortenLegacyReferralCodes.ts`
- `src/scripts/syncTmdbKeywords.ts`
- `src/scripts/syncTopicCommunities.ts`
- `src/scripts/verifyAvatars.ts`

## 18. Source map and maintenance

Repository-local sources checked: app README.md, AGENTS.md, docs/testing.md, docs/firebase-local-development.md, docs/signup-testing.md, docs/fastlane.md, admin-dashboard/README.md and package.json; app scripts and Fastfile entry points; backend AGENTS.md, README.md, package.json, docs/admin-dashboard.md, docs/movie-opinions-fixtures.md and script filenames.

Use repository documentation for feature-specific prerequisites. Also consult docs/architecture.md, docs/flutter-expert-guidance.md, backend TESTING.md and docs/typescript-pro-guidance.md before implementation work. Some long documents contain historical release logs; explicit current repository rules supersede them.

Refresh this guide when package scripts, SDK pins, environment selection, release lanes or local launcher behavior change. The Markdown is the editable source. This reference does not include credentials, production data exports or every possible CLI flag.
