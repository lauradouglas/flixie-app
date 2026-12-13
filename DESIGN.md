---
name: Flixie
description: "The incumbent Flixie native visual system; extracted 24 November 2026."
colors:
  primary: "#7C4DFF"
  primary-shade: "#6534E8"
  primary-text: "#B9A0FF"
  secondary: "#65D6C4"
  tertiary: "#F1A77A"
  success: "#00D97E"
  warning: "#FFC857"
  danger: "#E57373"
  background: "#151522"
  surface: "#1E1F30"
  surface-elevated: "#292B3E"
  nav-background: "#191A27"
  text-primary: "#F5F7FA"
  text-secondary: "#B7C2D0"
  text-muted: "#A0ACC0"
  control-outline: "#8C7AAE"
  separator: "#3E4058"
  white: "#FFFFFF"
  light-background: "#F3EDFC"
  light-surface: "#FFFFFF"
  light-surface-elevated: "#EEE7F6"
  light-primary-text: "#6534B8"
  light-text-primary: "#261735"
  light-text-secondary: "#51465E"
  light-text-muted: "#71647D"
  light-separator: "#DED3EB"
  light-secondary: "#207568"
  light-tertiary: "#955021"
  light-success: "#147A4E"
  light-warning: "#8C630E"
  light-danger: "#AD3C50"
  pill-fill: "#252638"
  pill-text: "#F5F0FF"
  pill-selected-text: "#271140"
typography:
  display:
    fontFamily: "Manrope"
    fontSize: "30px"
    fontWeight: 800
    lineHeight: 1.2
    letterSpacing: "-0.6px"
  page-title:
    fontFamily: "Manrope"
    fontSize: "26px"
    fontWeight: 800
    lineHeight: 1.23
    letterSpacing: "-0.26px"
  sheet-title:
    fontFamily: "Manrope"
    fontSize: "24px"
    fontWeight: 700
    lineHeight: 1.25
  headline:
    fontFamily: "Manrope"
    fontSize: "20px"
    fontWeight: 700
    lineHeight: 1.3
  title:
    fontFamily: "Manrope"
    fontSize: "17px"
    fontWeight: 700
    lineHeight: 1.3
  body:
    fontFamily: "Manrope"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.5
  body-emphasis:
    fontFamily: "Manrope"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.5
  supporting:
    fontFamily: "Manrope"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.43
  metadata:
    fontFamily: "Manrope"
    fontSize: "13px"
    fontWeight: 500
    lineHeight: 1.38
  label:
    fontFamily: "Manrope"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.33
  button:
    fontFamily: "Manrope"
    fontSize: "16px"
    fontWeight: 700
    lineHeight: 1.375
  rating:
    fontFamily: "Manrope"
    fontSize: "20px"
    fontWeight: 800
    lineHeight: 1.2
rounded:
  outlined-button: "8px"
  control: "12px"
  card: "14px"
  dialog: "20px"
  sheet-top: "24px"
spacing:
  menu-block: "4px"
  pill-block: "5px"
  pill-inline: "8px"
  outlined-button-block: "12px"
  button-block: "14px"
  button-inline: "24px"
components:
  button-filled:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.white}"
    typography: "{typography.button}"
    rounded: "{rounded.control}"
    padding: "14px 24px"
  button-elevated:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.white}"
    typography: "{typography.button}"
    rounded: "{rounded.control}"
    padding: "14px 24px"
  button-outlined:
    textColor: "{colors.primary-text}"
    typography: "{typography.button}"
    rounded: "{rounded.outlined-button}"
    padding: "12px 24px"
  button-text:
    textColor: "{colors.primary-text}"
    typography: "{typography.button}"
  input:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.control}"
  chip:
    backgroundColor: "{colors.pill-fill}"
    textColor: "{colors.pill-text}"
    rounded: "{rounded.control}"
    padding: "5px 8px"
  chip-selected:
    backgroundColor: "{colors.primary-text}"
    textColor: "{colors.pill-selected-text}"
    rounded: "{rounded.control}"
    padding: "5px 8px"
  card:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.card}"
  navigation:
    backgroundColor: "{colors.nav-background}"
    height: "64px"
  sheet:
    backgroundColor: "{colors.surface}"
---
# Design System: Flixie

## Overview

**Creative North Star: "Flixie"**

Flixie keeps its established cinema companion identity: dark blue-purple surfaces, a vivid purple action colour, Manrope and real film artwork. The official wordmark and compact F are the brand anchors; Pip adds the existing character where appropriate. This records the incumbent system rather than replacing its palette, fonts or components.

Readable content and familiar native actions determine density. Tonal layers organise surfaces, meaningful copy wraps, and artwork retains its original proportions. The approved Film Journal composition belongs to the Home surface briefs; it is not a global layout template.

**Key Characteristics:**

- Existing purple identity and theme-aware dark/light surfaces.
- Manrope hierarchy with readable body copy and system text scaling.
- Complete portrait artwork and each person’s own avatar border.
- Responsive content height and clear native actions.

## Colors

The frontmatter is normative. These are extracted app tokens, grouped by role; named light counterparts describe the existing appearance adaptation.

### Primary

Vivid purple (`primary`) carries primary actions and selected states. `primary-shade` is its existing deeper container colour; pale lilac (`primary-text`) supports readable normal-sized text on dark surfaces. Keep these roles distinct.

### Secondary

Soft mint (`secondary`) supports social and shared-watch highlights. It is not a replacement primary action colour.

### Tertiary

Peach (`tertiary`) supplies the existing warm supporting accent. Success, warning and danger retain their separate functional meanings.

### Neutral

