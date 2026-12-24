# Flixie app design study · 20 December 2026

**Start with Focus. Use Journal for the diary and Together for invitations.**
A member opening Flixie on their own should be able to choose tonight’s film,
log yesterday’s viewing or see the next episode immediately. When someone has
a film in mind, that is the moment to offer an invitation. A friend can see
what they would be saying yes to before signing up.

The mockups explore a design decision. They use fictional members, ratings,
plans and activity. All interactions are simulated, including sign-in, invitations
and publishing. The live app, website and database are unchanged.

## Try the three directions

Use the arrows below the phone to switch designs. The screen menu jumps directly
to any of 55 screens and states in each direction. Detail views share a layout
where the task stays the same. On wider displays the View control includes Tablet.

| Direction | What changes | Benefit to test | Risk to watch |
| --- | --- | --- | --- |
| **Focus** | Watch soon or a recent diary entry leads. Logging, picking and TV progress follow. The watchlist uses rows with details. | Can a returning member take their next action immediately? | Plans may be too easy to miss. |
| **Together** | A plan and a friend’s recommendation lead. The two-column watchlist shows overlapping saves. With no friends, a film invitation and solo actions take their place. | Does a film people already care about give them a reason to connect? | A social prompt can feel premature or repetitive. |
| **Journal** | Dated memories, a highlighted week, a direct log action and a compact poster grid take priority. | Can regular viewers find and update a memory with less effort? | Choosing the next film might become harder. |

### Explore discovery and friends’ opinions

The revised Home keeps **In cinemas**, **Activity** and **Trending** in all three
directions. Use the shortcuts below the wordmark to jump down the page, or scroll
to browse. See all opens the selected list. Tap Home again to return to the top.
Focus leads the discovery sections with cinema posters, Together with friends’
activity and Journal with the trending chart. The UK screenings and rankings
are sample data. A live release would reuse Flixie’s region and discovery sources.

- Open **Past Lives**. Tap the heart, then check Profile. Adding a favourite
  leaves Watchlist unchanged. Film and TV favourites have separate rankings.
- Open **Activity** and choose Jamie’s recommendation for **Severance**.
  Compare the next episode with the show’s friends section. Season ratings
  stay with their season.
- Tap the ratings count for friends’ scores, the recommendation count for
  **Friends’ picks**, or a person’s row for their review. Only explicit endorsements
  count toward recommendations. The average includes only visible ratings.
  **Reviews** opens all eligible reviews for this title. Spoilers start hidden.
- Switch to **No friends**. Activity offers an invitation and community browsing.
  A signed-in viewer can still read public reviews. The first-visit example
  keeps reviews behind sign-in.

### Five other walkthroughs

| Start | Try it | What to look for |
| --- | --- | --- |
| Focus → Home | Log a film → Memento → choose an earlier date → Save viewing → Home | The title and viewing date follow you back. Reopen the diary, pick another date and edit that entry. |
| Focus → Home | Mark the next episode watched → Episodes → Catch up or undo progress | The episode advances and the viewer can correct mistakes. |
| Together → No friends | Invite a friend → Choose another film → add a note → Preview invitation → See what your friend receives | The film appears before signup. After simulated sign-in, saving it and requesting friendship are separate choices. |
| Together → Returning | New plan → change the film, time and venue → choose Jamie → Create plan → View plan | Jamie is still pending. Open the plan invitation to see which details are shared. |
| Any direction → After update | Choose Not now, then open What’s new → Replay announcement → Show me my history | Dismissal silences the automatic sheet. Replay takes the member directly into Watched. |

## What the database shows

The read-only Flixie DB snapshot was taken on 20 December 2026 at approximately
11:51–11:56 UTC. The rolling windows include part of 20 December. The counts
describe retained records across the app and website. Internal, founder and test
accounts may be included. Imports and migrations can affect creation dates.
Deleted accounts are absent. Where the source exposes a removal flag, the
analysis excludes those removed records.

| Recorded action | Retained records created in 30 days | Distinct accounts in 30 days | Distinct accounts in 7 days |
| --- | ---: | ---: | ---: |
| Film diary entries | 73 | 20 | 13 |
| Saved films | 168 | 16 | 11 |
| Watched TV episodes | 170 | 11 | 8 |
| Saved TV shows | 14 | 7 | 5 |
| Streaming-service selections | 22 | 4 | 2 |
| Custom lists | 19 | 4 | 3 |
| New unified WatchPlan rows | 4 | 3 owners | 2 owners |
| Film reviews | 3 | 3 | 0 |
| Friendship records | 0 | 0 | 0 |
| Community discussion posts | 0 | 0 | 0 |

**Personal actions had the widest reach among the writes checked.** Diary entries
came from 20 accounts and film saves from 16. The 170 episode records came from
just 11 accounts. Ranking by record volume alone would give a different impression.
These groups overlap. Prioritise easy access to all three actions and check which
one helps a particular member return.

