---
name: FuturoPlayer
description: A quiet, dark instrument panel around a console game picture.
colors:
  night: "#0B0F13"
  panel: "#121A21"
  surface-hover: "#1A252E"
  ink: "#E9EEF3"
  muted: "#9AA9B5"
  faint: "#7D8D99"
  line: "#1F2A33"
  line-strong: "#5A6C7E"
  mint: "#52F0B0"
  mist: "#EDF2EE"
  deep-mint: "#0A9A6C"
  amber: "#FFCF5C"
  amber-hover: "#FFD977"
  accent-ink: "#10161B"
  danger: "#FF8F85"
  screen: "#000000"
typography:
  display:
    fontFamily: Saira
    fontSize: 48px
    fontWeight: 600
    lineHeight: 54px
    fontVariation: "'wdth' 125"
  headline:
    fontFamily: Saira
    fontSize: 26px
    fontWeight: 600
    lineHeight: 30px
    fontVariation: "'wdth' 125"
  body:
    fontFamily: Saira
    fontSize: 18px
    fontWeight: 400
    lineHeight: 28px
    fontVariation: "'wdth' 100"
  label:
    fontFamily: Saira
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    fontVariation: "'wdth' 100"
rounded:
  sm: 4px
  md: 6px
spacing:
  xs: 4px
  sm: 8px
  md: 12px
  lg: 16px
  xl: 24px
  xxl: 32px
components:
  button-primary:
    backgroundColor: "{colors.amber}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.md}"
    height: 32px
    padding: "0 12px"
    typography: "{typography.label}"
  button-primary-hover:
    backgroundColor: "{colors.amber-hover}"
    textColor: "{colors.accent-ink}"
    rounded: "{rounded.md}"
  button-secondary:
    backgroundColor: transparent
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    height: 32px
    padding: "0 12px"
  button-pressed:
    backgroundColor: "{colors.surface-hover}"
    textColor: "{colors.amber}"
    rounded: "{rounded.md}"
  button-disabled:
    backgroundColor: transparent
    textColor: "{colors.faint}"
    rounded: "{rounded.md}"
  panel:
    backgroundColor: "{colors.panel}"
    textColor: "{colors.ink}"
    rounded: "{rounded.md}"
    padding: "{spacing.md}"
  game-frame:
    backgroundColor: "{colors.screen}"
    rounded: "{rounded.sm}"
    padding: 6px
---

# Design System: FuturoPlayer

## Overview

**Creative North Star: "The Quiet Instrument"**

FuturoPlayer is a compact control surface around a picture. The picture is the
work; the rail of controls above it is precise, quiet and always secondary. The
interface borrows the manner of a well-made instrument panel: dark, flat, legible
at a glance, with one light that tells you where you are.

The system is dark because play is the subject and a dark surround lets the
picture hold attention. Surfaces are separated by tone and a single hairline, not
by shadow or blur. Colour is scarce. Motion is short and functional; nothing
moves to decorate.

**Key Characteristics:**

- Dark, flat and tonal: night, panel and a hover tone do the depth work.
- One highlight per screen on FuturoPlayer's own surfaces: mint.
- Amber belongs to the player page and stops at its boundary.
- Text is Saira, short and plain; the interface never shouts.
- Controls are 32 px with a 44 px target; focus is always visible.

**Anti-references:** neon arcade cabinets, CRT scanlines, glassmorphism,
gradient text, pixel-art decoration, and any chrome that competes with the game.

## Colors

A near-black night, a slightly lifted panel, two accents with separate owners,
and a neutral text ramp.

### Primary

