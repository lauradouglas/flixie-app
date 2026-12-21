---
name: Flixie
description: "The incumbent Flixie native visual system; extracted 24 November 2026, with approved solid neutral secondary actions and navigation selection."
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
  secondary-button-hover: "#37394E"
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
  light-secondary-button-hover: "#E2D9EB"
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
  secondary-button:
    fontFamily: "Manrope"
    fontSize: "14px"
    fontWeight: 600
    lineHeight: 1.4
  rating:
    fontFamily: "Manrope"
    fontSize: "20px"
    fontWeight: 800
    lineHeight: 1.2
rounded:
  secondary-button: "10px"
  control: "12px"
  card: "14px"
  dialog: "20px"
  sheet-top: "24px"
spacing:
  menu-block: "4px"
  pill-block: "5px"
  pill-inline: "8px"
  secondary-button-block: "11px"
  secondary-button-inline: "16px"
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
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-primary}"
    typography: "{typography.secondary-button}"
    rounded: "{rounded.secondary-button}"
    padding: "11px 16px"
  button-outlined-hover:
    backgroundColor: "{colors.secondary-button-hover}"
  button-outlined-light:
    backgroundColor: "{colors.light-surface-elevated}"
    textColor: "{colors.light-text-primary}"
    typography: "{typography.secondary-button}"
    rounded: "{rounded.secondary-button}"
    padding: "11px 16px"
  button-outlined-light-hover:
    backgroundColor: "{colors.light-secondary-button-hover}"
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
  navigation-light:
    backgroundColor: "{colors.light-surface}"
    height: "64px"
  navigation-selected:
    backgroundColor: "{colors.surface-elevated}"
    textColor: "{colors.text-primary}"
  navigation-selected-light:
    backgroundColor: "{colors.light-surface-elevated}"
    textColor: "{colors.light-text-primary}"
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

Vivid purple (`primary`) carries primary actions and accent controls. `primary-shade` is its existing deeper container colour; pale lilac (`primary-text`) supports readable normal-sized text on dark surfaces. Primary navigation uses neutral selection, while shared pills retain their pale lilac selection. Keep these roles distinct.

### Secondary

Soft mint (`secondary`) supports social and shared-watch highlights. It is not a replacement primary action colour.

### Tertiary

Peach (`tertiary`) supplies the existing warm supporting accent. Success, warning and danger retain their separate functional meanings.

### Neutral

The background, surface, elevated surface and navigation background form the dark tonal stack. Primary, secondary and muted text retain their hierarchy. Control outlines describe interactive boundaries; separators are quieter structural marks. Light appearance uses the existing lavender/white surface stack and darker text/accent counterparts.

Use `context.colors` / `FlixiePalette` for appearance-aware roles; a dark literal is not automatically suitable for light appearance. `pill-*` records the existing shared pill treatment in `flixie_pill_style.dart`.

## Typography

**Display and body font:** Manrope. The frontmatter maps the real `FlixieTypography` styles, in Flutter logical pixels; these values remain subject to system text scaling.

Use display/page/sheet titles for their matching hierarchy, headline for sections, title for card titles, body for paragraphs, metadata for secondary facts and label for compact controls. Primary and text buttons keep the button style; generic secondary actions use the secondary-button role. Ratings use the existing tabular figures feature. No new font pairing or synthetic display style is introduced.

**The Readable Body Rule.** Paragraphs use the shared body role (14 logical pixels, 1.5 line height). Home/trending, cinema and search synopsis previews have the user-approved 12 logical-pixel exception. Keep headings, metadata and buttons in their semantic roles; preserve system scaling, wrapping and scroll access.

## Layout

Let content determine height. Reflow metadata and secondary actions on narrow phones, landscape and increased text sizes; use wrapping or a scrollable detail treatment to preserve meaningful content and touch targets. Tablet/window arrangements belong to their feature, not a new global breakpoint system.

The spacing frontmatter records shared component padding, not a newly imposed app-wide spacing scale. Filled/elevated and generic secondary actions have a native shared minimum size of 64 by 48 logical pixels. The approved secondary-button form matches the website while retaining the native 48 logical-pixel minimum height; the website's 44px minimum does not change native touch targets. Feature-specific responsive sizing may override default geometry, and content or system text scaling can increase height. Surface-specific Home widths and section order live in the Home briefs.

## Elevation & Depth

The system combines tonal layering with existing Material elevation. App bars and the Material 3 navigation bar are flat. Shared cards and elevated buttons use Material elevation 4; cards use black shadow colour at 0.4 alpha and elevated buttons purple at 0.4 alpha. Popup menus use elevation 14 with black at 0.55 alpha. The legacy bottom navigation theme retains elevation 8. These native elevations are not a newly invented CSS shadow scale.

## Shapes

Soft corners distinguish controls, cards, dialogs and sheets using the extracted roles in frontmatter. The sheet radius applies to top corners only; navigation keeps its rounded phone indicators, Material stadium indicator and control-corner tablet tiles. Poster clipping must preserve the full artwork. Avatars retain their real earned frame and sufficient space around it.