**246 of 292 retained accounts had no friends on Flixie (84%).** There were 64
friendship pairs involving 46 accounts. None of the 58 accounts created in the
last 30 days had a friendship at the snapshot. No new retained friendship record
was created during the window. This makes a useful solo experience essential
and a concrete invitation worth testing. The database cannot establish whether
people tried to invite someone, why they did or did not connect, or whether
they want to use social features.

**New accounts have had different amounts of time to act.** Of 292 accounts,
254 carried the completed_setup flag. Of the 58 recent accounts, 35 were
created in the last seven days. Separately, 35 of the 58 had completed_setup
set, 11 had a film save, 11 had a diary entry, seven had watched episodes and
four had selected services. These overlapping observations cannot be read as
sequential signup steps or evidence of abandonment.

### Limits on interpretation

- Nine ExternalWatchInvite records existed across all time, with one claimed.
  The one created in the last 30 days was still unclaimed. These records cover
  the specific flow for people who already watched together. General shares,
  referrals and potential invitations to future plans have different meanings.
  Five accounts had referral attribution and five had a qualification timestamp.
  Attribution completeness is unknown. There is too little evidence to claim
  an invitation conversion rate for the product.
- Seven WatchSoonMovie records belonged to five accounts. Watch soon is a
  private priority. A Watch Plan is a commitment with a time or other people.
  Three recent legacy MOVIE_WATCH_REQUEST records were accepted, all from one
  requester. Deduplicate legacy and unified records before combining counts.
- The inbox included community reactions and replies even though no new
  discussion posts remained in the window. Reading, browsing, failed shares,
  search intent, popup exposure, time to reach a control and the reasons for
  leaving cannot be inferred from these records.

## How people get to functionality

Keep the current labelled **Home, Search, Watchlist, Social and Profile** tabs.
Preserve each tab’s position and deep links. A person should be able to return
to the same title, list or draft after a detour. The proposed priority for a
returning Home is a time-sensitive plan requiring a reply, then an explicit
personal choice or latest action, then discovery. Keep the position stable
while data loads. A person without a Watch soon title needs a saved-title or
discovery fallback. A first visit offers a choice of useful tasks.

| Area | Mockup coverage | Existing routes and behaviour to preserve |
| --- | --- | --- |
| Start | Welcome, account creation, first useful action, Home | /welcome, /auth/signup, /signup-journey, guest intent and authentication |
| Home discovery | In cinemas, Activity, Trending | Regional cinema listings, account-bound activity, friends’ privacy, mixed film and TV discovery |
| Discovery | Search, advanced search, film detail, TV and episodes, cast, person, pick, result | /search, /search/advanced, /movies/:id, /shows/:id, cast routes, /people/:id and /pick-for-us |
| Collection | Watchlist, history, diary, log, review, lists, list detail, challenge, taste, favourites and ranking | Saved and Watched switch, movie history, profile diary, movie lists and curated collections |
| People | Social, friends, friend profile, invitations and landing, plans, plan detail and creation, groups, group detail, messages and chat | /social, /friends/:id, /invite-friend, /plans, /plans/:planId, groups, /messages, /chat/:id and legacy invitation links |
| Community | Directory, feed, discussions, replies and notifications | Community and post routes, inbox routing, membership visibility and spoiler controls |
| Personal | Profile, stats, Wrapped, arcade, game and Pip customisation | /profile, /stats, /wrapped, /play, games and cosmetics |
| Support | Settings, services, Explore, What’s new, offline, empty, loading and recovery | Provider selection, /explore-flixie and read-only offline copy. The proposed release archive needs new coordination. |

Use the existing Flixie wordmark, Manrope at 14px for body text with 1.5 line
height, neutral selection surfaces and purple primary actions. Preserve full
portrait posters. Show four distinct posters for qualifying curated previews.
Each sample person has an individual badge colour. Native implementation should
keep ProfileAvatarView and each person’s profileBadges throughout the data flow.

## Make the invitation about a film

1. **Offer a specific invitation.** From a film, offer Watch with someone.
   From an existing plan, carry the title, date and time. Keep a general invite
   reachable from Friends. Avoid asking for contacts or presenting a recurring
   invitation prompt.
2. **Make sharing deliberate.** Show the full poster, sender, editable note and
   exactly which details the recipient can see. Keep private diary notes, other
   participants, precise venue and private activity out of public previews.
   The mockup switches from sender to recipient without sending anything.
3. **Show the reason before signup.** Let a recipient look at the film, sign in
   or create an account. Preserve the destination through install and sign-in.
   Recheck access, expiry, revocation and intended recipient on return. For an
   expired link, let them browse the film and ask for a fresh invite.
4. **Separate the choices.** Saving a recommendation or joining a plan should
   never auto-add a friend, follow a profile, publish activity or log a viewing.
   An optional friend request still needs the other person’s acceptance.
5. **Show the outcome.** Return to the chosen title or plan. Show pending,
   accepted or declined accurately. Completing the system share sheet alone
   cannot confirm delivery.

