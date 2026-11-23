# Phase 12: Mac Browser Player UI Clarity Follow-up - Discussion Log

> **Audit trail only.** Decisions are captured in `12-CONTEXT.md`; this log preserves the alternatives considered.

**Date:** 2026-11-22
**Phase:** 12-Mac Browser Player UI Clarity Follow-up
**Areas discussed:** Running control grouping, narrow localized picker readability, supported profile guidance

---

The maintainer selected these three follow-ups and their order before the v2.3 audit. No new question was needed; this context carries those decisions forward.

## Running control grouping

| Option | Description | Selected |
|--------|-------------|----------|
| One undifferentiated cluster | Leave session, console, and audio actions visually mixed. | |
| Separate action families | Keep Pause/Resume and Stop together, Reset/Select separate, audio separate, and emphasize the current Pause/Resume action. | ✓ |

**Maintainer's choice:** Separate the running controls so the primary session action is easiest to scan.
**Notes:** Preserve all existing controls and behavior.

## Narrow localized picker readability

| Option | Description | Selected |
|--------|-------------|----------|
| Custom file-selection UI | Replace the browser's native picker. | |
| Tune native-control layout | Keep the native picker and accessible name; use compact narrow-screen spacing and wrapping around it. | ✓ |

**Maintainer's choice:** Keep the native picker and address French-localized truncation at narrow widths.
**Notes:** Do not echo the selected filename or path in custom copy.

## Supported profile guidance

| Option | Description | Selected |
|--------|-------------|----------|
| Existing page labels only | Rely on the title and footer to explain support. | |
| Inline eligibility hint | State near the picker that the player accepts local Atari 7800 NTSC `.a78` content. | ✓ |

**Maintainer's choice:** Add a short supported-profile hint before selection.
**Notes:** Do not imply broad title compatibility or API 8/PAL support.

## the agent's Discretion

- Exact semantic grouping, copy, and spacing remain implementation choices within `11-UI-SPEC.md`.
- No dependency or custom picker is selected.

## Deferred Ideas

- Application-wide localization, extra controls/shortcuts, profiles, and broader compatibility claims remain out of scope.
