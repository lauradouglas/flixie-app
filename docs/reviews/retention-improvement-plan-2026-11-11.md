# Flixie retention review and improvement plan

**11 November 2026 | Prepared for Laura | Analysis and proposals only**

Flixie has enough useful functionality to earn repeat visits. My strongest hypothesis is that people do not yet form a clear habit around it: they try something, but the next occasion to use Flixie does not become obvious or valuable enough. The priority is to connect existing capabilities into a repeatable experience, then validate that experience with real people.

The clearest measured problem is the gap after initial use. In the consented analytics sample, **25 of 36 signup identities completed a core personal action within 24 hours**, while **3 of 32 identities with a complete follow-up week completed another core action on calendar days 1-7**. Those are different eligible populations, so they are not successive stages of a single funnel. The figures establish a retention concern; they do not establish its cause.

My recommendation is to focus the next development cycle on one promise: **Flixie helps me choose my next watch and remember the last one, with my people when I want them.** Make the second and third useful visits the product goal. Keep TV, social activity, communities and Pip as distinct paths that can deepen the experience according to what a person actually uses.

## 1. What the evidence says

Live PostHog project 311417, Europe/London; complete calendar days **19 October-10 November 2026**. The confirmed founder installation is excluded. Definitions are exploratory: the governed metric catalog returned no definitions. The adjacent [evidence file](retention-improvement-plan-2026-11-11-evidence.json) contains query inputs, aggregate results and calculation notes.

| Measure | Result | Meaning |
| --- | --- | --- |
| Tracked identities with an app screen | 122 | Consented analytics identities, including guests and existing members |
| Screen activity on exactly one observed calendar day | 104/122, 85.2% | A warning signal, not an 85.2% churn rate; late arrivals have less follow-up |
| Screen activity on two or more observed days | 18/122, 14.8% | Observed repeat screen use across this window |
| Observed signup identities | 36 | First signup observed per identity in the window |
| Core personal action within 24 hours | 25/36, 69.4% | Every entrant has a complete 24-hour window |
| Core personal action on calendar days 1-7 | 3/32, 9.4% | Signups through 3 November, with outcomes through 10 November |
| Screen return on exact calendar Day 7 | 2/32, 6.3% | A narrower return definition than any visit during a week |
| First-day actors in the mature week-one cohort | 22/32 | Initial value is reachable for many observed signups |
| Those first-day actors also acting on days 1-7 | 2/22, 9.1% | The problem persists after an initial successful action |

A **core personal action** is a successful watch log, watchlist addition, rating or review. Adding episode watches, plan creation and friend connection to the return definition still gives 3/32. Provider lookup and choosing a film can also be valuable; they should be measured separately rather than silently changing this baseline.

Across **3-10 November**, 38 identities generated screens; 10 logged a watch, 9 added a rating, 6 added to a watchlist, 6 created a Watch Plan, 3 recorded episode progress and 3 created a review. These groups overlap. There were no newly recorded friend connections in that window; this says nothing about interactions among existing friends. Picker opens were recorded for 3 identities, returned results for 1 and an availability-alert title open for 1. These samples cannot identify a winning or broken feature.

Only **five observed signups** fall in 3-10 November, and only one has a mature follow-up week. The recent experience cannot yet be judged from week-one retention. The earlier owner-excluded review's 2/15 useful returns and today's 3/32 cover different signup cohorts and observation windows; their percentages do not prove deterioration or an effect of recent changes.

### How far these numbers can be trusted

Analytics is optional and uses anonymous SDK identities, with person profiles and account identification disabled. Reinstalling or changing devices can split one person; shared installations can cover multiple accounts. The verified founder exclusion covers one installation, not every possible internal device. These figures describe observed identities, not all downloads or verified unique customers.

Recent screen events span builds **148-164**, with mixed TestFlight flags and missing flag values. Version and build exposure must accompany future comparisons; a false or missing TestFlight flag does not prove public-store distribution. No reliable installation-to-signup chain or notification delivery denominator was established here. Push opens are counts, not an open rate. Public-store parity, actual customer explanations and current production performance remain unverified.

