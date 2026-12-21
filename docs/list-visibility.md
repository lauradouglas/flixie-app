# Existing list visibility

Open an owned list, then **List actions → Change visibility**. Choose Private,
Friends only or Public and Save. Cancel leaves the saved choice intact; a failed
save keeps the draft for retry. Ownership comes from the membership response,
independent of route edit hints. Existing collaboration and read-access rules
remain in their current API owners.

The app calls `PATCH /users/me/lists/:listId/visibility` with only
`{"visibility":"PUBLIC"}` (or `FRIENDS`/`PRIVATE`). The backend resolves the
authenticated actor and atomically updates an active list with that owner ID.
The response acknowledges `{id, visibility}`. No name, scope, group, permission,
member or item update is performed; there is no schema migration. Deploy the
backend addition before releasing a client using this action.

Immediate writable preview using fictional accounts and catalogue data:

```sh
flutter run -d <development-device> -t tool/preview_list_visibility.dart
```

The preview uses the real list overview, detail, action sheet and controllers
with strict isolated transport. Alien, The Odyssey and Alien: Earth include
overlapping contributors and user-specific badges. The existing guarded backend
`scripts/runtime-movie-list-fixtures.ts` also supplies three privacy variants in
the separately named `flixie_runtime_fixture` database. It refuses remote/other
databases and real accounts. Its benchmark API stays read-only; do not enable
production writes to test this UI.

## Focused checks

```sh
flutter test test/features/movies/movie_list_detail test/features/movies/movie_lists test/movie_list_models_test.dart test/list_preview_cache_test.dart
scripts/test-patrol.sh -d <dedicated-test-device> -t patrol_test/movie_list_visibility_test.dart
# In the backend checkout:
npm test -- src/routes/listVisibility.test.ts src/services/readOnlyListMembership.test.ts
npm run typecheck
```

Checks cover all three saves, Cancel, failure/retry, duplicate taps, non-owner
controls, account/disposal races, preservation of titles/member badges, stale
detail/overview reads, return navigation and bounded sheets at 320px, 430px,
landscape and tablet widths with doubled system text. HTTP tests execute the
production router/service with database I/O mocked. They verify exact write
predicates and fields, denied/no-match responses and strict invalid-body
rejection; they do not claim a production database rollout.
