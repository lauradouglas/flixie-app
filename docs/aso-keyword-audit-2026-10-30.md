# Flixie ASO keyword audit — 30 October 2026

## Evidence and scope

Read current Apple metadata through App Store Connect on 30 October, including both the live 2.0.6 version and pending 2.0.7. Read Google Play UK and US text independently in Console. The previous chat's historical metadata assumptions are superseded by this audit. Rechecked current official [Apple product-page guidance](https://developer.apple.com/app-store/product-page/), [Apple search guidance](https://developer.apple.com/app-store/search/) and [Google listing guidance](https://support.google.com/googleplay/android-developer/answer/13393723?hl=en).

This is a relevance, coverage, duplication and regional-language audit. Search popularity, ranking difficulty, individual query rankings and conversion by keyword have not been measured. Competitor listing wording confirms use of diary/tracker/watchlist vocabulary, not its traffic volume. Neither different spelling nor a different locale guarantees different demand. No paid tools or ads were purchased.

## Before

Both Apple names: `Flixie: Movies, TV & Friends` (28 characters).

UK subtitle: `Movie reviews from friends`. UK keywords (87 characters):

```text
film,watchlist,diary,tracker,ratings,recommendations,discover,series,shows,cinema,watch
```

US subtitle: `Watchlists, ratings & friends`. US keywords (98 characters):

```text
film,shows,diary,log,review,recommendations,discover,cinema,planner,episodes,collection,favourites
```

UK subtitle repeats movie/friends concepts from the name and does not show the diary or tracking job. US subtitle repeats friends, while its hidden field omits tracker entirely. The US `favourites` token is British spelling and a lower-priority use of scarce space than functional search terms. UK also has some unused space. Both Google short descriptions were the same 76-character discovery/planning sentence.

## Optimised metadata

Retain the descriptive name in both regions. Use `Film diary & watchlist tracker` (30 characters) as the subtitle in both: film is the owner's preferred vocabulary in both markets, and diary/watchlist/tracker make the product useful before a visitor's friends join. Matching subtitles are intentional; localisation does not require inventing differences.

UK hidden keywords (96 characters):

```text
review,rating,series,show,episode,log,recommendations,cinema,planner,discover,collection,journal
```

US hidden keywords (98 characters):

```text
review,rating,show,episode,series,log,recommendations,planner,discover,collection,journal,calendar
```

Hidden fields avoid repeating tokens already in the name/subtitle, have no duplicate terms, and use comma separators without spaces. Singular rating/review/show/episode/collection forms avoid spending space on both singulars and plurals. UK retains cinema for cinema logging and plans. US prioritises calendar planning within the limited space; cinema remains in relevant product copy only where appropriate. Both retain show and series because both are accurate in both markets. These choices are hypotheses to monitor, not a claim that cinema has no US demand or series has no UK demand.

| Search intent | Where covered | Product evidence |
|---|---|---|
| film diary / movie diary | Name + subtitle | Viewing diary and rewatches |
| movie tracker / TV tracker | Name + subtitle | Film history and TV progress |
| watchlist | Subtitle | Saved films and shows |
| film review / movie rating | Hidden field + film/movie name/subtitle vocabulary | Ratings and reviews |
| episode tracker / series tracker | Hidden field + subtitle | Episode/season progress |
| movie recommendations | Name + hidden field | Friend recommendations |
| cinema planner (UK) / calendar planning (US) | Hidden field | Watch Plans and cinema visits |
| journal / log / collection | Hidden field | Viewing history and collections |

Apple describes name, subtitle and keywords as discovery inputs; this table is a coverage plan, not a guarantee that every combination ranks. Competitor/streaming-provider trademarks, popular film titles, free-streaming terms and unsupported import/sync claims are excluded. Broad `watch` was deprioritised due to ambiguity; `favourites` was removed rather than merely respelled. No need to fill every last character with a weak term.

## Copy and artwork

Canonical copy lives under `fastlane/aso-metadata/ios/` and `fastlane/aso-metadata/android/`, separately for en-GB and en-US. Android has no Apple-style hidden keyword field; its relevant language is written naturally in the title, short description and full description.

UK Android short description (76 characters): `Track films and TV, keep a watch diary and discover friends’ recommendations`.

US Android short description (72 characters): `Track movies and TV, keep a film diary and find friends’ recommendations`.

Full descriptions use British favourite/running time/cinema and American favorite/runtime/movie theater respectively, while preserving film in both. Each is 1,714 characters, covers core benefits and gives one clear no-streaming explanation. Apple promotional text is 128 characters and supports conversion rather than acting as another keyword field.

Screenshot sequence: Home/discovery and plans → diary → TV progress → where to watch → watchlist → rating → plans → community. Preserve real native captures, brand, poster proportions and existing background/framing. Revise surrounding headlines and supporting text, including favourite/favorite. Check all ten region/device sets, 80 images total.

## Measurement

Google's listing table showed 109 visitors and 44.0% conversion over its displayed last-28-days period. This aggregate is not a UK/US or search-only breakdown and is not a benchmark for Apple. Low counts make short experiments unreliable. Establish platform/country/source baselines; track relevant search discovery, first-time acquisitions and activation after installs. Compare equivalent periods after release, annotate releases/campaigns, and use store experiment estimates before running a single creative variant. Before/after changes alone cannot prove causality. Do not start multiple simultaneous variants on this traffic.

## Submission and verification

The user explicitly authorised the complete optimisation and then approved withdrawal/resubmission if Apple locked changes, acknowledging a possible queue reset. The live pending version was 2.0.7 build 147, WAITING_FOR_REVIEW, with AFTER_APPROVAL release setting. Preserve its build, release notes and release policy. Backups, exact proposed values, screenshot hashes, readbacks and upload logs are under `output/aso-2026-10-30/`. Final submission status must be recorded after verification; preparation is not publication.


Latest release decision: the user requested a new TestFlight build only and to keep Apple pending. Apple remains DEVELOPER_REJECTED with build 147 selected; both locales and all 32 screenshots were verified saved. Google initially appeared held, but subsequent submission-history verification proved all ten text/screenshot changes were submitted at 21:09 and published at 21:22 (submission 74). The earlier held-state report was incorrect. The user was informed and explicitly chose to keep the improved listings live; restoration was offered and declined. The AI-asset declaration remains pending user review; official guidance did not establish a mascot-only exemption or a blanket requirement for these composites. Apple remains unpublished; Google’s ten listing changes are live with the user’s subsequent explicit keep-live decision. See google-published-74.png for proof.