## 2. What is already working in Flixie's favour

The product has several foundations worth preserving:

- **Personal value before a network forms.** Diary entries, watchlists, ratings, TV progress and recommendations work without recruiting friends.
- **A connection between intention and action.** Watch soon preserves a private film priority and already has a small Home cue, watch options and logging. Watchlist opportunity shortcuts surface relevant service arrivals and regional cinema releases.
- **A richer record of watching.** Dates, rewatches, cinema visits, companions and independent opinions give the diary more meaning than a list of titles.
- **Social activity with a purpose.** Picking together, making a plan, logging it and seeing a companion's opinion can form a complete shared experience.
- **A recognisable identity.** Pip, the wordmark and personal borders give the app character. They can support the useful parts of the experience.
- **Considerate reminder rules.** Optional check-ins already require opt-in, a genuine prior habit, at least ten days away and a shared attention budget. They are deliberately a later reactivation mechanism.

Recent work includes Little stories, optional feature discovery, action-led signup, a primary Pick destination, Watch soon, Watchlist opportunities and simplified Watch Plans. **Do not build these again.** Their local implementation, backend availability, TestFlight inclusion and public availability need to be tracked separately. Some feature documents still describe a local-only rollout while later release records describe broader bundles; that requires reconciliation before promising the same experience to everyone.

## 3. The main issues I would address

### Priority 1. A successful first action does not clearly establish the next use

**Evidence:** 22 of the 32 mature signup identities took a core action within 24 hours; only two of those returned for another core action during days 1-7. Source shows useful save/log features, but this is not evidence that people understand when to use them again.

**My assessment:** A watchlist can become a place to deposit intentions and forget them. A diary can feel like work if its value is not visible immediately. Completing profile setup or choosing an avatar can feel finished without creating a future need for the app.

**Improve:** After a successful save, make its future home clear and optionally offer the existing Watch soon action. After logging, show the entry in the diary and offer one optional next action. Preserve the original task and avoid stacking setup, invitations and permission prompts. Teach the destination by showing the saved result, not by adding a longer tour.

**Validate:** Can five newcomers save or log something, close the app, reopen it and retrieve it without coaching? Ask when they expect to need it again, then follow up after seven days without a chase reminder.

### Priority 2. Home can make personal value compete with general discovery

**Evidence in current source:** The optional taste card precedes the main Home composition. A Watch soon cue appears when a priority exists. Trending appears before recommendations and Continue Watching on phones; curated lists, cinema, the picker, community and games follow. Diary access lives under Profile. Watchlist also has a named Home action. Relevant shortcuts already exist.

**My assessment:** The personal cues are a good start, but generic discovery can still dominate someone who has no priority film or active plan. A returning viewer should quickly recognise what matters to them today.

**Improve:** Test a small, state-aware Home order: an invitation or time-sensitive plan when action is needed; otherwise the person's chosen next watch, genuine TV progress or recent diary. Then show a small recommendation selection, followed by broader discovery. Retain a stable route to everything. Never invent updates or hide an empty state behind pretend activity.

This is a change to hierarchy using existing sections. It should not become a new dashboard containing every possible card. Taste setup should remain optional and should not obscure a more useful current action.

**Validate:** Observe whether returning users can identify and complete their intended action within a minute. Measure meaningful actions and later returns alongside card taps.

### Priority 3. The app's breadth can blur its main job

**Evidence:** The discovery hub explains 29 topics. Current general signup offers watchlist, favourites, logging and avatar choices. Recent welcome material leads with picking, while the website also promotes the diary and TV tracking. All are legitimate capabilities; none is yet established as the strongest retention driver.

**My assessment:** People can appreciate the breadth and still struggle to explain why they personally need Flixie next week. The current purpose screen asks what brings someone to Flixie, but its supporting copy centres on building taste and a profile. The user's intended outcome deserves the emphasis.

**Improve:** Keep the existing contextual signup continuation. For general entry, test purpose-led framing around choosing a watch, recording watching or keeping up with a show. Make a useful result the visible completion point. Keep favourites, avatar choice, communities and the full Explore hub available as optional follow-ons. A person should be able to explain their reason for returning in their own words.

