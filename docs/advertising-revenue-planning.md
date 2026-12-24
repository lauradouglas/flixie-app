# Flixie advertising exploration — 19 December 2026

**Fresh website evidence added later on 19 December:** The user authorised a
signed-in Search Console check. Latest complete 28 days, 20 November–17 December,
show **519 clicks / 40,857 search impressions**, versus 117 / 5,055 previously.
At explicitly hypothetical page-depth, delivery and RPM assumptions, that SEO
traffic supports roughly **£0.39–£8.01 per 30-day equivalent**, with a £2.67
working illustration. This is potential gross revenue, not realised earnings.
Film pages receive 330 page-level clicks; Picks articles 38. An article-only
trial would reach a much smaller audience than the all-SEO model. Full dates,
page titles, source export and arithmetic are in
[the current SEO income assessment](seo-traffic-ad-revenue-2026-12-19.md).
The earlier statement below about Search Console not being retrieved applies
to the initial assessment only and is superseded by this follow-up.

Discussion and planning only. No ad integration, sponsor outreach, tracking
change, paid entitlement, campaign or deployment is authorised. Preserve the
user's earlier requirement for good-quality advertising rather than “ropey” ads.
The user explicitly highlights existing website SEO clicks: anonymous public
readers are a separate revenue opportunity alongside returning app members.

## Evidence and limits

Read-only PostHog project 311417 queries cover 19 November–18 December 2026,
the latest 30 complete days at this assessment. All queries explicitly set
`filterTestAccounts: true`, applying the existing internal/test and confirmed
founder-installation exclusions. These are consenting anonymous installations
or browser identities, not verified people, registered accounts or total MAU.
Do not add native and browser identities to claim a deduplicated audience.
The connection lacks `data_catalog:read`, so an approved catalog definition
could not be checked. The following are exploratory, noncanonical aggregates.

| Observed measure | Result |
| --- | ---: |
| Native identities with at least one `$screen` event | 47 |
| Native `$screen` events | 1,458 |
| Website identities with `website_page_viewed` | 10 |
| Recorded website page views | 28 |

Native screen-event totals include Home 267, Movie Detail 207, Search 157,
Show Detail 76, Profile 76, Watchlist 42 and Social 38. Splash contributes
263 events and the generic Flixie label 92; neither is ad inventory. A screen
event does not establish that a user scrolled to an ad or that an ad was filled,
shown, viewable or billable. These totals support investigating discovery
surfaces before Social; they do not establish session frequency or ad revenue.

Typed query inputs: `query-trends`, range above, `interval: day`,
`trendsFilter.display: ActionsTable`, separate `$screen` and
`website_page_viewed` series with `math: dau` (period-unique aggregate) and
`math: total`. Screen breakdown uses event property `$screen_name` with
`breakdown_limit: 25`. Events, properties and values were verified with
`read-data-schema` before querying.

Website analytics requires consent and has bounded instrumentation. The small
PostHog browser sample is not total website traffic. The previous Search Console
audit recorded 274 clicks / 22,661 impressions over 6 November–3 December;
these are historical figures, not a refreshed December 19 report. No current
Search Console totals were retrieved in this assessment. A search impression
is not a visit; a search click is not necessarily a unique visitor, registration
or monetised pageview. Existing search traffic can create ad inventory without
an app install or signup.

