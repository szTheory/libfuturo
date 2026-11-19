---
phase: "3"
slug: "a78-console-select"
status: approved
reviewed_at: "2026-11-19T17:42:31.499Z"
shadcn_initialized: false
preset: none
created: "2026-11-19"
---

# Phase 3 — UI Design Contract

> Interaction contract for the native macOS Game > Select action. Preserve the existing AppKit player and its system menu behavior; this phase adds one menu command and no new window content.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none — native AppKit system controls |
| Preset | not applicable |
| Component library | AppKit; no third-party UI library |
| Icon library | none required |
| Font | macOS system semantic/menu fonts; no bundled typeface |

Keep the current native menu hierarchy and platform appearance. Do not add a custom theme, web styling tokens, new UI framework, dependency, or decorative UI. The Game menu remains native AppKit and is owned by the existing application delegate and menu validation path.

## Native Menu Interaction

- In the standard NTSC player build, add **Select** to the existing **Game** menu after **Reset** and before **Pause**. Use a standard `NSMenuItem` and the existing `NSMenuItemValidation` pattern. Preserve all current menu items and their order relative to each other.
- The visible menu title is `Select`; its accessible action is `Game > Select`. Leave its key equivalent empty and do not assign a modifier, icon, checkmark, or alternate keyboard mapping. AppKit menu navigation remains available.
- Validate the item as enabled only for a ready, advancing, supported `muhtari-ntsc-v1` session. Keep it disabled when there is no ready supported session, while paused, or while the session is otherwise unavailable. Do not expose the action in unsupported profile targets.
- Treat Select as a one-shot command, not a persistent mode: never show a checked/toggled state. AppKit's normal enabled/disabled menu presentation communicates availability to keyboard and assistive-technology users.
- Activating Select queues one pulse through the serialized host session. Consume it only after one successful guest advance; the next successful advance carries released Select. Non-advancing work and recoverable failures retain the pending pulse, repeated pending activations coalesce, and terminal failure or session replacement clears it. Preserve existing Pause, Reset, held-input, focus-loss, and close/drain behavior.
- This action introduces no confirmation dialog, window control, custom color, or additional spacing. There is no destructive or persistent effect.

**Sources:** Phase 3 `03-CONTEXT.md` decisions; `REQUIREMENTS.md` HOST-03/HOST-04; v1.1 research summary; Phase 1 UI contract and the existing AppKit Game menu/validation conventions in `LFHostApplication.m`.

---

## Spacing Scale

Use the existing native AppKit spacing conventions and point-based project scale from Phase 1. This action adds no view geometry or custom menu spacing; AppKit owns menu row height, separators, and hit targets.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4 pt | Base alignment increment; no new spacing introduced |
| sm | 8 pt | Compact grouping; no new spacing introduced |
| md | 16 pt | Default element spacing; no new spacing introduced |
| lg | 24 pt | Section spacing; no new spacing introduced |
| xl | 32 pt | Layout gaps; no new spacing introduced |
| 2xl | 48 pt | Major section breaks; no new spacing introduced |
| 3xl | 64 pt | Page-level spacing; no new spacing introduced |

Exceptions: none. Native menu metrics remain system-owned.

---

## Typography

Use AppKit's system menu font and native rendering for all menu rows. Let macOS resolve menu sizing, line height, disabled appearance, and accessibility scaling; do not set custom fixed sizes or weights for this single action.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Game menu title | AppKit system menu size | Regular (system default) | AppKit default |
| Select action label | AppKit system menu size | Regular (system default) | AppKit default |
| Disabled Select label | AppKit system menu size | Regular (system default) | AppKit disabled-state rendering |

No new typography scale or typeface is introduced. This follows the Phase 1 native-system-font contract.

---

## Color

AppKit and the user's macOS appearance own menu colors. A 60/30/10 surface ratio and fixed hex colors do not apply to this system-rendered menu; do not override native menu colors.

| Role | Value | Usage |
|------|-------|-------|
| Dominant (60%) | AppKit/macOS menu appearance | System-owned menu surface; no app-specific color assignment |
| Secondary (30%) | AppKit/macOS menu appearance | System-owned menu rows and separators; no app-specific color assignment |
| Accent (10%) | macOS system accent and selection colors | OS-provided menu highlight, keyboard focus, or active-selection feedback only |
| Destructive | None | Select is non-destructive |

Accent reserved for: native OS focus, hover, and selected-menu-item indication only. Do not add a custom Select tint or brand treatment.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | `Select` — visible title and accessible action path **Game > Select** |
| Empty state heading | Not applicable — this phase adds no list, content surface, or empty-state UI |
| Empty state body | Not applicable — availability is expressed by the native disabled menu item |
| Error state | No Select-specific error copy or dialog. The item disables when the session is unavailable; existing host failure feedback owns any session error. |
| Destructive confirmation | None — Select queues a transient guest input pulse and changes no persistent data. |

---

## Accessibility Contract

- Keep the standard native menu structure, visible title `Select`, and accessible action path `Game > Select`.
- Keep the menu item keyboard navigable with normal AppKit behavior and no shortcut. Do not create an icon-only or checkable control.
- Expose actual availability through AppKit's enabled/disabled menu state. The item is enabled only for a ready, advancing supported NTSC session and disabled while paused or otherwise unavailable.
- Do not announce a persistent selected value: the command is a pulse, not a toggle. Do not introduce a custom accessibility announcement unless required by an existing host convention.
- Respect the user's system menu font, appearance, contrast settings, and accessibility scaling. Do not reduce the native menu hit target or replace platform focus indication.

---

## UI Considerations

Applicable state considerations resolved: 4 covered, 0 backstop, 0 unresolved. The menu action is a navigation/interactive-control item; empty, populated, partial, and zero/one/many collection states do not apply.

| Category | Element(s) | Status | Resolution / Reason |
|----------|------------|--------|---------------------|
| loading | Game > Select menu item | ✅ covered | Keep the item disabled while the player is opening content or the session is otherwise not ready; render no custom loading affordance. |
| error | Game > Select menu item | ✅ covered | A failed or unavailable session leaves the item disabled; use the existing host session failure path and add no Select-specific error message. |
| overflow | Game menu | ✅ covered | Keep the short `Select` label in the native Game menu. AppKit owns menu layout and scrolling if platform menu content exceeds available screen space. |
| long-text | Select menu label | ✅ covered | The label is the fixed, short word `Select`; no truncation or wrapping treatment is needed. |

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | none | Not applicable — no shadcn initialization; native AppKit only |
| Third-party registries | none | None declared or used |

---

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS
- [ ] Dimension 7 Inventory Provenance: PASS — no installed design system/component inventory

**Approval:** pending