The old six-step fallback onboarding described on 3 November is **not a current-source finding**: `/onboarding` now redirects through the current routing/setup rules. Audit the released journeys before prescribing more onboarding work.

### Priority 4. Social value needs a small active relationship

**Evidence:** There are real plan creators, but only five identities recorded a new friendship across the full window and none during 3-10 November. Those are distinct event populations, not a social conversion funnel. Existing plans and friend activity need not create a new friend connection.

**My assessment:** A broad social promise is hard to fulfil when someone's people are absent or inactive. One reciprocal interaction is more useful than a growing invitation count. A broad community catalogue can also spread a small audience thinly.

**Improve:** After personal value, offer one relevant action with one person: share a saved film, choose together, agree a plan or compare opinions after an actual watch. Make accepting and completing that interaction easy, including the existing external invitation path. For communities, concentrate editorial attention on a few active discussions or a weekly film prompt that has someone ready to reply.

**Validate:** Follow the whole path from invitation to acceptance, actual watch log and companion response. Count reciprocated plans and later useful returns. Community comments, replies and plan responses need an instrumentation coverage check before treating the current analytics as complete.

### Priority 5. Recommendation value must be felt through the outcome

**Evidence:** Personalised recommendations, taste feedback, provider context and picker result events exist. The very small live picker sample, together with recent release changes, prevents a trustworthy result-to-choice or choice-to-return conclusion.

**My assessment:** A recommendation feature earns another visit when someone finds a film they want and can actually watch. Repeated setup or many plausible suggestions can still leave them undecided.

**Improve:** Reuse the current picker and recommendation work. Test a short route to a manageable choice, truthful reasons, correct regional availability and an obvious save, Watch soon or plan action. Keep feedback lightweight and let it improve later choices. Prioritise wrong availability, repetition, poor relevance and slow results if observed; do not assume the engine needs replacing.

**Validate:** Ask whether the person would genuinely choose one of the results for that occasion and why. Track successful result, explicit choice, save/plan and later watch log separately. A provider click or a watch log is not verified playback or enjoyment.

### Priority 6. Reminders cannot create the value that precedes them

**Evidence:** Availability alerts and outcome attribution exist; optional Occasional check-ins already have a ten-day absence gate, a fourteen-day optional-prompt interval, stricter diary spacing and one prompt per absence. They cannot explain or repair an early days 1-7 gap by themselves.

**Improve:** First make the destination worthwhile. Use existing, accurate availability, episode and plan notifications under their own controls. Check their end-to-end routing and useful outcomes. Keep Occasional check-ins for later reactivation. Any future early reminder or weekly digest would be a separate experiment with explicit opt-in and coordination with the existing attention budget.

**Validate:** Separate eligibility, attempted send, provider acceptance where available, open, destination and successful action. Compare against an eligible holdout only when the sample supports it. Until then, use small qualitative checks and absolute counts; an opened notification does not establish causal lift.

### Priority 7. Reliability and release consistency can erase the reason to return

**Evidence:** Recent release records include Watch Plan save/review/date corrections. Existing performance reviews are historical and many paths have since changed. This review did not reproduce those earlier issues on the public app.

**My assessment:** Losing a save, an unexpected log date, an unhelpful deep link or unavailable streaming claim can damage trust quickly. More features will not compensate for an unreliable core task.

**Improve:** Verify signup continuation, save/retrieve, diary logging, episode progress, picker choice, plan acceptance/log/review and notification handoffs on the actual candidate build. Include slow connections, expired sessions, interruption, Back navigation, large text and small screens. Measure current useful-content loading before setting a performance repair scope. Preserve drafts and clear success/failure feedback.

### Priority 8. People may already have a habit that Flixie must earn its way into

**Evidence:** Flixie has an existing library-import capability, and the category already offers diaries, watchlists and TV tracking. No customer interviews in this review establish which alternatives people use or why they would switch. Low repeat use could reflect audience fit, an unmet expectation or an established competing habit as well as product friction.

