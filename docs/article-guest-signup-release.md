# Guest article choices — TestFlight candidate205

User authorised internal TestFlight on13December2026. This source restores all
3892 verified build204 inputs and adds the reviewed article chooser/signup flow.
Eleven runtime files and seven test/fixture files are in scope. No backend,
schema, native dependency, artwork or paid-plan change is included.

Guests read posts freely, choose all/some titles, save to Watchlist or mark films
watched with optional ratings and an unknown date. Choices remain on device for
two hours and return after signup/sign-in/profile/terms. Saving stays explicit,
actor-bound, duplicate-safe and retryable, including temporary local write errors.
TV uses Watchlist here and retains existing episode tracking.

69 focused checks and clean analysis passed in the development source. Dedicated
iPhone and doubled-text/light iPad fixture journeys each passed with no failures
or skips. Sixteen native captures were inspected. The full finish review's one
saved-status icon finding is resolved, with a scoped ship verdict. Incumbent
DESIGN.md and sidecar are preserved; ordinary-extension documentation is complete.
The release candidate will be checked again before signing.

Fixtures use the production article/chooser/account/signup presentation with
fictional identity promotion and isolatedHTTP. RealOAuth, physical hardware and
Android were not verified. No real activity or accounts were created by tests.
Native evidence: build/verification/article-choices-20261213 at the working app
root. Distribution/source/artifact receipts live in build/releases/ios/2.0.28-205.
