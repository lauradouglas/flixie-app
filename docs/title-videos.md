# Automatic interviews and extras

Implemented on 11 December 2026 for movie and show detail pages. At the user's
subsequent request, backend `9cbc6ccc172e9184e109d6677456b730e99cbb66` was deployed
through [48796167123](https://github.com/lauradouglas/FlixieBE/actions/runs/48796167123).
Live movie/show routes returned 8/8/3/8/7 matches for The Odyssey, Alien, Coherence,
The Vast of Night and Severance, plus the expected empty/invalid responses.
Signed TestFlight 2.0.19 (195) was accepted at 14:09:51 UTC and distributed
internally at 14:54:46. API readback confirms VALID / IN_BETA_TESTING and existing
group access. Evidence: `build/releases/ios/2.0.19-195/`. The presentation correction
described below is uploaded as build 196, accepted at 15:37:33 UTC. Apple
processing and internal availability are pending; see `build/releases/ios/2.0.19-196/`.

The optional **Interviews & extras** rail follows movie trailers or the show's
season overview. It loads after core title content, opens the existing in-app
YouTube player and disappears entirely when the API returns no accepted videos,
is unavailable or is not yet deployed. Analysis and season-specific videos retain
a small Spoilers label. Every video keeps its title and thumbnail visible and
plays on the first tap, per the user's 11 December correction. Cards now match
the neighboring trailer width, fill their thumbnail frame and place duration on
the image, with one publisher line underneath the full title.

## Matching

The backend searches for the specific TMDB title, with year context for common
names, and checks the candidates' full YouTube metadata. It requires an approved
publisher channel ID or an existing title-linked TMDB extra, explicit title
association, and an interview, cast-game, making-of or analysis format. Short or
ambiguous names require credited participants. Description evidence can establish
the film connection even when the displayed video title omits it.

The Royal Court Matt Damon/Anne Hathaway example was checked through the real
YouTube API: its description explicitly mentions an early screening of The
Odyssey and its original publisher ID is approved, so the actual candidate passes.
This does not guarantee YouTube search will return it on every request.

Trailers, full uploads, unrelated actor appearances, known conflicting sequels,
unavailable/non-embeddable videos, age restrictions and regional blocks are
excluded. Older publication dates and low view counts do not disqualify a video.
Results never fall back to unrelated celebrity content or get padded to eight.
Metadata rules are deliberately conservative; this is not a guarantee that every
match is correct, that every good video is found, or that every spoiler is detected.

## Free discovery and limits

Uses the existing server-side YouTube API key and existing hosting/cache. No
paid AI, search provider or paid fallback is added. Up to two searches run for a
new title/region, with 80 searches per Pacific day per backend process and no
search pagination. Google enforces the project-wide quota across processes and
restarts; the process counter is an additional guard, not a distributed meter.
YouTube currently includes 100 daily search calls by default; see Google's
[quota documentation](https://developers.google.com/youtube/data/determine_quota_cost).
The feature stops new discovery when quota is exhausted rather than buying more.

Accepted results are shared for three days; empty matches for six hours.
Already-cached results remain usable when discovery quota is exhausted. Movie,
show and region identities have separate cache keys. Existing infrastructure and
network costs still apply. No billing settings or quota increases were changed.

## Live sample and validation

The production client, identity loader and selection service were exercised
against live public metadata without database writes. GB results on 11 December:

| Title | Accepted | Examples |
|---|---:|---|
| The Odyssey (2026) | 8 | WIRED cast questions, BBC Radio 1, LADbible, New Rockstars |
| Alien (1979) | 8 | Bobbie Wygant archive interviews, BFI Ridley Scott conversation |
| Coherence (2013) | 3 | Emily Foxler/Hugo Armstrong interview, Jim Byrkit making-of questions |
| The Vast of Night (2019) | 8 | Letterboxd, FOX 5, HeyUGuys, Prime Video one-shot commentary |
| Severance | 8 | BuzzFeed cast quiz, Variety conversation, GQ biggest moments |

The automatic Odyssey shortlist did not include Royal Court; the separate exact
candidate check above confirms admission, not automatic retrieval. These are
purposeful smoke tests, not measured precision/recall or full playback reviews.
The safe automatic sample is [recorded here](research/title-video-automatic-sample-2026-12-11.json).

37 focused Flutter checks cover parsing, anonymous requests, empty hiding,
nonblocking core loads, old-response rejection, correct video taps, spoiler
reveal, responsive layouts and existing detail/player behaviour. 20 focused
backend checks cover matching, source identity, availability, quota, cache and
routes. TypeScript typecheck and focused Dart analysis passed.

Four component renders were inspected at phone, small phone with 2x text,
landscape and light tablet sizes. The independent finish review returned `ship`
for this component scope. These network-disabled widget renders verify thumbnail
fallbacks, not successful network image loading or physical device playback.
No development Flutter app was connected for hot reload.

## Local fixtures

From `../FlixieBE`, use the guarded script after starting the existing local
PostgreSQL instance. It only seeds public disposable metadata, with no users or
activity. The five representative title fixtures are rerunnable; the script
refuses a remote database and requires a live sample no older than three days.

```sh
node -r ts-node/register scripts/check-title-videos-live.ts
NODE_ENV=development USE_LOCAL_DATABASE=true node -r ts-node/register scripts/seed-dev-title-videos.ts --dry-run
NODE_ENV=development USE_LOCAL_DATABASE=true node -r ts-node/register scripts/seed-dev-title-videos.ts
```

Add `--empty` to seed the same five titles with zero matches for the hidden-state
check. Restart the local backend after changing persisted fixtures so an existing
in-memory result cannot mask them. Dry-run validated all five fixtures; no local
database fixture write was attempted because PostgreSQL was not listening.

Backend implementation and route details: [backend guide](../../FlixieBE/docs/title-videos.md).
