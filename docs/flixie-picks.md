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