## Components

### Buttons

Filled and elevated actions share purple fill, white labels and the button type role. Text actions remain quiet and use their existing readable accent label.

Generic secondary actions use the user-approved solid neutral treatment: lifted neutral surface, primary ink, the secondary-button type role, gently rounded secondary-button corners and the secondary-button padding. The normative dark and light assignments are `button-outlined` and `button-outlined-light`; their names follow the existing `OutlinedButtonTheme` owner. Ordinary tonal actions for people, groups, communities and list creation opt into that same shared style. Use the shared theme rather than retaining local purple-outline overrides on generic actions.

At rest the secondary boundary is transparent (1 logical pixel). Hover uses the corresponding secondary-button-hover fill. Enabled focus uses a readable primary-text boundary (2 logical pixels) and a primary-text Material overlay (0.10 alpha); pressed uses the same overlay role (0.12 alpha). Disabled actions use primary ink at 0.38 alpha and resting fill at 0.50 alpha, with no state overlay or interaction. Light appearance uses the matching light roles. The sidecar specimens translate these states for documentation; native Material retains gesture, focus and disabled behaviour.

Primary actions, text links, selection controls, provider branding and semantic destructive/saved states retain their existing roles and styles. Feature-specific sizing stays with its owning feature.

### Chips

Shared pills use a quiet fill, soft corners and pale lilac selection. Labels use Manrope at 14 logical pixels, weight 500; selected secondary labels use weight 700. Horizontal label padding is 5 logical pixels in addition to chip padding. Genre-specific colours remain owned by `FlixiePillStyle.genreColors`.

### Cards / Containers

Shared cards use the surface colour, card corners and a white boundary at 0.06 alpha in dark appearance. Light cards use the existing light separator boundary. Open feature sections may use spacing and between-item separators; the card theme does not require every section to become a card.

### Inputs / Fields

Inputs use a filled surface and control-outline stroke. Focus uses a 2 logical-pixel readable primary-text border; errors use the danger role and retain the same focused width. Placeholder and label colours follow existing muted roles.

### Navigation

Selected primary navigation shares the solid neutral secondary-action pair: elevated surface fill and primary text for icons and labels, using the matching light roles in light appearance. The normative pairs are `navigation-selected` and `navigation-selected-light`. Keep the selected fill opaque.

The Flutter phone bar keeps its floating navigation-ground capsule (`tabBarBackground` at 0.98 alpha) around the selected pill. Tablet destination tiles use the same neutral selection on the navigation ground. Their unselected icons and labels retain secondary ink. The Material 3 navigation bar uses the navigation background, 64 logical-pixel height, neutral selected indicator and ink, and muted unselected content. Its labels are 12 logical pixels; selected labels use weight 700. The legacy bottom-navigation theme also uses primary text for selected content.

Native iOS keeps its glass container with an opaque neutral selected child. The existing bridge supplies appearance-aware ARGB fill and ink from the same theme roles; native defaults match those pairs. Preserve each platform’s geometry, typography, compact and large-text treatments, unread badges, selected semantics, shell routes and native state layers.

Previous/next arrows inside secondary actions use the theme-aware readable primary-text accent, while their labels retain primary ink.

### Branding, artwork and people

Use the actual `FlixieWordmark` and official F assets. Preserve Pip’s established artwork. Posters show the complete image, normally at 2:3 with contain fitting. Curated-list Home previews show at least four distinct posters when four or more films exist; preview count never changes reward completion targets. Use `ProfileAvatarView` with that person’s own `profileBadges`; reserve the full frame without applying it twice.

### Prompts

Native confirmations and choices use `showFlixiePromptSheet` or the existing bottom-sheet owner, with root navigation and safe area enabled. Bound larger sheets relative to the viewport and make their bodies scrollable. Desktop/tablet website dialogs follow the separate centred web convention in AGENTS.md.

**The Between Items Rule.** List separators appear only between entries, never after the final item.

## Do's and Don'ts

### Do:

- Do use the official wordmark and F assets. On dark surfaces, flix is white and ie is purple.
- Do use semantic theme colours and the shared Manrope text styles.
- Do use the shared solid neutral theme for generic secondary actions, with native touch targets and text scaling preserved.
- Do use elevated surface fill and primary ink for selected primary navigation in each appearance, preserving the native iOS glass container.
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

Sources: `lib/app/theme/app_theme.dart`, `flixie_typography.dart`, `flixie_palette.dart`, `flixie_pill_style.dart`, `lib/app/router/router.dart`, `flixie_tablet_navigation.dart`, `ios_glass_navigation.dart`, `ios/Runner/AppDelegate.swift`, and the durable user rules in `AGENTS.md`. The source remains authoritative for behaviour. Native elevation/state behaviour and light/dark adaptations are preserved; this document does not redesign unrelated UI.
