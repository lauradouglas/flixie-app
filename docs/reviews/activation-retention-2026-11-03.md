# Flixie activation and retention audit — 3 November 2026

## Correction after founder exclusion — 3 November 2026

The user subsequently requested owner exclusion, confirmed iPhone 16 Pro and
completed a live screen challenge. Its single matching anonymous installation is
now excluded by exact distinct ID through the project internal/test filter. All
15 saved report definitions now enable filtering; it is also the project default.
No events were deleted. Do not mistake the still-empty legacy cohort for the
complete filter: the exact-ID condition is a separate project setting.

The original unfiltered figures below are retained as historical evidence and
are superseded by these corrected figures for the same observation windows:

| Measure | Owner excluded |
| --- | --- |
| Screen-active tracked identities | 90 |
| Screen events | 1,175 (514 confirmed owner screen events excluded) |
| Useful action within 24 hours, mature signup cohort | 19/29 (65.5%) |
| Useful action on calendar days 1–7, mature cohort | 2/15 (13.3%) |
| Exact Day-7 screen return, mature cohort | 2/15 (13.3%) |

Custom SQL was rerun with an explicit exact-ID keep-condition. Native queries
also verified zero owner screens with filtering and preserved other-user events.
All other consent, identity, sample-size and public-build limitations still apply.
This covers the verified installation, not unidentified earlier installs, other
devices or website browsers. See docs/analytics.md for scope and maintenance.

## Decision

Prioritise the journey from a successful first action to a useful return on a
later day. Validate it with five willing newcomers using existing functionality
before adding another feature or increasing acquisition spend. Repair measurement
confidence alongside that work. This is an audit and prepared experiment, not a
launched campaign, production change or claim of product-market fit.

## Evidence and definitions

Read-only PostHog project 311417, Europe/London. Main window: complete calendar
days 19 October–2 November 2026. Exact query inputs, SQL and aggregate responses:
[evidence](activation-retention-2026-11-03-evidence.json).

The governed metric catalog returned no definitions. The following are explicit,
exploratory definitions, not approved business metrics. A useful personal action
means `watch_logged`, `watchlist_added`, `rating_added` or `review_created`.
They overlap; never add the separate counts to infer unique activated people.
Website events and passive screens do not qualify. Plans/social actions are
valuable but are outside this narrowly defined personal-use experiment.

| Measure | Observed result | Interpretation |
| --- | --- | --- |
| Screen-active tracked identities | 91 | Not verified unique customers |
| Active on exactly one calendar day | 74/91 | Includes existing members and possible internal use |
| Signup completers | 31 | 34 signup completion events; deduplicated identities |
| Useful action within 24 hours of signup | 20/30 (66.7%) | Signups through 1 November; outcomes observed through 2 November |
| At least one useful action on calendar days 1–7 after signup | 3/16 (18.8%) | Fully observed signups through 26 October |
| Screen return on exact calendar day 7 | 3/16 (18.8%) | Different definition; matching totals do not imply identical users |
| First-day action among the mature week-one cohort | 9/16 | Only 2/9 also had a useful days 1–7 return |
| Website visit → store click within one hour, 31 Oct–2 Nov | 1/1 | Too little data to assess conversion or creative |

The mature 24-hour calculation groups events by PostHog person_id, anchors to
the earliest observed signup completion in this window and checks outcomes
against that timestamp. The SQL keeps 2 November outcome events while limiting
signup entrants to 1 November. The native grouped funnel independently returns
20/30, but its date range also ends 1 November; use the SQL for the fully observed
headline. Exact calendar Day 7 is not “returned at any point during a week.”

Separate native 24-hour funnels for 19 October–2 November returned signup → log
17/31, signup → watchlist 10/31, signup → rating 4/31. These have overlapping
converters and do not give the final day's entrants a complete follow-up window;
they are diagnostics, not the mature headline or a ranking of feature value.

## Three priority obstacles

### 1. Measurement cannot yet distinguish clean customer retention

Confirmed: project settings exclude cohort 283713 when internal/test filtering
is enabled. That cohort currently has **zero members**, with a rule requiring
the person property `$internal_or_test_user = true`. Explicitly filtering these
queries therefore excludes nobody. This does not prove internal traffic exists
or establish its size.

The mobile backend deliberately disables person profiles, replay and account
identification. It sends consented events using SDK identity. A device can cover
multiple accounts, while reinstall/device changes can split one person. Do not
describe this as an account-linked signup funnel or retrospectively label people
from behaviour. Development defaults are silent unless explicitly configured;
release/TestFlight activity may still be present. Do not exclude every TestFlight
user: genuine testers can provide legitimate product feedback.

Action: establish a small verified set of internal test devices with the founder,
then choose a consent-compatible exclusion method and validate its effect before
changing reports. Preserve anonymous analytics and avoid adding emails, account
IDs or person profiles merely to improve reporting. Meanwhile show uncleaned
counts and this limitation beside every baseline.

### 2. First actions are not translating into enough observed repeat use

Confirmed signal: 20/30 take an initial action, but only 3/16 of the mature cohort
take another useful action during days 1–7. This identifies a research priority;
it does not prove a particular screen or missing feature causes churn. Even among
the nine mature identities with an initial action, only two return usefully.

The app already supports diaries, watchlists, optional taste setup and relevant
availability alerts. `TasteHomeCard` appears after saved activity and can be
dismissed. Contextual signup saves the chosen title before optional setup, merges
guest watchlists and preserves title/review/provider handoffs. Do not propose
these capabilities as new work. Availability-action attribution exists locally,
but its event family is absent from the live taxonomy inspected today. Native push
opens alone cannot establish delivery, open rate or useful outcomes.

