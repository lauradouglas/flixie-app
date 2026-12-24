# Current SEO traffic and potential ad revenue — 19 December 2026

User requested a fresh Search Console check, landing-page breakdown and estimate
of what the existing website search traffic could earn. Read-only investigation;
no website, advertising, consent, instrumentation, publishing or campaign change.

## Verified traffic

Read the signed-in Google Search Console property `https://www.flixie.co.uk/`,
Search type **Web (text-based)**. The last 28-day report covers **20 November–
17 December 2026**, compared with **23 October–19 November 2026**. Search Console
displayed its last update as 3.5 hours ago. These are the dates actually supplied
by Google; do not relabel them as the 28 days ending on the audit date.

| Metric | Latest 28 days | Previous 28 days |
| --- | ---: | ---: |
| Google search clicks | 519 | 117 |
| Google search impressions | 40,857 | 5,055 |
| Displayed CTR | 1.3% | 2.3% |
| Displayed average position | 14.5 | 11.4 |

Clicks increased **343.6% (4.44 times)** and impressions **708.2% (8.08 times)**.
Visibility grew faster than clicks. The broader page/query mix means the lower
aggregate CTR and position alone do not establish that existing pages lost rank.
The latest complete week, **11–17 December**, has **170 clicks** and **11,419
impressions**. The separately observed rolling 24-hour report, spanning
18–19 December, shows **94 clicks / 1.91K impressions**, with recent/provisional
data. Do not treat that single day as an established monthly run rate.

Country clicks: UK **313 (60.3%)**, Philippines 25, US 22, India 13, Turkey 13,
Netherlands 10, Germany 8, Canada 7, Italy 7, France 6. Devices: mobile
**295 (56.8%)**, desktop **206 (39.7%)**, tablet **18 (3.5%)**.

## Pages receiving clicks

