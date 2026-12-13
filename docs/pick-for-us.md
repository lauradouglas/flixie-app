# Pick for me / Pick for us

Updated 26 September 2026. The user approved a guided mood-first overhaul of the
picker, preserving Flixie’s visual system and the existing lower Home entry.

## Journey

1. Choose an experience: Switch off, Feel good, Have a laugh, Get hooked,
   Feel something, Escape somewhere, Be challenged or Get scared. Keep my options
   open is the explicit default. The actual chosen mood reaches the ranking engine.
2. Set up the evening: Just me, With a friend or With a group; streaming or cinema.
   Viewers are searchable and constrained to a scrollable area. Solo works while
   social data loads or fails. Friend avatars preserve their personal borders.
   Streaming with others also offers Together or Separately.
3. Refine your picks is optional: runtime (90/120/150/180/240 minutes, default 120),
   genre, content exclusions, rewatches and eligible rental opt-in. Mood and genre
   remain separate. Exclusion controls do not promise certainty from missing data:
   titles with unknown relevant content are excluded.
4. Results present one film with alternatives, runtime, overview and factual reasons.
   View movie is the fixed solo action; Make a Watch Plan is the social action.
   Social viewers can also open the movie details. The existing plan sheet receives
   the selected friend/group and venue and still requires explicit submission.
5. Show different films excludes every film already returned in this search, up to
   60 IDs, without recording a dislike. If none remain, keep the previous picks and
   offer refinement. Back/Change preferences preserve inputs. A new search after
   editing starts fresh. Retry after a request failure preserves the criteria;
   failure while replacing results preserves the previous shortlist.

The primary action remains reachable while scrolling. At large text sizes the
secondary result actions scroll with content so the footer does not crowd out the
film. Layouts inherit dark/light themes, use app typography and reflow on narrow
phones, tablets and landscape. The flow does not introduce decorative animation.

## Request and compatibility

`POST /recommendations/pick-for-us` still authenticates the viewer server-side.
Neither friendId nor groupId means solo; otherwise exactly one is allowed, with
friendship/accepted membership checked before accessing taste. Groups support
2–12 accepted viewers. Private/unrelated groups are not selectable by arbitrary IDs.

Existing fields/defaults remain unchanged. **New optional field** `excludeMovieIds`
is an array of at most 60 positive safe-integer movie IDs, default `[]`. Both cinema
and streaming exclude them before selecting the shortlist and checking providers.
No database migration, persistent feedback or notification changes are introduced.
Build 70 remains supported. Deploy the additive backend before expecting fresh
shortlists from new clients; the frontend also rejects repeated films from an older
server and retains the previous picks instead of pretending they are new.

The structured UI uses existing mood IDs from `WatchlistMood`. The backend retains
legacy mood aliases and optional bounded `request` text for older clients; this
screen does not add a free-text interpretation promise. Runtime, content, personal
rejections, country and service constraints remain mandatory. This overhaul uses
the existing title-level experience/taste engine, not a new recommendation model.

Together requires an included service for at least one viewer. Separately requires
a shared provider available in every viewer’s country. Rentals are opt-in and only
apply to solo/together streaming; actual availability reasons label paid rentals.
Cinema uses the existing country-specific now-playing catalogue, not showtimes.
The runtime limit excludes adverts and trailers. Provider lookup failures never
count as availability. The bounded existing candidate pools and lookup limits remain.

## Local testing and preview

`test/support/pick_fixture.dart` contains fictional viewers and deterministic
recommendations for widget/Patrol tests. Its film results are UI fixtures, not proof
of recommendation quality; backend tests exercise actual ranking and availability.

For a fully offline **solo** preview:

```sh
flutter run -t tool/preview_pick_journey.dart -d <dedicated-device>
```

This preview has no friends/groups to avoid connecting watch-plan actions. Movie
navigation ends at a labelled preview destination. Actual Flutter screen captures
are in `design/pick-journey-2026-09-26/index.html` (fictional data, no live controls).

