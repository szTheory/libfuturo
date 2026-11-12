---
phase: "8"
slug: "firefox-consumer-and-scenario-parity"
status: approved
shadcn_initialized: false
preset: none
created: "2026-11-12"
---

# Phase 8 — UI Design Contract

> Preservation contract for the existing browser qualification harness. Do not redesign the consumer UI. Firefox and Chrome must preserve the same semantic, layout, focus, status, and interaction outcomes; browser-rendered pixels are not the product oracle.

## Design System

| Property | Value |
|----------|-------|
| Tool | none |
| Preset | not applicable |
| Component library | Native HTML controls and hand-authored CSS |
| Icon library | none |
| Font | `system-ui, sans-serif` |

No `components.json`, shadcn preset, or component package is used. The UI is the fixture in `tests/web-consumer/consumer.html`.

## Spacing Scale

| Token | Value | Existing use |
|-------|-------|--------------|
| xs | 4px | Empty-state grid gap |
| sm | 8px | Control gaps, button inline padding, status/session margins |
| md | 16px | Page padding and section spacing |

Exception: file input and buttons retain a 44px minimum height. At a 320px viewport the control rows wrap without document overflow.

## Typography

| Role | Size | Weight | Line height |
|------|------|--------|-------------|
| Label / supporting copy | 14px | 400 | 1.5 |
| Body, status, instructions | 16px | 400 | 1.5 |
| Main heading | 24px | 600 | 1.2 |

## Visual Anchor and Hierarchy

The primary visual anchor is the 320×242 pixelated playfield canvas, centered by the 640px maximum-width `main`. The `Atari 7800 session` heading establishes the page; profile/file/session controls and status provide the operating hierarchy above the canvas. Keep the empty-state heading and explanatory copy before the live status and playfield instructions. Preserve that order and the existing canvas border/system-color surface; do not add decorative cards, images, or a new visual theme for Firefox.

## Color

The 60/30/10 labels below name semantic roles only; the harness does not measure area percentages or require a pixel-share ratio.

| Role | Value | Existing use |
|------|-------|-------------|
| Dominant (60%) | System `Canvas` / `CanvasText` | Page, status, and playfield surfaces/text |
| Secondary (30%) | System `GrayText` and browser-native control colors | Status/playfield borders and native controls; no separate card palette |
| Accent (10%) | System `Highlight` | `:focus-visible` outline only |
| Stop warning | Light: `#8B1E1E` on `#FCE8E6`; dark: `#FFB4AB` on `#3B1010`; forced colors: `MarkText` on `Mark` with a 1px border | Stop warning only |

## Copywriting Contract

| Element | Existing copy / behavior |
|---------|--------------------------|
| Primary CTA | `Start session`; when paused, the same control reads `Resume session` |
| Empty state | Heading: `No game loaded`. Body: `Choose a local .a78 file to begin. The file stays on this device; only this game's battery data can be saved in this browser.` |
| File error | `This A78 file could not be loaded. Choose a non-empty .a78 file within the 1,048,704-byte limit that the selected profile supports, then try again.` |
| Runtime error | `This session could not continue. Select Stop session to end it, then choose the A78 file again to start a new session. Stopping discards in-memory battery changes.` |
| Stop session | `Stopping discards in-memory battery changes for this session.` Show beside Stop and link with `aria-describedby`; stopping has no extra confirmation dialog. |
| Delete saved data | `Delete saved battery data for this game`; preserve the existing browser confirmation and selected-game-only deletion behavior from `host-saves`. |

## UI Considerations

The measured host-UI checks live in `tests/browser/cdp.mjs` (`runHostUi` and the `host-ui` required-result list); `tests/browser/qualification.test.mjs` retains the eight-scenario inventory. Preserve these outcomes in both browser routes:

| Category | Element(s) | Resolution |
|----------|------------|------------|
| Empty | File input, status, playfield | Initial status is empty; `No game loaded` and the exact empty copy are visible; canvas is blank; Start/Pause/Stop are disabled. |
| Loading | File input and session controls | During `Checking file…`, file and all session controls are disabled. |
| Error | File input, status, playfield | Empty, over-limit, and malformed files show the same generic file error, leave the canvas blank, and do not expose local paths or fixture names. Runtime failure shows the exact runtime message and leaves Stop enabled. |
| Populated | Status, controls, playfield | Accepted content shows `File ready. No saved battery data found. Select Start session.`; running shows `Running.`; canvas remains named `Atari 7800 playfield`, described by `instructions`, and pixelated. |
| Overflow | Main, controls, warning, canvas | At 320px, no document overflow; controls wrap; warning stays inside `main`; canvas preserves the 320:242 ratio (±0.02) and fits its 640px maximum. At 672px, warning remains beside Stop inside its control group. |
| Long text | Status, instructions, empty copy, warning | Preserve wrapping (`overflow-wrap: anywhere`) and the measured 320px warning containment; do not truncate or expose local paths. |
| Partial | Content state | Dismissed: this consumer accepts a selected file as a whole; the host-UI scenario has no partial-row or incremental-content presentation. |
| Zero/one/many | Collections | Dismissed: the host-UI surface has no item collection. |

**Semantic and keyboard invariants:** status uses `role="status"`, `aria-live="polite"`, and `aria-atomic="true"`; the file input has the visible associated label `Choose a local .a78 file` and accepts `.a78`; session controls remain a named `group`; their button labels stay `Start session`, `Pause session`, and `Stop session`. Status follows session controls and precedes instructions. The focusable canvas keeps its accessible name, description, and fallback copy. Tabbing from the file input focuses Start with `:focus-visible` and a 3px solid outline; the style uses system `Highlight`.

**Responsive and color checks:** retain the 320×820 and 672×900 scenario viewports, 44px minimum file/button height, 640px main maximum, 8px control spacing, and 8px status margin/button padding. Light and dark stop-warning colors above are exact computed-style checks. In forced-colors mode, require the media query to match, the warning to use system colors rather than the light palette, and its border to remain 1px.

**Trusted actions and lifecycle:** start, resume, pause, and stop must be driven through real browser input; script-invoked handlers or synthetic DOM events are not equivalent. Keep actual hidden/visible transitions and the product outcomes: pause on hide, clear input, retire queued audio, do not catch up while hidden, remain paused after restore, require explicit resume, and stop exactly once. Chrome BFCache eviction reason strings are engine diagnostics, not product acceptance criteria.

**Screenshots:** the existing mobile and desktop captures are diagnostic evidence only. Do not compare Chrome and Firefox screenshot pixels or use a screenshot as a substitute for DOM, computed-style, trusted-input, or lifecycle assertions. A Firefox screenshot may be retained for diagnosis where supported; it does not define product acceptance.

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| none | none | not applicable — no registry components are used |

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS — named the existing playfield visual anchor and control/status hierarchy after checker feedback.
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS — no third-party component inventory.

**Approval:** approved