Action: test whether a newcomer can find their saved history and watchlist again
at the next viewing occasion. Establish what makes them want to return before
adding reminders, streaks, rewards or more navigation.

### 3. Entry paths offer different amounts of setup before useful value

Confirmed in current source: contextual `/signup-journey` supports action-first
routes. The fallback `/onboarding` still has taste, services, picks, favourites,
preferences and communities. Several skips move to the next setup step, while
an invitation can have a direct exit. This is a plausible source of friction,
not an observed usability failure or a proven explanation of historical churn.

Current source is not proof of public-store behaviour. Signup source/campaign
instrumentation is documented as awaiting a future mobile release and is absent
from the inspected live signup schema. Website tracking is separate; no reliable
website → store install → signup identity chain is implemented. Do not compare
campaign cost per activated user using incomplete attribution.

Action: exercise both a general signup and a title-led signup on the actual public
build. Preserve intended destinations and privacy choices. Only simplify the
fallback after observing where people get stuck; avoid another blanket redesign.

## Prepared experiment: log one film, save the next

Status: ready to run; no participants recruited, contacted or observed yet.
Use existing public functionality and voluntary participants. No new feature,
automated messages, paid ads or notification campaign required.

Recruit five English-speaking film/TV tracking enthusiasts who have not used
Flixie. Include both platforms where practical. Keep the public build/version and
entry path in the observation record; do not silently substitute a local build.
Participation is optional; get permission for observation and any recording.
Use their own chosen films and privacy settings; do not request account access.

Uncoached tasks:

1. “Show me how you would keep a record of a film you've seen.”
2. “Find something you might watch next and keep it for later.”
3. “Show me where you would find both of those again.”
4. “When would you next use this, if at all?” Record their words, not a suggested answer.

Allow a maximum of three minutes per task before offering help; record where help
was required. Never imply that saving a rating must record a viewing today.
Do not prompt them to invite friends or enable notifications to complete a task.
At the end ask permission for one follow-up after seven days. Do not send reminders
during the observation period. Ask whether they returned, what they did and why;
participant-reported return is separate from anonymous aggregate analytics.

Observation template:

| Participant code | Build/platform and entry | Log independently | Save independently | Find both again | Help/error point | Expected return occasion | Day-7 reported return/reason |
| --- | --- | --- | --- | --- | --- | --- | --- |
| P01–P05 | Fill at session | Yes/no + time | Yes/no + time | Yes/no + time | Exact action/copy | Verbatim | Not yet observed |

Decision rules chosen for this small qualitative pilot, not statistical thresholds:

- If two people hit the same blocker, reproduce it and prioritise a focused fix.
- Aim for four of five to complete each core task without help. If fewer do,
  fix the repeated friction before spending to recruit more traffic.
- If they can complete the tasks but do not return, investigate their stated
  next-use occasion and competing habit. Do not declare an onboarding win a
  retention win or extrapolate a five-person return rate to the customer base.

Founder allowance: five minutes to identify willing participants, up to twenty
minutes for one observed session, five minutes to review the prepared scorecard
in week one. Schedule remaining sessions over later weeks or use separately
consented assistance; do not assume five moderated sessions fit thirty minutes.
The assistant can prepare and analyse supplied observations but cannot claim
to recruit or observe people without an actual session and authorised contact.

## Acquisition test brief

Prepare two comparable demonstrations for the same enthusiast audience: A shows
recording a watched film and finding it in the diary; B shows saving a next watch
and finding its regional watch options. Keep format, audience, CTA and destination
consistent, and verify the demonstrated functionality in the public build first.
These are hypotheses, not final marketing copy or published creative.

Start with existing organic traffic at £0 additional spend. The current one-person
website sample cannot determine a winner. Track consented landing visits and
store handoffs separately. Do not label clicks as installs, infer downstream
retention by creative without supported attribution, or spend the £20 monthly
budget automatically. Prepare creative for review only after the usability findings
clarify which promise the product consistently fulfils.

## Validation and remaining work

Existing focused tests passed: `flutter test
test/features/authentication/signup_journey_test.dart
test/app/router/bookmark_signup_test.dart --reporter compact` — 34 tests.
They exercise fictional fixtures, handoffs, save/retry, account guards and
responsive variants. They do not establish public-build parity or human usability.
Flutter emitted an existing Swift Package Manager support warning for
flutter_local_notifications; it did not fail the tests.

No application behaviour changed during this audit. No full regression suite,
Patrol reinstall, app refresh, release, production settings change, outreach,
message, advertisement or scheduled task was performed.

Next concrete evidence needed: verified internal device exclusions; public-build
journey observations; five voluntary participant records and their later follow-up.
Recompute complete-cohort counts after those prerequisites, keeping the same
definitions. No ongoing monitoring or future result is implied by this document.

Sources: [PostHog dashboard](https://eu.posthog.com/project/311417/dashboard/1036187),
[internal cohort](https://eu.posthog.com/project/311417/cohorts/283713),
[internal/test filtering documentation](https://posthog.com/docs/data/test-accounts),
[anonymous identities and profiles](https://posthog.com/docs/data/persons).
Source review: router.dart; signup_journey_page.dart; onboarding_screen.dart;
onboarding_footer.dart; taste_home_card.dart; posthog_analytics_backend.dart;
docs/analytics.md; docs/product-ideas.md; existing marketing context v3.