**Improve:** Ask newcomers and lapsed users what they currently do at the same viewing occasion: another app, a streaming service's saved list, notes or a chat with friends. Test a specific benefit against that routine. Offer the existing import path when a person wants to bring their history, after checking supported formats and released availability. Someone should not have to rebuild a large library just to discover whether Flixie helps.

Use separate, truthful demonstrations for choosing tonight's film, keeping a diary and following a show. Carry each promise into a matching first action. Compare useful later behaviour only when source/build attribution supports it; do not rank advertising by downloads alone.

## 4. Design repeat use around viewing occasions

The aim should be useful return at the next relevant occasion. Film viewers need not use Flixie every day; TV viewers and active conversations may have a different rhythm.

| Person and occasion | First useful result | Reason to return | Existing foundation |
| --- | --- | --- | --- |
| Solo film viewer deciding tonight | A film they can watch, saved or prioritised | Their chosen next film and its watch options | Pick, Watchlist, Watch soon, service filters |
| Viewer after a film | A dated entry they can immediately find | Record the next watch and browse memories | Diary, rewatches, ratings, notes |
| TV viewer after an episode | Accurate progress | The next released episode and retained progress | Continue Watching, show pages, episode tracking |
| Couple or friends arranging a night | A shared choice or accepted plan | A plan update, the watch itself, then each person's opinion | Pick together, Watch Plans, companion reviews |
| Community participant | A real reply or worthwhile discussion | A conversation or a new relevant prompt | Existing communities and polls |
| Person who enjoys collecting and Pip | An achievable, relevant activity | Genuine collection progress or a game they enjoy | Curated lists, earned looks, games |

Start with the first two as the broad personal foundation; validate TV as a separate path. Social activity is the strongest differentiation hypothesis to deepen after personal value. Pip and collections can reward enjoyment, but should not require daily app opens, artificial watch logs or watching films to maintain a streak.

