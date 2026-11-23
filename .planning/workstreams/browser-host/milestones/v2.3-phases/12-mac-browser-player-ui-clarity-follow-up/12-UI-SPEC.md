---
phase: "12"
slug: "mac-browser-player-ui-clarity-follow-up"
status: approved
shadcn_initialized: false
preset: none
created: "2026-11-22"
reviewed_at: "2026-11-22"
---

# Phase 12 — UI Design Contract

> Additive UI contract for the local API 7 browser player. Carry forward the approved Phase 11 native-control, spacing, contrast, focus, and typography rules; change only the selected session-action hierarchy, narrow picker readability, and supported-profile guidance.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none |
| Preset | not applicable |
| Component library | none; semantic HTML and browser-native controls |
| Icon library | none; use visible text labels |
| Font | `system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif` |

No component framework, design-token package, or registry is used. Keep the existing plain HTML/CSS/browser API approach and add no dependency.

---

## Spacing Scale

Carry forward the Phase 11 scale without new spacing tokens. All declared values are multiples of 4.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4px | Inline label/detail spacing |
| sm | 8px | Compact control-group gaps and narrow page gutters |
| md | 16px | Standard control spacing and panel padding |
| lg | 24px | Major player section spacing |
| xl | 32px | Wide page gutters and layout gaps |
| 2xl | 48px | Large section breaks |
| 3xl | 64px | Wide-page breathing room |

Exceptions: At 320 CSS pixels use 8px page gutters and control gaps. Every interactive control, including the native file selector and audio action, remains at least 44px high.

---

## Typography

Carry forward the approved Phase 11 system font, size roles, line heights, and two weights only.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Label | 14px | 600 | 1.4 |
| Body | 16px | 400 | 1.5 |
| Heading | 20px | 600 | 1.2 |
| Display | 28px | 600 | 1.15 |

Use weight 400 for body text and 600 for labels, headings, and buttons. Use the display size only for the page title. Allow helper and status copy to wrap; do not shrink text to fit localized native picker text.

---

## Color

Carry forward the approved Phase 11 palette and contrast behavior.

| Role | Value | Usage |
|------|-------|-------|
| Dominant (60%) | `#101820` | Page background and quiet surface around the playfield |
| Secondary (30%) | `#1D2B35` | Player panel, status panel, and canvas frame |
| Accent (10%) | `#FFD166` | Current primary action, visible keyboard-focus outline, and one active-session indicator |
| Destructive | `#FF8A80` | Invalid-file and session-error text or border only |

Accent reserved for: the native file-selector button before a valid selection; `Start session` when ready; `Pause session` while running; `Resume session` while paused; the `:focus-visible` outline; and a single active-session indicator. Keep `Stop session`, `Reset`, `Select`, and `Resume audio` visually secondary. Do not accent every control. Use `#F5F7FA` for primary text and `#B7C3CC` for secondary text. Preserve forced-colors and system contrast behavior, including a visible focus indicator.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Choose local .a78 file` before selection; `Start session` when ready; `Pause session` while running; `Resume session` while paused. Pause/Resume is the primary session action for the current state. |
| Empty state heading | No cartridge selected |
| Empty state body | Choose a local .a78 file to begin. Its bytes stay in memory for this tab and are not uploaded or saved. |
| Error state | This file cannot be loaded as the API 7 NTSC profile. Choose another .a78 file and try again. |
| Destructive confirmation | No confirmation dialog. Beside `Stop session`, say: Stopping ends this in-memory game and discards gameplay progress. There are no saved files. |
| Supported-profile hint | This player accepts local Atari 7800 NTSC .a78 content through its supported profile. |

Keep the existing no-save/no-PAL/no-title-compatibility-guarantee footer and truthful audio status. The profile hint must not imply that every title works. Use fixed recovery copy; never echo a user-selected filename or path into custom page text, status, logs, or evidence.

---

## Layout and Interaction Contract

- Use semantic action groups already present in the page: group Pause/Resume and Stop together as session actions; keep Reset and Select together but visibly separate as console actions; keep audio status and Resume audio in a distinct audio group.
- While running, show Pause as the primary session action and Stop as a secondary action. While paused, show Resume as the primary session action and Stop as secondary. Preserve existing state visibility and behavior for Start, Reset, Select, and audio controls.
- Keep the native accessible `<input type="file">` and its label, `Choose local .a78 file`. Place the concise supported-profile hint near the picker and include the hint in the input's `aria-describedby` description.
- At widths of 360px and below, set the native file-selector button padding to 8px on each side and its right margin to 4px; keep its minimum height at 44px. Let the surrounding profile hint, helper text, and status copy wrap naturally within their containers. Do not replace the native picker, add a localization framework, or display the browser-owned selected filename/path elsewhere.
- Preserve the 320 CSS-pixel and 200% browser-zoom usability contract with no horizontal overflow. Keep all controls at least 44px high and retain visible keyboard focus.
- Preserve the current API, session lifecycle, native controls, local-only content handling, no-save/no-PAL limits, and supported-browser qualification boundary. Add no shortcuts, additional profiles, broad compatibility statements, or dependencies.

---

## UI Considerations

Probe result: six surfaces reviewed (picker, playfield, session actions, console actions, audio actions, and supporting copy); 20 applicable element/category pairs produced 19 explicit resolutions, 1 justified dismissal, 0 backstop, 0 unresolved, and 0 unclassified.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| empty | Picker, playfield, supporting copy (as applicable) | ✅ covered | Retain the no-cartridge state and local-only explanation, and place the supported Atari 7800 NTSC `.a78` profile hint beside the native picker. |
| loading | Picker, playfield, action groups, supporting copy (as applicable) | ✅ covered | Keep existing runtime/file loading feedback and disable unavailable actions until ready; let status and helper copy wrap at narrow widths. |
| error | Picker, playfield, action groups, supporting copy (as applicable) | ✅ covered | Keep fixed invalid-profile recovery copy adjacent to the picker and offer retry without exposing a filename or path. |
| populated | Playfield, session, console, and audio actions (as applicable) | ✅ covered | Preserve the player presentation and separate action groups; while running, Pause is primary and Stop secondary, and while paused, Resume is primary and Stop remains secondary. |
| overflow | Picker, action groups, supporting copy (as applicable) | ✅ covered | At 320 CSS pixels and 200% zoom, compact only the native picker-button spacing, wrap surrounding copy, preserve 44px control height, and prevent horizontal overflow. |
| long-text | Picker, supporting copy, status (as applicable) | ✅ covered | Keep browser-localized picker text inside the native control; allow fixed surrounding copy to wrap and never echo the user-controlled basename or path. |
| partial | Single-file picker | — dismissed | One local file is selected as a unit; there is no multi-field or incremental form state. |
| zero-one-many | No list or collection surface | Not raised | No collection/list element exists, so the probe raised no zero-one-many consideration. |

---

## Registry Safety

No component registry or third-party UI block is used. The page remains semantic HTML, CSS, Canvas, and native browser APIs; registry vetting is not applicable.

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: PASS
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: PASS
- [x] Dimension 5 Spacing: PASS
- [x] Dimension 6 Registry Safety: PASS
- [x] Dimension 7 Inventory Provenance: PASS — no component inventory exists because no design system or registry is used.

**Approval:** approved — 2026-11-22
