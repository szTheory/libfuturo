# Phase 12: Mac Browser Player UI Clarity Follow-up - Context

**Gathered:** 2026-11-22
**Status:** Ready for planning

<domain>
## Phase Boundary

Improve the current local API 7 browser player's visible clarity in three already-selected areas: organize running session actions so they scan together, keep the native file picker legible at narrow width when its browser-localized text is long, and explain the supported Atari 7800 NTSC `.a78` profile before selection. Preserve the existing local-only player contract, native picker, public API, controls, lifecycle behavior, and qualification boundaries.

</domain>

<decisions>
## Implementation Decisions

### Running control grouping
- Keep Pause/Resume and Stop together as session actions; keep Reset and Select visibly separate as console actions; keep audio status and Resume audio in a distinct audio group.
- Make Pause the primary action while a session is running and Resume the primary action while paused. Stop remains available but visually secondary.
- Preserve every existing control and its behavior. Do not add shortcuts or change the public API.

### Narrow localized picker readability
- Keep the native file input and its accessible name. Do not build a custom picker or add an application-wide localization system.
- At narrow widths, adjust the native selector button's compact spacing and let surrounding helper/status copy wrap. Do not echo user-controlled filename or path into custom text.
- Retain the existing 320 CSS-pixel and 200% zoom usability contract with no horizontal overflow.

### Supported profile guidance
- Add one concise inline hint near the picker that states this player accepts local Atari 7800 NTSC `.a78` content through its supported profile.
- Keep the existing no-save, no-PAL, and no broad title-compatibility claims accurate. Avoid API jargon unless needed to distinguish the supported profile.

### the agent's Discretion
- Choose the smallest semantic HTML/CSS grouping that works across the already-supported browser route.
- Choose exact copy and narrow-screen spacing while retaining the approved UI-SPEC's typography, contrast, focus, and 44px control-height rules.
- Update the existing Node browser-host tests and use the current installed-player route and a rendered capture to verify the changed source. Add no dependency.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Phase scope and user-selected findings
- `.planning/workstreams/browser-host/ROADMAP.md` — Phase 12 scope and the v2.3 evidence boundaries.
- `.planning/workstreams/browser-host/REQUIREMENTS.md` — accepted player, accessibility, qualification, and documentation contracts.
- `.planning/workstreams/browser-host/milestones/v2.3-MILESTONE-AUDIT.md` — audit snapshot and remaining non-blocking debt; it predates Phase 12 and is not final archive clearance.
- `.planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-UI-REVIEW.md` — the maintainer-selected running-controls, localized picker, and profile-guidance findings.
- `.planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-UI-SPEC.md` — approved native-control, spacing, contrast, copy, and accessibility rules.
- `.planning/WORKFLOW.md` — project workflow, evidence, test, and review defaults.

### Product implementation and checks
- `examples/web-player/index.html` — current semantic player structure, labels, help copy, and action containers.
- `examples/web-player/player.css` — current visual system, control grouping, and narrow-width rules.
- `examples/web-player/player.mjs` — current player state and action visibility behavior.
- `tests/browser/mac-player-host.test.mjs` — existing DOM/CSS behavior tests and fixture patterns.
- `scripts/check-browser-host-worktree.sh` — isolated source snapshot and native/API 8 route entry points.
- `scripts/check-browser-macos-player.sh` — bounded current-source build and visible Mac qualification route.
- `.planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/evidence/11-final-source-mac-player-qualification.json` — latest Mac qualification and its scope limits.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `#session-actions`, `#console-actions`, and `.audio-status` already separate the main control families in the DOM; refine their visual grouping instead of introducing a component framework.
- The existing `button-primary` class and state-driven visibility in `updateControls()` can express Pause/Resume emphasis without changing lifecycle logic.
- The `max-width: 360px` media query already owns the narrow picker and button adjustments.

### Established Patterns
- Product UI is semantic HTML, native controls, CSS, Canvas, and browser APIs; there is no frontend framework or dependency to add.
- Keep picker feedback adjacent and accessible through `aria-describedby`; never expose raw paths or basenames in custom copy.
- Tests use Node built-ins and a minimal DOM/CSS harness; keep test instrumentation out of shipped assets.

### Integration Points
- Changes connect the page markup and styles to existing DOM assertions in `tests/browser/mac-player-host.test.mjs`.
- The built product still qualifies through the installed API 7 consumer and current pinned visible Mac browser route; API 8 remains a separate regression row.

</code_context>

<specifics>
## Specific Ideas

The maintainer already selected the order: group running controls first, fix picker readability at narrow widths second, and clarify the accepted A78/NTSC profile third. The native picker remains in place. Keep the result concise and calm; the product's local-only contract and clear playback path are its strongest character.

</specifics>

<deferred>
## Deferred Ideas

- Custom picker, application-wide localization, additional controls or shortcuts, additional profiles, and broader title/browser/platform compatibility claims remain outside this closure phase.
- The existing hosted exact-source gate, Phase 11 Nyquist reconciliation, Phase 10 cleanup review warning, and Phase 11 medium security item remain separately tracked.

</deferred>

---

*Phase: 12-Mac Browser Player UI Clarity Follow-up*
*Context gathered: 2026-11-22*