Before building this, review the distinct referral, external companion, group,
list and plan invitation contracts. A token for a past viewing has different
consent and access requirements from a future plan. No new referral reward is
assumed.

## Teach one useful change at a time

Flixie already has Little stories, a goal-based signup journey, first-save and
first-log guidance, Watchlist help and an Explore hub with 29 topics. Reuse those
paths. Add a permanent **What’s new** archive on Home and in Settings. Reserve
an automatic bottom sheet for an important, relevant change a returning member
could otherwise miss.

The example explains how to find history in Watchlist. **Show me my history**
opens Watched. **Not now** dismisses the announcement and the archive supports
manual replay. A separate contextual tip explains private Watch soon priority
at the point where the person can try it. The history example illustrates the
teaching pattern and makes no claim about the date a live feature shipped.

### Proposed limits to test

- Check that the account, build, platform and released capability are eligible.
  New members should see help with their first task, free of old release notices.
- Wait for an idle Home screen. Defer during invite continuation, sign-in,
  consent, typing, loading, saves, errors, reviews, playback or another sheet.
- Start with at most one automatic tip or announcement per session and one
  release announcement per seven days. Keep user-requested guides available.
- Record seen, dismissed and tried separately for each account and announcement.
  Respect a dismissal across upgrades. Decide whether cross-device sync warrants
  backend work. The preview only demonstrates local suppression and replay.
- Prefer a brief inline hint for smaller discoveries. Native sheets should use
  the existing root navigator and safe area with bounded, scrollable content.

Apple’s [onboarding guidance](https://developer.apple.com/design/human-interface-guidelines/onboarding)
recommends optional, interactive help. [TipKit](https://developer.apple.com/documentation/tipkit)
illustrates contextual tips governed by eligibility rules. The frequency limits
above are proposed experiments for Flixie.

## What to validate first

| Order | Scope | Success measure | Watch for |
| --- | --- | --- | --- |
| 1 | Test Focus with Journal’s diary using existing navigation and data | Time and wrong turns to save, find, backdate a log and mark an episode | Slower discovery, missed plans or lost scroll position |
| 2 | Test one title or plan invitation through sign-in and acceptance | Among eligible newcomers with a full seven days of follow-up, proportion with a first confirmed friendship. Also track accepted plans separately. | Unwanted requests, exposed private details, expired links and lost destinations |
| 3 | Test one release sheet against archive-only discovery | Completion of the intended action after exposure, with dismissals and interrupted tasks checked separately | Repetition, interruption and confusing entry points |

For the invitation test, distinguish an invite being created, a token being
claimed, a plan being accepted and a friendship being confirmed. Use mature
cohorts and consented event coverage, exclude internal accounts and deduplicate
sources. Record no personal message content in analytics. Compare against a
concurrent control if traffic allows. With small counts, observe people doing
the task and report the raw counts before drawing conclusions about uplift.

For native delivery, check large text, landscape, keyboard, screen-reader labels,
reduced motion and touch targets. Preserve drafts on failure, let people retry
while keeping readable saved content, and show the age of an offline copy.
Keep existing account-switch and stale-response safeguards for TV and plans.

## Verification and boundaries

The discovery revision adds three full lists. The browser check opened all 55
views in each of three directions on 320px and 390px phones, in the 736px tablet
layout and at 320px with doubled body text. All 660 renders passed the screen,
heading, horizontal overflow and broken-image checks. The walkthrough confirmed
that favouriting Past Lives and Severance updated the respective Profile lists,
filtering by recommendation returned one friend for Past Lives and two for
Severance, and a spoiler stayed hidden until opened. The no-friends and guest
views, rating visibility and a locally authored show review were also checked.

The original browser check opened 52 views in each of three designs at 320px and 390px,
in the 736px tablet layout, and at 320px with doubled body text. All 624 renders
had a heading and passed the horizontal overflow and broken-image checks. Those
checks cover layout. Selected journeys also received hands-on verification.

- A 7 May Memento log reached Home with its date and note preserved in Diary.
  A jump to 19 December opened the correct Interstellar entry.
- The next Severance episode advanced, catch-up corrected progress and selecting
  The Bear opened that show. Keyboard focus returned to Filters after dismissal.
- A changed Aftersun plan retained 11 January, 18:20 and the chosen venue.
  The invitee was pending. Declining updated both plan detail and the plans list.
- No friends showed empty message and friend views. The invite kept the chosen
  title and note through the guest preview, and signup led to explicit acceptance.
- Review and discussion replies stayed separate from private chat. Dismissing
  an update suppressed its repeat, and manual replay opened Watched.

The catalogue is a small local sample. Some secondary forms, game states,
provider information and account actions are illustrative. The checks do not
cover native devices, real authentication, live sharing, persistence across
devices, API compatibility or retention. The smaller navigation labels, compact buttons, lilac active icons and simulated badge borders are preview choices pending native review. The existing Flutter app, backend,
canonical design system and release configuration remain unchanged.