In the wider category, Letterboxd already supports diaries, watchlists and watchlist availability alerts; JustWatch already distinguishes shows being watched, not started and caught up. These are established patterns, not evidence of their retention performance. Flixie's opportunity is to make the connected viewing experience feel better and more personal. Sources: [Letterboxd help](https://letterboxd.com/faq/), [JustWatch TV tracking](https://support.justwatch.com/article/what-is-tv-show-tracking). Flixie's own [film diary page](https://www.flixie.co.uk/film-diary) already gives personal memories and solo value a clear place.

## 5. A practical six-week plan

The sequence matters more than the dates. Run one main product change at a time so its effect can be interpreted. The scope bands below are planning estimates, assuming an engineer familiar with these repositories; they exclude store review and waiting for retention cohorts to mature.

| Stage | Work and deliverable | Indicative scope | Exit condition |
| --- | --- | --- | --- |
| Week 1: establish the experience | Reconcile feature/build/backend status; verify the public and candidate journeys; observe five newcomers and, if available, three lapsed users; reproduce shared blockers | 1-2 engineering days plus 5 x 20-minute newcomer sessions and short follow-ups | Known build exposure, current baseline and a ranked list of observed friction |
| Week 2: connect the first result to its next use | Fix repeated blockers; make save/log destinations clear; reuse Watch soon and diary continuation; review general-purpose signup framing | 2-4 engineering days, depending on findings | At least 4/5 pilot participants complete and retrieve their chosen action without help |
| Weeks 3-4: make returning personal | Test Home hierarchy using existing sections, with truthful new/returning/empty states; assess real viewing occasions after seven days | 3-5 engineering days for a bounded Home change, plus cohort follow-up | Core actions remain reliable; users recognise their return action; mature counts reviewed |
| Week 5: deepen one promising path | Choose TV continuation or one-friend plan/opinion exchange using observed demand; fix its specific remaining friction | 2-5 engineering days after scope selection | A complete observed repeat journey, rather than only feature entry |
| Week 6: decide what deserves expansion | Review mature cohorts, interview reasons and guardrails; keep or revise the tested path; prepare matched acquisition demonstrations | 0.5-1 engineering day plus product review | Evidence-backed decision for the following cycle |

Weeks 5-6 can move later if the sample has not matured. No build becomes successful merely because the calendar reaches its evaluation date. Five moderated sessions require roughly 100 minutes before preparation and follow-up; they do not fit into a thirty-minute founder allowance. Use staggered sessions or separately agreed research help if time is limited.

### The three implementation options

1. **Strongest next step: save/log to a useful second visit.** Use the existing Watch soon, diary and Home foundations. Broadest personal usefulness, limited new infrastructure and direct relevance to the measured gap. Dependency: release-status reconciliation and observed task friction. Likely scope: the Week 2 changes plus a bounded Home trial.
2. **TV continuation.** A natural repeated viewing occasion and useful without friends. Dependency: verify progress, released-episode accuracy and the current public path. Tradeoff: a narrower segment and more TV-specific quality checks. Select if interviews reveal an active TV audience.
3. **One-friend film night and opinion exchange.** Strong fit with Flixie's social character and potentially a more distinctive reason to return. Dependency: a responsive pair and reliable invite/plan/log/review handoffs. Tradeoff: additional people and scheduling make activation slower and the sample harder to interpret.

Do not run all three as simultaneous redesigns. Preserve access to the other features while learning which route repeatedly creates value.

## 6. Experiments and success measures

### Experiment A: can the person find their saved value again?

Use five willing newcomers on a recorded public or candidate build. Ask them to keep a record of something watched, save something for later, and show where both live. Close/reopen the app. Avoid telling them which controls to use. Record time, help, errors and their own expected next-use occasion. Obtain permission for observation or recording.

If two participants encounter the same blocker, prioritise reproducing it. Aim for 4/5 to finish their chosen task and retrieval without help. This is a usability gate, not a statistically reliable retention rate. Follow up at seven days without sending an intervening reminder. Separately invite three willing lapsed users to explain what they expected, what they used instead and whether a relevant viewing occasion occurred. This report does not authorise contacting anyone.

### Experiment B: does a personal Home cue help a return become useful?

Compare the existing Home with a bounded reorder or prototype using the person's real saved state. Begin with observed sessions; randomise only when there are enough eligible installations and the exposure can be measured. Record cue eligibility, actual visibility, selection, successful outcome and later useful return. Keep no-data and loading/error states distinct.

Use the current **3/32 days 1-7 core return** as a historical starting point, not a clean control group. An initial working ambition is to reach **at least 6 useful returns in the next 30 mature eligible signup identities** on a consistent released experience. That is a directional product goal, not a promised uplift or significance threshold. Review the actual counts, build mix and interview explanations; do not declare victory from a few extra people.

At the recent observed volume, collecting that cohort may take longer than six weeks. Use interviews and repeated task failures to guide small decisions while waiting; splitting a handful of people across several simultaneous A/B tests would make the results harder to interpret.

### Experiment C: does one shared outcome create another visit?

With willing pairs, observe choosing a title, accepting a plan, logging the actual viewing and independently adding an opinion. Success is a completed reciprocal experience and another useful visit. Invitation shares and account creation alone do not qualify. If scheduling dominates, test the existing simpler film-share or opinion exchange before expanding planning functionality.

### A small retention scorecard

| Measure | Operational definition and use |
| --- | --- |
| Initial core action | Existing four-event definition within 24 hours of observed signup; report numerator/denominator |
| Early meaningful return | Another core action on calendar days 1-7, only for fully observed signup cohorts |
| Later meaningful return | Core action on calendar days 8-28, only once that full period is observable |
| Established repeat use | A useful action on at least two different days in a rolling 28-day window; separate existing members and mature new cohorts |
| TV and social outcomes | Episode progress, plan creation/acceptance/logging and reciprocal opinion outcomes reported separately until coverage is validated |
| Choice quality | Result returned, explicit choice, save/plan, later log and participant-reported satisfaction kept distinct |
| Notification usefulness | Eligible/send/open/action counts with the correct denominator and consent; no claim of playback or causality |
| Guardrails | Save/log failures, lost drafts, loading delays, incorrect availability, opt-outs, duplicate prompts and support complaints |

Agree a stable meaningful-action definition before using a broader metric as a headline. Changing it to include passive browsing would conceal the existing problem. Break out purpose and build where safely supported; do not infer a person's purpose from one noisy click. Do not add account IDs, emails, catalogue IDs or session replay to solve retention measurement. Keep the existing explicit consent and bounded event properties.

The first-open event is documented as awaiting a mobile release and did not appear in the inspected live taxonomy. Retain store downloads, first opens and signups as separate measures until coverage and attribution are verified. Avoid using their ratios as an install-to-signup conversion rate.

## 7. What I would defer

- A broad feature expansion or another introductory tour. The product already contains substantial functionality and discovery content.
- More compulsory taste/profile setup, required friend invitations or notification permission to finish a task.
- Daily streaks, repeated inactivity nudges and reward systems that pressure people to watch or manufacture logs.
- A new weekly email/digest infrastructure before users show demand and existing notification outcomes are understood.
- Spreading community effort across many quiet groups. Start with a few active conversations.
- Scaling paid acquisition before the promised released journey is reliable and there is credible evidence of useful return. Small organic demonstrations can continue; traffic alone will not resolve this gap.
- Reopening historical performance findings as current bugs without reproducing them on the current build.

## 8. Decision for the next cycle

Make **save/log to a useful second visit** the lead project. First confirm what people actually receive, observe where they lose the thread, and fix the repeated friction. Then make the returning Home reflect their own watching intention or history. Use TV and a one-friend exchange as the next two options, chosen from observed demand.

The key question for the next review is: **When someone has another film or TV moment, does Flixie come to mind, and does opening it help?** Downloads, tour completion, collected badges and notification opens support that outcome only when they lead to a useful experience.

## Evidence and implementation references

- [Live PostHog project](https://eu.posthog.com/project/311417), queried 11 November 2026. Exact aggregate results and sanitised query definitions are in the adjacent evidence JSON. Nothing was saved to PostHog or changed in its settings.
- [3 November retention review](activation-retention-2026-11-03.md), including the corrected founder-excluded baseline.
- [Analytics contract](../analytics.md) and [anonymous analytics backend](../../lib/core/analytics/posthog_analytics_backend.dart).
- [Current Home composition](../../lib/features/home/presentation/pages/home_screen.dart), [responsive section order](../../lib/features/home/presentation/widgets/home_tablet_layout.dart), [Watch soon cue](../../lib/features/watchlist/presentation/widgets/watch_soon_section.dart) and [optional taste card](../../lib/features/taste/presentation/widgets/taste_home_card.dart).
- [General signup choices](../../lib/features/authentication/presentation/widgets/signup_purpose_choices.dart), [routing and legacy onboarding redirect](../../lib/app/router/router.dart), [signup regression documentation](../signup-testing.md) and [feature discovery](../feature-discovery.md).
- [Existing library import](../library-import.md), with supported formats and handoff limitations.
- [Product idea and release history](../product-ideas.md), particularly 3-8 November retention, reminders, first-open, Watch soon, Watchlist opportunities, navigation and Watch Plans entries.
- [Backend Watch soon](../../../FlixieBE/docs/watch-soon.md), [Watchlist opportunities](../../../FlixieBE/docs/watchlist-opportunities.md) and [return-reminder rules](../../../FlixieBE/docs/return-reminders.md). Rollout statements in these documents are historical evidence and require reconciliation with newer releases.
- Existing local screenshot references inspected: Watch soon Home, profile empty state, signup purpose and Little stories. The signup capture's exact copy differs from current source, so source governs the copy assessment. These are fixtures/captures, not observations of real customer behaviour. A connected development app lacked the Flutter Driver extension; no live full-app walkthrough or new device benchmark was completed.

No application behaviour, database, notification preference, campaign, deployment or release was changed. No user was contacted. Proposed changes remain proposals until selected for implementation. No regression suite was run for this documentation-only work.