- **Mint** (#52F0B0): FuturoPlayer's single highlight on night or panel. It marks
  the active state, the one primary emphasis, or the short bar of the symbol. It
  is never a large fill and never the only signal.
- **Deep mint** (#0A9A6C): the short bar on mist, and shapes on light surfaces.
  Never text; it measures 3.2:1.

### Secondary

- **Amber** (#FFCF5C): the player page's accent, owned by the page. It marks the
  primary action and pressed state inside the player. FuturoPlayer's own menus,
  dialogs, About panel and catalog do not use it.
- **Amber hover** (#FFD977): the page's primary-action hover.
- **Accent ink** (#10161B): text on amber.

### Neutral

- **Night** (#0B0F13): the main background, and text on mint, mist and amber.
- **Panel** (#121A21): panels, the app icon tile, and the pending prompt.
- **Surface hover** (#1A252E): the one hover and pressed fill.
- **Ink** (#E9EEF3): primary text and the long bar of the symbol.
- **Muted** (#9AA9B5): secondary text and hints.
- **Faint** (#7D8D99): captions, disabled text and the empty-state sentence.
- **Line** (#1F2A33): the one hairline, around the picture.
- **Line strong** (#5A6C7E): the scrollbar thumb and the disabled text edge. Never a control border.
- **Screen** (#000000): the game picture's box.
- **Danger** (#FF8F85): a failure sentence. It is text, not a fill, except for
  the destructive button.

### Named Rules

**The One Highlight Rule.** Mint appears once per screen on FuturoPlayer's own
surfaces. If two things are mint, one of them is wrong.

**The Amber Boundary Rule.** Amber stops at the player page. Shell menus,
dialogs, About, Storybook and documentation use mint or neutral ink.

**The Never-Text Rule.** Deep mint is a shape colour. It never carries text; use
night or ink on it.

## Typography

**Display Font:** Saira, width 125, weight 600 (with system-ui, sans-serif)
**Body Font:** Saira, width 100, weight 400 (with system-ui, sans-serif)

**Character:** Forward-leaning but plain. Saira's wide display cut gives headings
a calm confidence without decoration; the text cut stays quiet at reading sizes.
The player page currently uses the system UI stack; the redesign may adopt Saira
once the self-hosted files and CSP allow it.

### Hierarchy

- **Display** (600, 48/54 px, width 125): page titles and the brand's own large
  statements.
- **Headline** (600, 26/30 px, width 125): section headings, About panel title.
- **Body** (400, 18/28 px, width 100): running text, help and explanations.
- **Label** (400 or 600, 14/20 px, width 100): buttons, status, captions and
  metadata.

### Named Rules

**The Two Widths Rule.** Display and headings use width 125; running text and
labels use width 100. Do not mix widths inside one line of copy.

## Layout

The shell is a column: a compact instrument rail on top, the picture in the
middle, and reading matter below. The picture takes every pixel the rail and the
notes do not need.

- Gutters: 16 px at normal widths, 12 px below 560 px, 8 px below 360 px. The
  gutters live on the page, not on the children, so the fitted picture can never
  overflow.
- The game frame keeps at least 242 px of height and is sized to a whole
  multiple of the console picture. It never forces horizontal scrolling.
- Help text is capped at 80ch; the footer at 95ch. Reading matter does not span
  a wide window.
- Breakpoints: 900 px (the save panel becomes one row), 560 px (the primary
  action takes its own row), 420 px (SaveKey hint cap), 359 px (tighter
  gutters).
- Catalog viewports: phone 390, tablet 834, laptop 1280.

## Elevation & Depth

Flat. There are no shadows and no blur. Depth is tonal: night recedes, panel
lifts, surface-hover answers the pointer. Regions are separated by tone and
space, not by strokes: the picture's 1 px frame is the only hairline on the page.
The game picture is the only pure-black surface, and it is a frame, not a card.

## Shapes

- 6 px radius on buttons, panels and prompts.
- 4 px radius on the game frame.
- The game canvas is square-cornered; its focus ring is drawn on the frame
  because the canvas fills it exactly.
- One hairline on the whole page: the picture's frame. No row dividers, no
  control outlines, no double borders and no inner glows.
- Controls are 32 px high with a 44 px hit area drawn by a transparent
  pseudo-element. List and menu rows are 40 px. A checkbox is 16 px with a 44 px
  hit area through its label.
- The logo's 15-degree lean is the only angle in the identity; do not add
  decorative angles to the interface.

## Components

- **Primary button:** amber fill, accent-ink text, 600 weight, 32 px high. One per
  screen; hover lifts to amber-hover. On FuturoPlayer's own surfaces the
  equivalent emphasis is mint, never amber.
- **Secondary button:** transparent, ink text, no border. Hover fills
  surface-hover. Disabled uses faint text, with no pointer.
- **Pressed toggle:** surface-hover fill and amber (page) or mint (shell) text,
  `aria-pressed="true"`. No outline.
- **Danger button:** danger fill with accent-ink text, used only for delete and
  only inside a confirm prompt.
- **Icons:** one family on a 24 px grid with a 2 px stroke and round joins, drawn
  at 16 px before the label. A glyph is decoration — the label is the accessible
  name, and an icon-only control names itself in `aria-label`. Glyphs sit in
  muted ink against the ink label, go faint when the control is disabled, and
  inherit the accent ink on the amber primary. A row's glyph says what the row
  is (folder or game) before its name is read.
- **Status line:** one sentence, 13 px, polite live region; failure switches to
  the alert role and danger text. It never truncates the cause or the next
  action.
- **Game frame:** black box, 1 px line border, 6 px padding for the focus ring,
  picture centred at an integer scale.
- **Panel:** save area below the picture; sentence first, controls after; one row
  at 900 px and above, stacked below.
- **Empty state:** the file picker is the next action; the sentence fits without
  scrolling at 320 px.
- **In-game menu:** a bottom sheet over the picture with 40 px rows and no top
  rule; Resume is the only amber row.

## Do's and Don'ts

**Do**

- Keep the picture the largest, brightest thing on the screen.
- Use one mint highlight per shell screen; use amber only inside the page.
- State what happened and what to do next in one plain sentence.
- Keep controls at 32 px with a 44 px target and every focus ring visible.
- Let the page own its wording and the shell own menus, dialogs and About.

**Don't**

- Don't use amber in shell surfaces, Storybook chrome or documentation.
- Don't use deep mint for text.
- Don't add shadows, gradients, glass or neon.
- Don't mix a second icon style, and don't add a glyph where the word already
  carries the whole meaning.
- Don't animate for decoration; respect reduced motion and keep transitions
  under 150 ms.
- Don't call FuturoPlayer an emulator. The home may show a game's display name;
  a file's path never reaches the page.
- Don't add a second primary action to a region.
