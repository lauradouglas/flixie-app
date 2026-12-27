## Movie and TV detail pages

After **Where to watch** comes into view, both pages show a single Flixie
Picks card and link any other matches below it. Tapping any link opens
the native reader. Titles with no matches have no extra section.

Every title selected in a published article qualifies, including titles
outside its four cover posters. In Admin, **Set as subject** also links a
film or show that the article is about. This is useful for a guide to what
to watch after a series, where the series itself is absent from the list.
For the current title, subject matches lead, followed by other mentions.
Each group uses newest publication first. Republishing an edit keeps the
original publication date.

The app reads anonymous summaries from `/picks/links/shows` and
`/picks/links/movies` separately. Film and series IDs can overlap.
Each index is shared for 30 seconds. Pull to refresh clears the relevant
index. An unavailable endpoint leaves the rest of the detail page usable.

For local review, the API's `scripts/admin/seed-show-picks-local.ts`
adds two test articles to a local development catalogue. Open Loki
(show 84958). The guide **What to watch after Loki** should lead the newer
**Five stories that play with time**, which lists Loki fifth. Open either,
return and pull to refresh. See `test/features/flixie_picks/movie_picks_test.dart`
for the phone and tablet journeys.

## Article choices before signup — 13 December 2026

Every native article has **Choose titles from this post**, opening
`/picks/:slug/choose`. Guests can select all/some titles, choose Watchlist or
I've watched for films, and optionally add a score. TV stays in the existing
show/episode flow; this page only adds shows to Watchlist. Reading is public.

Picks owns `PickCollectionStore` (validated two-hour device draft),
`PickCollectionController` (choices, actor binding, save/retry state) and
`PickCollectionService` (existing Watchlist and watch-log APIs). Signup and
sign-in keep their existing authentication/profile/terms requirements and show
`PickCollectionSignupContext`. The router returns only to the pending article
before optional setup; it does not mark setup complete or write any activity.
The reader reviews and explicitly saves after authentication. Existing diary
entries/ratings are kept; unknown watch dates and optional ratings remain null.
An uncertain watch save keeps its original draft ID/payload; retries skip
acknowledged rows. Logout/account mismatch clears account-bound selections.
Drafts expire after two hours and are removed on their next read.

Local UI fixture: `test/features/flixie_picks/support/pick_collection_journey.dart`
uses the bundled Arrival/rewatch article, fictional identity and isolated HTTP.
It covers cancellation, return, optional rating, lost response and retry without
real signup or production writes. The dedicated native journey is
`patrol_test/article_signup_test.dart`. Unit/router checks also cover existing
history, duplicate taps, actor changes, expiry, terms/profile guards and restart.

For real loopback database testing, reuse the guarded/rerunnable
`../FlixieBE/scripts/admin/seed-picks-ratings-local.ts` described above: it provides
fictional PicksFixture/PicksSam, Arrival/Memento scores, a Memento diary entry
and a companion overlap. Open the seeded rewatch article's **Choose titles** on
the local app. Try existing watched Memento, watch-only Arrival, optional score,
Watchlist selections and signup cancellation. The script refuses nonlocal seed
targets and reserved fixture-ID collisions; never run it against production.

The website companion is draft PR12 in `lauradouglas/flixie-corp`: bounded
five-post Home carousel, compact Home Watchlist and tab-based article choices.
Its publication is separate from native/TestFlight distribution.