Local database fixtures (from FlixieBE):

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-pick-journey.ts --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-pick-journey.ts
```

The guarded script refuses remote targets and identity collisions. Upserts preserve
existing edits. Fictional `dev_pick_casey`, `dev_pick_robin` and `dev_pick_ellis` have
saved services and overlapping watchlists containing local catalogue titles such
as Alien, The Odyssey, Spider-Man and Obsession. Casey/Robin are friends and accepted
members of the private fixture group; Ellis is pending. Profiles do not publish
activity. These are data fixtures, not production logins; no real account credentials
or relationships are created. Availability and catalogue metadata are not fabricated.

## Verification

- 22 widget tests: preserved original picker coverage plus guided mood submission,
  separate filters, alternatives/exhaustion, older-server repeats, failure recovery,
  independent social loading, avatar borders, back navigation, duplicate submission,
  disposal and phone/tablet/landscape at 1.8× text; light theme included.
- One request-contract test checks real service JSON and optional defaults.
- 19 backend controller/ranking tests pass, including new exclusions in both venues,
  exhaustion, input validation and legacy requests without the new field.
- 14 build-70 compatibility checks pass. TypeScript checking passes.
- Dedicated iOS Patrol journey passes: mood → picks → different films → movie →
  app background/foreground → return → revise preferences, with fictional services.
- Static analysis and patch whitespace checks clean. No goldens regenerated.

No production deployment, Android native run or live streaming-provider verification
was performed. The full regression suite was not run.

## Movie-detail navigation fix — 27 September 2026

Home now pushes the routed `/pick-for-us` page on the same shell navigator as
movie details. Previously a root Navigator MaterialPageRoute covered the shell,
so a detail route could open underneath the picker and appear unresponsive.
The focused journey harness now launches the picker through a nested shell and
checks solo and shared alternative detail navigation, including returning to the
selected result. All 23 focused picker tests passed.

## Direct exit — 27 September 2026

The app bar now has a Close picker action at every stage. Close exits the journey
in one tap, including during loading and after repeated changes of preferences.
Back still moves between stages. Direct route entry without a previous page falls
back to Home. All 26 focused picker tests passed, covering close from mood,
evening, results and an in-flight request completing after disposal.

## Empty-result investigation — 10 October 2026

The user reported “No films fit just yet” for Switch off and Keep my options
open, despite saving Netflix, Prime Video, Apple TV, Disney+ and HBO. Their live
account/country and production response have not been inspected.

The backend now excludes watched/rejected/session films before the 300-film
discovery limit, preventing a large viewing history from exhausting the pool.
It also reads fresh regional provider caches across the ranked pool so cached
matches beyond the first 36 films remain eligible. At most 36 candidates still
need provider-service lookups; unknown/stale availability is never assumed.
Missing required viewing settings return an actionable Settings message.
Runtime, mood, content exclusions and rental consent remain mandatory.

Regression fixtures exercise a 300-film history and available films beyond the
lookup boundary. The existing offline fixture accounts and seed instructions
above remain available. The local database was offline during this investigation;
no database data was changed and the phone's live result remains unverified.
These are local backend fixes requiring release before affecting a hosted app.

## Switch-off follow-up — 10 October 2026

The user confirmed Keep my options open returns movies with the same streaming
and 120-minute settings, while Switch off is empty. The GitHub API - Deploy run
38092030341 succeeded for commit 1e0f9c4, including Azure deployment.

Code inspection found Switch off requires reviewed low complexity/intensity/light
weight or an explicit gentle-viewing metadata signal. The editorial catalogue is
empty; only five phrases currently qualify as inferred gentle evidence. This
explains a credible mood-specific empty result, but live candidate metadata has
not been inspected. The 30 focused controller/ranking/experience tests pass.

A decision is pending on clearly labelled nearby suggestions when mood evidence
is missing. Runtime, services, exclusions and rental consent must remain intact;
no automatic mood relaxation has been implemented.

## Nearby Switch off suggestions — 10 October 2026

The user approved clearly labelled nearby suggestions after confirming that Keep
my options open returns films with the same viewing settings. The backend now
tries actual Switch off matches first and fills missing streaming picks with
nearby comedy/family/romance candidates. These genres are retrieval hints, not
evidence of gentle viewing. Each nearby result states “Nearby suggestion — gentle
viewing hasn’t been verified”; the response also explains the fallback. Existing
clients display the returned reasons/message without an app release.

Known horror, heavy, bleak, violent, dark-humour or complex evidence excludes
nearby candidates; horror/thriller/crime/war genres are also withheld. Explicit
content exclusions still require coverage, and time, subscriptions, country,
rewatch/rejection/session exclusions, genre requests and rental consent remain
mandatory. Nearby suggestions require possible matches to be enabled and a
single Switch off/chill intent. Other moods and Watchlist matching remain strict.
The existing 36 lookup budget reserves 12 slots for nearby candidates when needed;
fresh cached exact matches are still considered beyond the live lookup cap.

Focused backend regression tests and TypeScript checks verify the change. The
fictional local picker seed/preview instructions above remain applicable. No
production data was seeded and the change has not yet been deployed or tested
against the live account.

## Broader candidate retrieval — 3 November 2026

User authorised implementation using existing catalogue/taste data, with expanded
testing. Streaming now retrieves candidates through feature-owned backend
`src/services/pickCandidateRetrieval.ts` before the existing mood/taste ranking.
Cinema continues to use the regional now-playing batch.

- Saved titles retain a maximum 500-row allocation. When the combined saved pool
  exceeds 500, reserve up to 100 rows for films saved by multiple viewers and split
  the remaining capacity equally between viewers. Each query applies exclusions,
  runtime, language and requested genres before its limit. Overlapping or empty
  allocations are not refilled with another viewer's large list.
- Up to 300 additional taste rows are split equally between viewers, then between
  their available director, cast, keyword, genre and collection sources. Each
  source uses at most four positive affinity IDs (three for genres/collections),
  ordered by confidence-weighted profile score with stable ID tie breaks. Profiles
  already blend recent and long-term signals. A positive score/confidence and a
  long-term signal stronger than the calculator's unrated-watch-only signal are
  required; merely watching a film does not automatically trigger sequel retrieval.
- Taste candidates require TMDB average at least 6 and at least 20 votes. Within
  each source, audience score precedes popularity, giving less popular titles a
  route into the pool. The existing broad discovery allocation remains 300 rows,
  with its 6/50 quality floor, to preserve cold-start coverage. This is a maximum
  1,100 retrieved rows before deduplication, not an unbounded catalogue read.
- Existing GIN indexes cover person/keyword/genre arrays; collections have an
  index. At most three retrieval jobs run concurrently (up to 74 bounded jobs for
  a twelve-person group with all sources and an oversized saved pool). Failed
  reads drain in-flight work and stop issuing new jobs before propagating failure.
- Deduplication preserves internal source provenance. Missing person/keyword
  metadata is not invented. Known CSV genres and base collection IDs remain usable
  when the recommendation metadata record is absent; saved/general discovery
  sources continue to admit titles with incomplete metadata.
- Availability scheduling rotates through shared saves, individual saves, each
  viewer's taste source and general discovery, preserving score order within each
  lane. Each nonempty exact lane gets an initial scheduling opportunity, subject to the lookup budget,
  before an early successful search stops. Duplicate titles are checked once. The 36-candidate
  live lookup budget, three-candidate concurrency, regional provider rules, rental
  consent and reserved nearby Switch off budget remain. Fresh cached candidates
  can still be considered beyond the live budget. Returned films are sorted by
  the existing ranking among the candidates checked; exact fits precede nearby
  suggestions. A bounded search does not establish a global best film.

No new API request fields, explanation codes, schema migration, external discovery,
UI changes or ranking weights were introduced. Retrieval provenance is internal;
it is not a claim that the group likes an actor/director or a new user-visible
recommendation reason. Outcome-quality uplift remains unmeasured.

Validation: 67 focused backend tests pass across candidate retrieval, picker
controller/foundation/ranking, shared experience matching, Watchlist experience and
profile calculation; TypeScript checking passes. Seven retrieval tests include
actual Prisma-generated SQL executed through the existing PostgreSQL adapter in
isolated PGlite: niche films beyond the popular pool, before-limit exclusions,
CSV/collection fallback, strict genre intersection and oversized-list fairness.
Four additional endpoint regressions cover group source opportunities, source-to-result/provider-budget
behaviour, hard constraints/content uncertainty and cross-country service rules.
No assertion baselines were weakened; full regression/native app tests were not run.

### Local taste fixtures

The existing guarded seed now supports `--with-taste`:

```sh
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-pick-journey.ts --with-taste --dry-run
NODE_ENV=development node --env-file=.env.local -r ts-node/register scripts/seed-dev-pick-journey.ts --with-taste
```

Requires the existing local-only environment guard and at least two fixture titles
with genuine director/cast metadata. Adds 8/9 ratings only to fictional Casey and
Robin, preserves existing ratings/settings, marks their cached taste stale, and
keeps Ellis as the pending/sparse viewer. Refuses taste activity if an existing
fixture has public sharing enabled. No real accounts, provider offers or catalogue
metadata are written.

Executed successfully against local PostgreSQL: Casey has Spirited Away and
Spider-Man: No Way Home; Robin has Obsession and The Odyssey. Shared watchlist and
accepted/pending relationships remain. Alien is also saved but currently lacks
person/keyword metadata locally; it remains eligible through saved/general sources.
A read-only smoke check built their profiles from local evidence and ran the actual
retrieval queries: 12 retrieval jobs, 283 unique candidates, 57 with taste provenance,
zero excluded-history titles, 34 ms for ID-only retrieval in one local run. This is not a
production latency benchmark or an end-to-end provider/recommendation quality test.
No production deployment or live provider request was made.

## Curated old/new quality comparison — 3 November 2026

User authorised a curated set of realistic group scenarios to compare old and new
shortlists. Backend fixtures and the real-controller comparison harness are in
`src/services/recommendation/evaluation/`. Run from FlixieBE:

```sh
node scripts/evaluate-pick-quality.cjs
node scripts/evaluate-pick-quality.cjs --strict
```

Generated Markdown and JSON: `output/pick-quality-v1/comparison.md` and
`comparison.json`. Twelve fictional groups each run against compact and crowded
catalogues. They cover contrasting tastes, minority preferences, sparse/new users,
shared/unequal saved lists, rewatch/dislike, service/country constraints, missing
metadata and shared directors without genre overlap. Both arms execute the current
controller, taste calculator and ranker with Prisma-generated SQL in isolated
PostgreSQL/PGlite. Only old retrieval/check order is frozen; this is not a historical
whole-backend replay. No actual account, provider request or database seed is used.

The report shows both shortlists, independently authored 0–3 per-person grades and
rationales, mutually acceptable choices, worst-viewer utility, NDCG@3, explicit
judgement coverage, provider lookup costs and retrieval/check/shortlist stages for
preferred films. Film names are real review aids, while fixture metadata/votes/offers
are synthetic. Unlisted films mean uncertain fit (grade 1), not dislike. The grades
and thresholds are assistant hypotheses, not user-approved taste or measured
customer enjoyment. They should be reviewed without changing labels just to make
the new engine win.

Initial result: all 12 compact cases tie; three crowded cases improve and nine tie
in group utility, with no measured utility regressions or safety violations.
Seventeen of 24 new shortlists meet the provisional goals; seven need review.
Strict mode correctly exits with failure on those unmet goals. Ordinary scenario
checks validate safety and harness correctness; green tests do not imply all
quality goals passed. Good candidates can enter the new pool and still miss the
shortlist: the shared-director case exposes the unchanged ranker's lack of director
scoring. Other flagged cases also need human review of sparse editorial labels.
No ranking weights or product behavior were changed in response to these results.

## Person ranking and broader comparison — approved 3 November 2026

User authorised ranking and stopping improvements, with the original scenario
grades unchanged. Both cinema and streaming now pass existing director/cast
metadata and confidence-weighted profile affinities into ranking. A positive
person preference needs repeated evidence or an explicit favourite (the profile
calculator already supplies two contributions for explicit favourite people).
Single-film associations still aid retrieval but do not receive a positive ranking
bonus; this prevents a weak association displacing better sparse-group options.
Negative person evidence is retained as a bounded soft signal. No new metadata
fetch, schema migration or request field is needed.

Director matches have weight 1 and lead-cast matches weight 0.5. Each category
retains the strongest positive and negative match rather than stacking cast
bonuses; only the first five cast credits contribute, matching taste calculation.
Combined story/person affinity is capped per viewer. The existing weakest-viewer
plus group-average formula, shared saves, previously liked rewatches and mandatory
runtime/content/rejection/mood/provider rules remain.

The availability plan protects the top three scored candidates and compares at
least nine when the pool permits. It also retains an initial source scheduling
opportunity for larger groups, subject to existing budgets. It continues further
when fewer than three offers were found, preserves three-candidate concurrency,
the 36-candidate budget and nearby reservation, and reuses fresh caches. The cost
is more checks: uncached editorial fixtures average 8.75 candidates versus the
previous 4.75 compact / 4.5 crowded. This is not a measured production latency.

Evaluation now has three arms: original retrieval/ranking/stopping, the previous
retrieval-only engine, and the updated engine. Hashes verify unchanged histories,
grades/goals and exact reproduction of both prior arms. Same-grades goals met:
**22/24, previously 17/24**. Against retrieval-only, group utility improves in five
contexts and ties in nineteen; no group-utility regression or safety violation.
The shared-director case now shortlists Arrival and Prisoners in both contexts.

Strict quality mode still fails on three contexts: service restrictions leave no
authored mutually acceptable pick in two contexts, and crowded romance/action has
a 0.041 NDCG ordering regression versus retrieval-only despite unchanged utility
and acceptable-pick count. Grades were not revised to hide these findings.
All 107 focused technical checks and TypeScript checking pass. The full suite,
real-provider latency, native app refresh and production deployment were not run;
no Flutter source was changed. Existing fictional local picker fixtures remain
available. Updated three-arm reports use the existing evaluation command and path.