The background, surface, elevated surface and navigation background form the dark tonal stack. Primary, secondary and muted text retain their hierarchy. Control outlines describe interactive boundaries; separators are quieter structural marks. Light appearance uses the existing lavender/white surface stack and darker text/accent counterparts.

Use `context.colors` / `FlixiePalette` for appearance-aware roles; a dark literal is not automatically suitable for light appearance. `pill-*` records the existing shared pill treatment in `flixie_pill_style.dart`.

## Typography

**Display and body font:** Manrope. The frontmatter maps the real `FlixieTypography` styles, in Flutter logical pixels; these values remain subject to system text scaling.

Use display/page/sheet titles for their matching hierarchy, headline for sections, title for card titles, body for paragraphs, metadata for secondary facts and label for compact controls. Buttons keep their dedicated style. Ratings use the existing tabular figures feature. No new font pairing or synthetic display style is introduced.

**The Readable Body Rule.** Paragraphs use the shared body role (14 logical pixels, 1.5 line height). Home/trending, cinema and search synopsis previews have the user-approved 12 logical-pixel exception. Keep headings, metadata and buttons in their semantic roles; preserve system scaling, wrapping and scroll access.

## Layout

Let content determine height. Reflow metadata and secondary actions on narrow phones, landscape and increased text sizes; use wrapping or a scrollable detail treatment to preserve meaningful content and touch targets. Tablet/window arrangements belong to their feature, not a new global breakpoint system.

The spacing frontmatter records existing shared component padding, not a newly imposed app-wide spacing scale. Filled/elevated and outlined actions have an existing minimum size of 64 by 48 logical pixels. Surface-specific Home widths and section order live in the Home briefs.

## Elevation & Depth

The system combines tonal layering with existing Material elevation. App bars and the Material 3 navigation bar are flat. Shared cards and elevated buttons use Material elevation 4; cards use black shadow colour at 0.4 alpha and elevated buttons purple at 0.4 alpha. Popup menus use elevation 14 with black at 0.55 alpha. The legacy bottom navigation theme retains elevation 8. These native elevations are not a newly invented CSS shadow scale.

## Shapes

Soft corners distinguish controls, cards, dialogs and sheets using the extracted roles in frontmatter. The sheet radius applies to top corners only; navigation selection retains its existing stadium shape. Poster clipping must preserve the full artwork. Avatars retain their real earned frame and sufficient space around it.

## Components

### Buttons

Filled and elevated actions share purple fill, white labels and the button type role. Outlined actions use the existing purple stroke and readable accent label; text actions remain quiet. Preserve native Material focus, pressed and disabled states. Do not replace native interaction behaviour from a documentation preview.

### Chips

Use `FlixiePill.input` for removable selected titles. It retains the native
chip delete action, accessible tooltip and disabled state within the shared
48-pixel interactive target and appearance tokens.

Shared pills use a quiet fill, soft corners and pale lilac selection. Labels use Manrope at 14 logical pixels, weight 500; selected secondary labels use weight 700. Horizontal label padding is 5 logical pixels in addition to chip padding. Genre-specific colours remain owned by `FlixiePillStyle.genreColors`.

### Cards / Containers

Shared cards use the surface colour, card corners and a white boundary at 0.06 alpha in dark appearance. Light cards use the existing light separator boundary. Open feature sections may use spacing and between-item separators; the card theme does not require every section to become a card.

### Inputs / Fields

Inputs use a filled surface and control-outline stroke. Focus uses a 2 logical-pixel readable primary-text border; errors use the danger role and retain the same focused width. Placeholder and label colours follow existing muted roles.

### Navigation

The Material 3 navigation bar uses the navigation background, 64 logical-pixel height, readable accent selected icons/labels, muted unselected content and a purple indicator at 0.15 alpha. Labels are 12 logical pixels; selected labels use weight 700. Preserve the existing shell routes and native state layers.

### Branding, artwork and people

Use the actual `FlixieWordmark` and official F assets. Preserve Pip’s established artwork. Posters show the complete image, normally at 2:3 with contain fitting. Curated-list Home previews show at least four distinct posters when four or more films exist; preview count never changes reward completion targets. Use `ProfileAvatarView` with that person’s own `profileBadges`; reserve the full frame without applying it twice.

### Prompts

Native confirmations and choices use `showFlixiePromptSheet` or the existing bottom-sheet owner, with root navigation and safe area enabled. Bound larger sheets relative to the viewport and make their bodies scrollable. Desktop/tablet website dialogs follow the separate centred web convention in AGENTS.md.

**The Between Items Rule.** List separators appear only between entries, never after the final item.

## Do's and Don'ts

### Do:

- Do use the official wordmark and F assets. On dark surfaces, flix is white and ie is purple.
- Do use semantic theme colours and the shared Manrope text styles.
- Do preserve full portrait artwork, normally 2:3, with contain fitting.
- Do preserve each person’s profileBadges through data and ProfileAvatarView.
- Do reflow and wrap at narrow widths and larger system text sizes.
- Do put list separators between items only.
- Do use bounded, scrollable native bottom sheets with useRootNavigator and useSafeArea both true.

### Don't:

- Don’t turn the Home Film Journal composition into a rule for every surface.
- Don’t shrink paragraph text to solve overflow; the synopsis exception does not change the body role.
- Don’t crop portrait posters into landscape banners or change reward targets to match the number of preview posters.
- Don’t replace an individual avatar border with a generic ring or apply its frame twice.
- Don’t transplant native bottom-sheet placement into desktop website dialogs.

Sources: `lib/app/theme/app_theme.dart`, `flixie_typography.dart`, `flixie_palette.dart`, `flixie_pill_style.dart`, and the durable user rules in `AGENTS.md`. The source remains authoritative for behaviour. Native elevation/state behaviour and light/dark adaptations are preserved; this document does not redesign unrelated UI.