| Page | Latest clicks | Previous clicks | Latest impressions |
| --- | ---: | ---: | ---: |
| [Homepage](https://www.flixie.co.uk/) | 121 | 90 | 2,308 |
| [2 Aile Arasında](https://www.flixie.co.uk/movies/1301248) | 49 | 2 | 1,855 |
| [December cinema Picks](https://www.flixie.co.uk/picks/december-2026-uk-cinema-picks) | 35 | 0 | 1,812 |
| [Avengers: Doomsday](https://www.flixie.co.uk/movies/1003596) | 34 | 0 | 252 |
| [How to Rob a Bank](https://www.flixie.co.uk/movies/1437511) | 23 | 1 | 2,338 |
| [Violent Night 2](https://www.flixie.co.uk/movies/1078446) | 21 | 2 | 3,417 |
| [Focker-in-Law](https://www.flixie.co.uk/movies/1400336) | 17 | 1 | 216 |
| [Wild Horse Nine](https://www.flixie.co.uk/movies/891621) | 16 | 2 | 620 |
| [You Can See Everything](https://www.flixie.co.uk/movies/1765072) | 14 | 0 | 578 |
| [Steps](https://www.flixie.co.uk/movies/1595124) | 14 | 0 | 555 |
| [The Further Mis-Adventures of Cliff Booth](https://www.flixie.co.uk/movies/1457866) | 12 | 0 | 900 |
| [The Odyssey](https://www.flixie.co.uk/movies/1368337) | 11 | 0 | 181 |
| [Harry Potter and the Philosopher's Stone](https://www.flixie.co.uk/movies/671) | 8 | 0 | 372 |
| [La bola negra](https://www.flixie.co.uk/movies/1422041) | 8 | 0 | 218 |
| [TV show tracker](https://www.flixie.co.uk/tv-show-tracker) | 7 | 6 | 715 |

Page categories: film pages **330 clicks**, Homepage **121**, Picks articles
**38**, other pages **30**, show pages **1**. These page-row totals sum to
**520**, while the headline property count is **519**. Preserve both source
values: property and page aggregation differ. Use the property headline for
the revenue calculation rather than silently substituting the page sum.
The comparison export has 193 page rows across both periods; 191 pages had
impressions in the current-only view. These are not 191 pages all earning clicks.

Film titles are mapped from the website's local catalogue in the deployed-source
checkout `/private/tmp/flixie-notification-panel-20261219`; no release date,
provider availability or film quality is inferred from these labels.

Visible query examples include `flixie` (32 clicks), `flixie.watch` (31),
`flixie watch` (8), `how to rob a bank film where to watch` (4), and
`demon slayer infinity castle`, `2 aile arasinda`, `steps movie` (3 each).
Google withholds some query data, so visible query rows are not the complete
traffic total. Similar brand/domain searches do not prove intent to stream.

## Income scenarios for this SEO traffic

The 40,857 search impressions are appearances in Google, not impressions of ads
on Flixie. Search clicks are not unique people, verified page loads, sessions or
measured pageviews. This model covers **Google Web search traffic only**, excluding
direct/social/other engines and native app traffic. No realised advertising
earnings or current ad-network price was retrieved.

For modelling: search clicks × pages viewed per click × fraction of views
actually monetised × page RPM / 1,000. The monetised fraction allows for
ad-free pages, consent/blocking, failed delivery and other eligibility limits;
it is not a measured Flixie consent rate. Page depth is also unmeasured.

| Scenario | Pages per click | Monetised fraction | Assumed page RPM | Revenue over the observed 28 days | Equivalent over 30 days |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cautious | 1 | 70% | £1 | £0.36 | £0.39 |
| Working illustration | 1.5 | 80% | £4 | £2.49 | £2.67 |
| Strong outcome | 2 | 90% | £8 | £7.47 | £8.01 |

All prices, depth and delivery inputs are **assumptions**, not provider quotes,
current market averages or forecasts. Page RPM represents earnings across the
whole ad-bearing page; do not multiply by the number of ad units again. Rates
can be lower, and revenue can be zero without suitable inventory and demand.
The 30-day column multiplies the observed-period estimate by 30/28; it does
not forecast growth. Costs and taxes are excluded.

Working arithmetic: **519 × 1.5 × 0.8 = 622.8 estimated monetised pageviews**;
**622.8 / 1,000 × £4 = £2.4912** for 28 days. Holding only the latest complete
week's 170-click pace constant would imply about 729 search clicks / 30 days,
or **£3.50/month** with the same working assumptions. This is a pace illustration,
not a prediction. Do not multiply the provisional 94-click day into a budget.

If only Picks articles carry ads initially, their current **38 page clicks**
support much less income: even allowing the same 1.5-page depth, 80% delivery and
£4 RPM gives about **18p over 28 days**. An all-SEO inventory scenario must not
be presented as the return from one article-only placement. Actual onward
navigation and where monetised pageviews occur remain unmeasured.

At the working assumptions each search click represents **£0.0048** gross.
About **20,834 search clicks/month** would be needed for £100; **104,167** for
£500; **208,334** for £1,000. These thresholds hold depth, delivery and prices
constant and do not imply that buying traffic would be profitable.

Recommendation: preserve the search-to-useful-content-to-save/signup journey.
The measured growth supports continued investment in useful film pages and
timely guides; it does not yet justify expecting meaningful display-ad income.
Film pages carry the larger existing audience; Picks is a smaller controlled
placement option for the earlier quality-first sponsorship idea. No traffic
uplift, revenue, advertiser interest or implementation is promised.

## Sources and reproduction

- [Search Console property report](https://search.google.com/u/0/search-console/performance/search-analytics?resource_id=https%3A%2F%2Fwww.flixie.co.uk%2F&time_granularity=DAY&num_of_days=28&breakdown=page).
  Select 28 days, compare previous period; dates above were read from its dialog.
- [Saved original comparison export](/Users/lauradouglas/.codex/visualizations/2026/12/19/01a28e55-0ebd-78f3-9e65-52ebc000c9a0/seo-income-2026-12-19/search-console-comparison.zip).
- [All page rows with title labels](/Users/lauradouglas/.codex/visualizations/2026/12/19/01a28e55-0ebd-78f3-9e65-52ebc000c9a0/seo-income-2026-12-19/pages-with-titles.csv).
- [Machine-readable snapshot and scenarios](/Users/lauradouglas/.codex/visualizations/2026/12/19/01a28e55-0ebd-78f3-9e65-52ebc000c9a0/seo-income-2026-12-19/summary.json).
- [Google's search metric definitions](https://support.google.com/webmasters/answer/7042828?hl=en).
- [Google's page RPM calculation](https://support.google.com/adsense/answer/112030?hl=en).

Raw Pages, Countries, Devices and Filters CSVs are also retained beside the
export. Original downloads remain unchanged. No personal account identifiers
or sign-in data are included in the prepared report/snapshot.