Sources: [PostHog project](https://eu.posthog.com/project/311417),
[analytics contract](analytics.md), and the earlier acquisition audit in
[product ideas](product-ideas.md).

## Proposed placements, pending selection

| Surface and journey | Candidate placement | Reason and boundary |
| --- | --- | --- |
| App Home: browsing for something to watch | One labelled Sponsored card after the first substantial discovery section | Keep personal continuation, diary and immediate actions first. Separate paid content from organic taste-based recommendations. |
| App Search/discovery: exploratory browsing | One full-width sponsored card after roughly 8–12 organic results, only when enough results exist | Avoid exact-title retrieval, the search field, empty/error results and ads resembling ordinary results. Position needs testing. |
| Movie/show details: evaluating a title | One card below useful synopsis/provider/core action content | Preserve Save, Log, Rate and real Where to watch information. A sponsor must not imply a title is available through it. |
| Website Picks and substantial guides: search visitor reading | One in-article slot after useful initial content; consider a second only on genuinely long articles | Public reading can earn without signup. Keep article introductions, film artwork, reading flow and save/signup actions usable. |
| Website public film/show/discovery pages | Lower-page contextual unit; a separate desktop side column only when sufficient width exists | Keep title, artwork, synopsis, viewing information and primary actions accessible. On phones place the unit in the document flow. |
| Public community feed, later | Potential labelled card after 8–10 posts | Secondary trial only: low current observed Social volume and user-generated-content suitability need evaluation. Avoid friend/private content. |
| Login/onboarding, download landing, diary/history, ratings/reviews editor, episode progress, private chat, plans and notifications | Leave these journeys free of ads in the initial proposal | Protect acquisition, short completion tasks, personal records and conversation. No interstitial on Save/Log/Rate or navigation. |

Suggested first trial: one app Home slot plus one website Picks/guide slot,
with separately approved, film-relevant creative. Start with no more than one
Home sponsored card per session and at most three delivered sponsored cards
across an app session if later placements are tested. These are assistant
starting hypotheses, not approved frequency rules or established optima.
No forced videos, popup ads or fixed banners over navigation are proposed.
Examples of possible advertisers are cinemas, festivals, distributors and
physical-media retailers; no commercial relationship or demand is established.

## Revenue model in GBP

All rates below are scenario inputs, not current Flixie earnings, provider
quotes or verified entertainment-app market averages. Actual results depend
on country, platform, season, format, consent, blockers, advertiser demand,
delivery and engagement. Publisher eCPM means publisher revenue per thousand
delivered/billable ad impressions; do not subtract a network share a second
time from a publisher-net rate. Finalised earnings can differ from estimates.

App revenue = active users × actually delivered ads per user per month ×
publisher eCPM / 1,000. Delivered ads already account for users reaching slots
and ads being eligible and shown; do not apply fill/reach deductions twice.

| App scenario | Delivered ads / active user / month | Publisher eCPM | Revenue / active user / month | MAU for £1,000 / month |
| --- | ---: | ---: | ---: | ---: |
| Cautious | 10 | £0.50 | £0.005 | 200,000 |
| Working illustration | 20 | £2.00 | £0.04 | 25,000 |
| Strong outcome | 30 | £4.00 | £0.12 | About 8,334 |

Twenty delivered impressions might mean ten monthly visits averaging two
shown ads. That frequency is a hypothetical future behaviour, not something
the screen data proves. Quick logging visits may show no ads. The stronger
case requires both more exposure and better pricing; do not budget on it.

Website revenue = monetised pageviews × page RPM / 1,000. Use page RPM for
the whole ad-bearing page: do not multiply by the number of ad units again.
Working illustration: £4 page RPM, with £1 and £8 as sensitivity cases.
At £1/£4/£8 RPM, £1,000 requires 1,000,000/250,000/125,000 monetised
pageviews respectively. Page RPM is distinct from revenue per thousand ad
impressions. Traffic on ad-free routes does not create this inventory.

| Monthly gross revenue target | App MAU at working assumptions | Website monetised pageviews at £4 page RPM |
| --- | ---: | ---: |
| £100 | 2,500 | 25,000 |
| £500 | 12,500 | 125,000 |
| £1,000 | 25,000 | 250,000 |
| £3,000 | 75,000 | 750,000 |
| £5,000 | 125,000 | 1,250,000 |

The columns are alternative ways to earn the target, not simultaneous
requirements. At an assumed 2.5 monetised pageviews per monthly website
visitor, 250,000 pageviews means about 100,000 monthly website visitors.
That pages-per-visitor ratio is unmeasured. Example combined income:
10,000 app MAU → £400 plus 100,000 monetised website pageviews → £400,
for £800/month gross. Revenue can be added without claiming the audiences
are distinct. Direct sponsorship is additional only for separate inventory;
replacing a network unit must not count both earnings for that impression.

Revenue is not profit. At the working app assumption, every £100 of monthly
cost needs 2,500 active app users to cover it; at £4 website RPM it needs
25,000 monetised pageviews. True profit also depends on hosting/API/data
licensing, operations, creative/sales work, acquisition and applicable taxes.
No current cost base or commercial data licence quote was audited. TMDB's
official FAQ directs commercial users to its sales team; existing Flixie
licensing arrangements must be checked before treating data costs as zero.

## Benchmarks and proposed decision

[Appodeal's 2025 report](https://appodeal.com/wp-content/uploads/2025/03/Appodeal-The-Latest-eCPM-Report-2025.pdf)
covers October–December 2024, focuses on mobile games, and reports banner,
interstitial and rewarded-video formats. It is historical context, not a
current Flixie/native-card price forecast. It shows banners consistently
earning less than full-screen formats. Do not import high rewarded-game
video rates into this light-ad model. No validated current Flixie-comparable
native eCPM or website page-RPM benchmark was established in this research.

[Google defines page RPM](https://support.google.com/adsense/answer/112030?hl=en)
as estimated earnings divided by pageviews, multiplied by 1,000.
[AdMob's interstitial guidance](https://support.google.com/admob/answer/6201362?hl=en)
prohibits disruptive/unexpected placements. Flixie's quality requirement is a
further reason to prefer a small number of contextual cards.
[TMDB's commercial-use FAQ](https://developer.themoviedb.org/docs/faq)
is relevant to the eventual cost base; no licence status or price is inferred.

Recommendation for discussion: keep growing organic search and repeat useful
app activity. Prepare a small, controlled sponsorship/ad trial when audience
and demand justify the work, starting with Home and Picks. Direct sponsorship
offers creative selection but needs a willing advertiser and sales effort;
no minimum audience or sponsorship income is guaranteed. Protect editorial
and recommendation integrity, and use page context rather than private diary,
chat or personal rating data for the initial concept.

An eventual approved trial should measure eligible slot reach, delivered
impressions, publisher earnings and revenue per active user/visitor separately
for app and web. Compare against an ad-free control for successful saves/logs,
signup conversion, return use and page speed/layout stability. Any ad-consent
and disclosure work is separate from today's analytics permission; existing
analytics consent does not automatically authorise advertising tracking.
No new instrumentation or trial is implemented by this assessment.
