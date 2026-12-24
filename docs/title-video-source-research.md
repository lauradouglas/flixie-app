# Film and TV video sources — 11 December 2026

The user asked us to think more broadly about valid YouTube accounts for movies
and TV after Attack on Titan showed no extras. This is research, not approval to
change or deploy the backend publisher list. TestFlight 2.0.22 (199) contains the
publication-date presentation change only.

The existing list already covers sources such as Variety, WIRED, GQ, Vanity Fair,
SAG-AFTRA Foundation, BFI, BAFTA, Netflix, HBO and Apple TV. Broader coverage should
include distributors, broadcasters, animation publishers and original interview
outlets. A large studio's trailer channel is useful only when it also supplies
eligible interviews, making-of videos or other relevant extras.

## Priorities to review

| Coverage | Accounts to review | Useful material |
|---|---|---|
| Film studios and distributors | A24, NEON, Focus Features, Searchlight Pictures, STUDIOCANAL, Sony Pictures, Paramount Pictures, Warner Bros., Lionsgate, 20th Century Studios | Cast conversations, filmmaking featurettes, director interviews and scene discussions |
| TV broadcasters and streamers | BBC, Channel 4, ITV, Hulu, Paramount Plus, Peacock, Disney Plus, STARZ | Programme-specific cast interviews, production extras and season discussions |
| Film and TV interview outlets | The Hollywood Reporter, IndieWire | Original actor/director interviews, roundtables and craft conversations |
| Anime and animation | Kodansha USA, Crunchyroll, Crunchyroll Presents, Crunchyroll Dubs, Aniplex USA, TOHO animation, KADOKAWAanime, VIZ Media, GKIDS Films | Creator and voice-cast interviews, convention conversations and production features |

These are research candidates. Current IDs and descriptions are recorded in the
[official API metadata sample](research/title-video-source-shortlist-2026-12-11.json).
Resolving a plausible handle does not by itself establish brand ownership or
approve every upload. Before implementation, confirm the original publisher
through its own website or an official announcement, then review representative
eligible uploads and save the stable channel ID.

Useful primary references include [Crunchyroll's description of its channels](https://www.crunchyroll.com/hi/news/guides/2022/3/1/new-to-crunchyroll-dive-into-our-anime-community-with-this-helpful-guide),
[its Extras launch announcement](https://www.crunchyroll.com/ko/news/latest/2020/5/5/crunchyroll-extras-youtube-channel-launches-with-behind-the-scenes-bonuses-and-more),
[STUDIOCANAL's channel](https://www.youtube.com/channel/UCwsZQonex0zei1ZRWdUU8QA),
[Focus Features' channel](https://www.youtube.com/channel/UCU4SM3j_9TNWaSu8KdGV50g)
and [GKIDS' own site](https://gkids.com/). Older announcements need a current
channel-ID check because channel names and handles can change.

## Attack on Titan diagnosis

The public GB `/shows/1429/extras` response was empty. An isolated read-only run
of the existing discovery client found 61 unique candidates across the current
interview/explained searches; the production selection rules accepted none.
When only publisher admission was relaxed for diagnosis, the same selection code
accepted eight candidates. This isolates a source-coverage problem for those
videos; it does not establish that all eight publishers should be admitted.

One concrete example is Kodansha USA's
[Hajime Isayama meeting Bryce Papenbrook](https://www.youtube.com/watch?v=gbiIkBqDTp8),
on channel `UCwXsvLxZF6XFpkb8pd2bGAg`. That source is absent from the current
allowlist. The [diagnostic record](research/attack-on-titan-video-diagnosis-2026-12-11.json)
preserves the public candidate identities and eligibility comparison. It made
no database/cache writes, changed no publisher policy and did not test playback.

## Identity findings and implementation considerations

- The plausible `@GKIDSfilms` handle resolved to a channel named `gkidsfilmssz`;
  exclude that candidate. The video linked by GKIDS' own site instead belongs to
  **GKIDS Films**, channel `UCb9ME2w6Y_4jChUVlWdltVg`.
- The legacy `WarnerBrosPictures` username resolves to **Warner Bros.**,
  `UCjmJDM5pRKbUlVIzDYYWb6g`, now using `@warnerbros`.
- The legacy `amc` username now resolves to **The Walking Dead**,
  `UCmWyesNAlftV3kJlFhD6q6w`. Treat it as a series-specific source; it does not
  establish general AMC programme coverage. Disney's studio and Deadline's
  guessed handles remain unresolved in this sample.
- A source addition must preserve title association, medium/series context,
  embeddability, regional availability, duration and spoiler handling. Manga
  interviews need a concrete connection to the anime title, rather than assuming
  all material from the same franchise fits every adaptation.
- Keep the existing bounded searches and free-quota policy. Expanding the
  publisher list does not require a separate search per channel. It also cannot
  guarantee that the current two searches retrieve every good video.
- Empty results are cached for six hours. Any later backend update needs a
  deliberate cache refresh/version decision and focused source/matching tests.
  Do not claim a newly approved source is visible until the public route confirms
  it. No cache was invalidated by this research.
- A separate editorial decision is whether to add original independent analysis
  creators. Assess authorship and representative accuracy individually; subscriber
  counts and channel names alone do not establish suitability.
