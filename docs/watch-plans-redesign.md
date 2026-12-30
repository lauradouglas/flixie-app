# Watch Plans · local implementation review

27 December 2026 · Flutter, FlixieBE and flixie-corp · Local working copies only

## Try a film night

1. In Device Hub, open Flixie Profile Patrol. The debug entry point starts as Maya on Alien. Choose **Watch with someone**, pick Jamie, continue, optionally add a date, place or note, and tap **Invite Jamie**. The host sees a pending reply. A single film skips the poll.
2. Open [Jamie’s local plans](http://127.0.0.1:4213/review/jamie) on this Mac. Refresh if already open. Choose **View plan** on the new invitation. Join, suggest a different day, or decline. Reopen the plan as Maya to see the reply and confirm agreed details.
3. Use **Plans** for polls, a night with no film yet, one or more people declining, and past viewings. The preview’s account tab switches among four fictional profiles. The theme tab changes the Flutter theme. The same database backs [Maya](http://127.0.0.1:4213/review/maya) and [Robin](http://127.0.0.1:4213/review/robin) in separate browser tabs.
4. On an eligible plan with a selected film choose **Already seen**. Today is selected locally. Choose a rating or leave it empty, change the date or add details if needed, then save. Only that person’s entry changes. **Log my watch** retains the detailed editor. A shared watch leaves Upcoming and stays available to others to log or mark missed. A separate viewing stays on the other person’s calendar.
5. In a phone browser open The Odyssey or Obsession. The poster and name lead to the matching film. The local catalogue has a trailer for The Odyssey and none for Obsession. The latter still has a real poster. The website uses the existing movie trailer player and validates metadata. The native ticket and poll retain the existing film links and player.

For the offline gallery, open `index.html` in the local review ZIP or `output/watch-plans-review/index.html` in the original app checkout. Generated captures are kept out of Git. It contains 38 new Flutter widget captures, 22 new browser captures, 16 earlier views and one iPhone simulator capture. Toggle light mode for paired screens. The iPhone capture shows the actual local debug target. Browser captures use Chrome. Widget captures use real app components with fixture transport.

## What changed

- The film page, Watchlist and Pick for Us feed a preselected film into the unified experience. The hub also supports a shortlist or choosing people and a date first. The audience picker keeps selections and badge borders. The send step supports safe retry. New invitees require a deliberate action.
- The organiser still confirms an arrangement. Pending replies do not grant consent or block the remaining confirmed group. Proposals survive changes to the film options. Clearing all picks means abstaining. A decline removes active votes and consent, preserves history and stops reminders. Rejoining requires current consent. A solo copy is separate.
- A private future invitation has a redacted browser preview and a signed-in response. No friendship is created. The link is held in the URL fragment until the page removes it. A tab retains the intended reply for up to 30 minutes. A date suggestion opens a separate editor after joining. The recipient must submit the final change.
- Only the initiating account saves a viewing. Unknown dates remain unknown. Opted-in scores alone contribute to shared averages. The full editor retains private notes and attendance. The quick editor makes no report for anyone else. A new night starts with eligible friends and no automatic send, inherited votes or date.
- Phone web tasks fill the visible viewport and follow keyboard changes. The ticket’s redundant close footer disappears on a phone. Desktop and tablet dialogs remain centred. Native choices use bounded bottom sheets. The boards guided hierarchy, spacing, portrait art and status. Actual film names and people replace illustrative content. Existing theme tokens, badges and Manrope remain in use. The preview tabs are local tooling only.

## Contract and release considerations

The existing users.WatchPlan JSONB table and diary relations suffice. No migration was added. Production data, remote branches and deployment settings were untouched. The local database reported row-level security enabled on WatchPlan. A separate audit of grants for every database role remains outside this check.

Ordinary one-to-five-film plans retain v1. Film-later drafts explicitly use version 2 with an empty movies array. They remain v2. New readers opt in using `Accept: application/json; plan-version=2`. Old list and detail readers exclude flexible v2 drafts. Build 237 can still open v2 plans with a TV show. Historic direct and group requests retain their routes. One revocable link can be live per eligible plan. It expires after seven days and admits one response. Replacement invalidates the prior link. Only a digest of the random secret is stored. Audience capacity is the host plus 20. Existing groups and already-arranged recordings cannot issue these links. Limits are per process and need a shared store for fleet-wide enforcement. Keep request and response body capture disabled on token routes.

The local integration uses the 27 December main revisions of flixie-app (`ddc4c3fc`), FlixieBE (`7191317`) and flixie-corp (`f9ad213`). It preserves the current API's batched notifications, identity checks and paged reads. The website uses the shared audience directory and fetches group membership on selection. Upgrade all readers including workers before new writes. Enable the web response path before distributing native sharing. Preserve compatible readers if rolling back. No rollout was performed.

Analytics use the existing opt-in gates. The watch_plan_ events cover created, invite_preview, accepted, voted, scheduled, logged, completed and repeated. Preview indicates an open, never delivery. Completion reflects the last observed personal save and can miss other completion paths. Native events use plan type, source and audience size buckets. Website events retain the existing page and campaign categories. No raw invitation, plan, film or participant IDs, diary content or free text are added to these events. Counts cannot reconstruct a cross-account funnel.

## Focused checks during development

| Check | Result |
| --- | --- |
| Initial focused baselines | 41 Flutter, 31 backend and 20 web checks passed |
| Reproduced before the fixes | Two backend assertions failed for declined votes and lost arrangement proposals. Both pass now |
| Final Flutter | 269 passed, including day-only dates, early logging, recovery, declines, responsive widgets and movie actions. Dart analysis clean |
| Device | One Patrol test passed on the dedicated iOS 27 simulator. It covers the real movie action through selection and a single invite with fixture transport. The later rating shortcut is covered separately by Flutter and browser tests |
| Backend | 40 tests passed and TypeScript compiled. Guarded Express and PostgreSQL checks passed with synthetic identities, suppressed push and local writes only |
| Website | 49 plan and app checks plus 63 mobile, title, diary, picker and watch-log checks passed. TypeScript compiled |
| Chrome | Redacted guest preview, refresh, cancelled and resumed simulated sign-in, no early claim, explicit vote, agreement, confirmation, calendar date, private log, same-day rating, repeat, film-later draft, share and revoke passed |
| Display | A 390 px full-screen ticket, 320 px phone, 844 × 390 touch landscape, 768 px tablet, 1140 px desktop and 175% landscape text were checked. Both catalogue JPEGs decoded at 342 × 513. Both movie links navigated correctly. A valid trailer opened its matching player with streaming blocked. All gallery images decoded offline at 390 and 1240 px |

Together the backend and local HTTP tests covered unauthenticated and wrong-account requests, membership, blocks, stale changes, duplicate creation and log retry, concurrent claimants, expiry, revocation, rate limiting, v1/v2 paging, shared rating consent, additional invitees, host departure, partial and full declines and solo-copy history. One browser test saved 8 with an unknown date for one participant and 9 today for the other. It verified the two entries and unchanged original date.

### Reproduce the focused checks

Run from the named repository roots in zsh. Set `TEST_SIMULATOR_UDID` to a dedicated device for Patrol, which reinstalls the app. For the browser test set `PLAYWRIGHT_MODULES` to the local node_modules directory containing Playwright.

```sh
# flixie-app
dart analyze lib/features/watch_plans/presentation/pages/unified_watch_plans_page.dart lib/features/watch_plans/presentation/sheets/unified_plan_sheets.dart lib/features/watch_plans/presentation/sheets/plan_link_sheet.dart lib/features/watch_plans/presentation/widgets/plan_ticket.dart lib/features/watch_plans/presentation/widgets/unified_plan_composer.dart lib/features/watch_plans/presentation/utils/plan_analytics.dart lib/features/watch_plans/models/unified_watch_plan.dart lib/features/watch_plans/data/unified_watch_plan_service.dart lib/features/movies/presentation/pages/movie_detail_screen.dart lib/features/movies/presentation/widgets/watch_request_sheet.dart lib/features/watchlist/presentation/watchlist_action_flow.dart lib/core/api/api_client.dart lib/core/analytics/flixie_analytics.dart tool/render_unified_plans_test.dart lib/features/watch_plans/presentation/widgets/shared/plan_summary_rows.dart lib/features/watch_plans/data/unified_plan_reminders.dart test/features/watch_plans/quick_invite_journey.dart test/features/watch_plans/quick_invite_test.dart patrol_test/quick_plan_test.dart test/watch_plan_friends_loading_test.dart test/analytics_controller_test.dart lib/features/movies/presentation/widgets/rewatch_log_sheet.dart test/features/watch_plans/unified_plan_logging_test.dart tool/preview_watch_plan_journeys.dart
flutter test --no-pub test/features/watch_plans test/{watch_plan_friends_loading,watch_plan_reminder_policy,watch_plan_date_only,watch_plan_back_navigation,pick_for_us,movie_watch_plan_choice}_test.dart tool/render_unified_plans_test.dart test/analytics_controller_test.dart test/features/movies/{movie_detail_action_flow,tablet_movie_detail}_test.dart test/movie_detail_loading_test.dart -r expanded
DEVELOPER_DIR=/Applications/Xcode-27.1.app/Contents/Developer scripts/test-patrol.sh -d "$TEST_SIMULATOR_UDID" --target patrol_test/quick_plan_test.dart

# FlixieBE
npm test -- src/services/{watchPlanPolicy,futurePlanInvite,unifiedPlanLogPrompts,unifiedWatchPlanNotifications,unifiedPlanActualWatch,watchPlanSchedule}.test.ts
./node_modules/.bin/tsc --noEmit --pretty false
NODE_ENV=development USE_LOCAL_DATABASE=true ./node_modules/.bin/tsx scripts/test-unified-watch-plans-e2e.ts

# flixie-corp/flixie
node --import tsx --test scripts/check-{plans-page,watch-plans,plan-creation,web-app}.test.*
node --import tsx --test scripts/check-{mobile-tasks,mobile-title,diary-home,watch-log,web-social-picker}.test.*
./node_modules/.bin/tsc --noEmit --pretty false
node scripts/preview-plans-fixture.mjs

# FlixieBE, with the isolated website fixture running on port 4202
NODE_PATH="$PLAYWRIGHT_MODULES" NODE_ENV=development USE_LOCAL_DATABASE=true ./node_modules/.bin/tsx scripts/test-plan-browser-local.cjs
```

### Reopen the interactive preview

The test-only service binds to 127.0.0.1 on port 4213. It seeds 12 examples and preserves edits across restarts. Authentication in this preview is simulated. Its actor header is confined to this standalone service. It exposes only the named fictional accounts. Never publish this service. The local artwork directory is optional. Two public catalogue JPEGs were cached for this run. Absent local art falls back to the normal catalogue path.

```sh
# flixie-corp/flixie
node scripts/preview-plans-fixture.mjs --build-only
# FlixieBE
NODE_ENV=development USE_LOCAL_DATABASE=true ./node_modules/.bin/tsx scripts/preview-watch-plan-journeys.cjs
# flixie-app in a separate terminal with the test simulator booted
DEVELOPER_DIR=/Applications/Xcode-27.1.app/Contents/Developer flutter run --debug -d "$TEST_SIMULATOR_UDID" --no-pub -t tool/preview_watch_plan_journeys.dart --dart-define=API_BASE_URL=http://127.0.0.1:4213/__plan_api --dart-define=LOCAL_PLAN_PREVIEW=true
```

The default Xcode asset compiler stalled. Retrying with Xcode 27.1 produced a passing Patrol build. The interactive session used that local simulator runner with the separately assembled debug assets for the preview entry point, launched with Flutter’s --use-application-binary option. The preview uses real movie and Watch Plans screens, a restricted seven-film catalogue, test-only account controls, and a local representation of related services. It omits unrelated app routes, including the full profile, chat and diary screens. Personal log writes use the real local backend. The preview does not exercise production identity providers. The local PostgreSQL driver emitted a concurrent-query deprecation warning. No test failed because of it.

Live sign-in providers, actual push or share delivery, third-party video playback, real calendar writes, physical devices and VoiceOver/TalkBack remain unverified. These results describe the focused checks before local integration. The integration checks use `scripts/test-regression.sh` for Flutter, `npm run test:ci` for the backend, and `tsc --noEmit` and `npm run check:web` for the website. No remote CI workflow was started.

## Files changed for this work

Paths are relative to each checkout. Generated captures and test build products are separate. This inventory covers the Watch Plans work. The original local product journal remains outside Git.

### flixie-app

```text
docs/analytics.md
docs/product-ideas.md
docs/watch-plan-shared-recaps.md
docs/watch-plans-redesign.md
lib/core/analytics/flixie_analytics.dart
lib/core/api/api_client.dart
lib/features/movies/presentation/pages/movie_detail_screen.dart
lib/features/movies/presentation/widgets/rewatch_log_sheet.dart
lib/features/movies/presentation/widgets/watch_request_sheet.dart
lib/features/watch_plans/data/unified_plan_reminders.dart
lib/features/watch_plans/data/unified_watch_plan_service.dart
lib/features/watch_plans/models/unified_watch_plan.dart
lib/features/watch_plans/presentation/pages/unified_watch_plans_page.dart
lib/features/watch_plans/presentation/sheets/plan_link_sheet.dart
lib/features/watch_plans/presentation/sheets/unified_plan_sheets.dart
lib/features/watch_plans/presentation/utils/plan_analytics.dart
lib/features/watch_plans/presentation/widgets/plan_ticket.dart
lib/features/watch_plans/presentation/widgets/shared/plan_summary_rows.dart
lib/features/watch_plans/presentation/widgets/unified_plan_composer.dart
lib/features/watchlist/presentation/watchlist_action_flow.dart
patrol_test/quick_plan_test.dart
test/analytics_controller_test.dart
test/features/watch_plans/quick_invite_journey.dart
test/features/watch_plans/quick_invite_test.dart
test/features/watch_plans/unified_plan_logging_test.dart
test/watch_plan_friends_loading_test.dart
tool/preview_watch_plan_journeys.dart
tool/render_unified_plans_test.dart
```

### FlixieBE

```text
docs/unified-watch-plans.md
scripts/preview-watch-plan-journeys.cjs
scripts/seed-dev-unified-watch-plans.ts
scripts/test-plan-browser-local.cjs
scripts/test-unified-watch-plans-e2e.ts
src/routes/index.routes.ts
src/routes/planInviteLimits.ts
src/routes/unifiedWatchPlans.routes.ts
src/services/futurePlanInvite.test.ts
src/services/futurePlanInvite.ts
src/services/unifiedWatchPlanService.ts
src/services/watchPlanPages.ts
src/services/watchPlanPolicy.test.ts
src/services/watchPlanPolicy.ts
```

### flixie-corp

```text
flixie/docs/web-app.md
flixie/scripts/check-plan-creation.test.ts
flixie/scripts/check-plans-page.test.tsx
flixie/scripts/preview-plans-fixture.mjs
flixie/src/web/HomeFeature.tsx
flixie/src/web/PlanFilmSearch.tsx
flixie/src/web/PlanInvitation.tsx
flixie/src/web/PlanParticipation.tsx
flixie/src/web/PlansPage.tsx
flixie/src/web/WatchPlanComposer.tsx
flixie/src/web/WatchPlans.tsx
flixie/src/web/WebApp.tsx
flixie/src/web/actions.tsx
flixie/src/web/api.ts
flixie/src/web/models.ts
flixie/src/web/plan-participation.css
flixie/src/web/planSelection.ts
flixie/src/web/watchPlanCreation.ts
flixie/src/web/watchPlanPresentation.ts
flixie/src/websiteAnalytics.ts
```
