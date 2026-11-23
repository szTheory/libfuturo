# Phase 12: Mac Browser Player UI Clarity Follow-up - Research

**Researched:** 2026-11-22  
**Domain:** Static browser player UI and native Mac browser qualification  
**Confidence:** HIGH

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Keep Pause/Resume and Stop together as session actions; keep Reset and Select visibly separate as console actions; keep audio status and Resume audio in a distinct audio group.
- Make Pause the primary action while a session is running and Resume the primary action while paused. Stop remains available but visually secondary.
- Preserve every existing control and its behavior. Do not add shortcuts or change the public API.
- Keep the native file input and its accessible name. Do not build a custom picker or add an application-wide localization system.
- At narrow widths, adjust the native selector button's compact spacing and let surrounding helper/status copy wrap. Do not echo user-controlled filename or path into custom text.
- Retain the existing 320 CSS-pixel and 200% zoom usability contract with no horizontal overflow.
- Add one concise inline hint near the picker that states this player accepts local Atari 7800 NTSC `.a78` content through its supported profile.
- Keep the existing no-save, no-PAL, and no broad title-compatibility claims accurate. Avoid API jargon unless needed to distinguish the supported profile.

[VERIFIED: .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-CONTEXT.md:16-28]

### the agent's Discretion
- Choose the smallest semantic HTML/CSS grouping that works across the already-supported browser route.
- Choose exact copy and narrow-screen spacing while retaining the approved UI-SPEC's typography, contrast, focus, and 44px control-height rules.
- Update the existing Node browser-host tests and use the current installed-player route and a rendered capture to verify the changed source. Add no dependency.

[VERIFIED: 12-CONTEXT.md:30-33]

### Deferred Ideas (OUT OF SCOPE)
- Custom picker, application-wide localization, additional controls or shortcuts, additional profiles, and broader title/browser/platform compatibility claims remain outside this closure phase.
- The existing hosted exact-source gate, Phase 11 Nyquist reconciliation, Phase 10 cleanup review warning, and Phase 11 medium security item remain separately tracked.

[VERIFIED: 12-CONTEXT.md:87-91]
</user_constraints>

## Summary

This phase is limited to three presentation changes in the current local API 7 player. Keep changes in existing HTML, CSS, browser JavaScript, and Node tests. Add the fixed profile hint beside the native picker and include its chosen element ID in both the input's initial aria-describedby and the base list rebuilt by updateControls(). Adjust the existing narrow breakpoint and reuse the existing action groups. Leave lifecycle handlers, native selection, public API, and file custody unchanged. [VERIFIED: 12-CONTEXT.md:6-9,64-76; 12-UI-SPEC.md:96-101; examples/web-player/index.html:29-72; examples/web-player/player.mjs:78-101]

**Primary recommendation:** Make the mutually exclusive Pause and Resume controls use the existing primary styling while Stop remains secondary; retain separate console and audio groups. At the existing 360px breakpoint, compact only the native selector button and let fixed surrounding copy wrap. Extend the DOM/CSS tests and the installed-player route. Current screenshots are captured after Stop, so add a running-state crop for the changed actions; exclude the picker row because the selected native control can expose the fixture basename. [VERIFIED: index.html:44-72; player.mjs:78-101; player.css:90-123,156-162; tests/browser/mac-player.mjs:653-702,714-737]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Session, console, and audio action hierarchy | Browser / Client | — | Existing page elements whose visibility follows browser-side guest state. [VERIFIED: index.html:44-72; player.mjs:78-101] |
| Picker hint and accessible description | Browser / Client | — | Page markup plus client-side aria-describedby updates. [VERIFIED: index.html:26-42; player.mjs:88-92] |
| Narrow picker and wrapping copy | Browser / Client | — | Existing responsive CSS owns selector and control layout. [VERIFIED: player.css:69-80,156-162] |
| Installed API 7/rendered qualification | Browser / Client | Local test harness | Existing route builds the installed consumer, serves loopback assets, and uses pinned visible Chrome. [VERIFIED: check-browser-host-worktree.sh:219-228; REQUIREMENTS.md:16-18] |

## Existing Acceptance Boundaries

Phase 12 has no new requirement IDs assigned; the roadmap field says "**Requirements**: TBD". Treat completed HOST-12, HOST-13, and ACCESS-01 as regression boundaries, not reopened product scope. [VERIFIED: ROADMAP.md:95-100; REQUIREMENTS.md:16-18]

- HOST-12: “select one local `.a78` file through a labeled native picker” and “without uploading or persisting the file bytes, filename, or path.” [VERIFIED: REQUIREMENTS.md:16]
- HOST-13: “supports pause/resume, hidden-page cleanup, stop, and clean reopen without stale input, frame, or audio callbacks.” [VERIFIED: REQUIREMENTS.md:17]
- ACCESS-01: “usable layout at 320 CSS-pixel width and 200% zoom.” [VERIFIED: REQUIREMENTS.md:18]

## Standard Stack

| Technology | Version | Purpose | Why Standard |
|---|---|---|---|
| Semantic HTML and browser-native controls | Existing | Labels, picker, action groups | Approved UI contract keeps native controls and semantic structure. [VERIFIED: 12-UI-SPEC.md:17-27,96-101] |
| CSS | Existing | Action grouping and narrow picker spacing | Stylesheet already owns action groups and max-width 360px rules. [VERIFIED: player.css:90-96,156-162] |
| Browser JavaScript/Web APIs | Existing | Visibility and accessible description updates | updateControls() derives action visibility and picker descriptions. [VERIFIED: player.mjs:78-101] |
| Node built-ins: node:test, node:assert/strict | Node v26.10.0 here | Focused DOM/CSS tests | Existing tests import built-in modules; no package is needed. [VERIFIED: mac-player-host.test.mjs:1-5; node --version] |

No package install or Package Legitimacy Audit is applicable; the context and UI spec both say add no dependency. [VERIFIED: 12-CONTEXT.md:30-33; 12-UI-SPEC.md:21-27]

### Alternatives Considered

| Instead of | Use | Tradeoff |
|---|---|---|
| Custom picker or localization framework | Existing native file input | Preserves the accessible control; browser-localized text remains browser-owned. [VERIFIED: 12-CONTEXT.md:21-24; 12-UI-SPEC.md:98-101] |
| Component/styling framework | Existing semantic HTML/CSS | No component system is needed for these page-level changes. [VERIFIED: 12-UI-SPEC.md:17-27] |

## Project Constraints (from AGENTS.md)

- Current user decisions govern; preserve the selected scope, public API, local-only behavior, controls, lifecycle, and qualification boundaries. [VERIFIED: AGENTS.md:7,15,26-34; 12-CONTEXT.md:6-9]
- Use the static player and public installed consumer; do not add a frontend framework or dependency. [VERIFIED: AGENTS.md:33-34; 12-UI-SPEC.md:17-27; ROADMAP.md:82]
- Keep PII and raw content out of tracked files, logs, fixtures, and evidence; use generated lawful fixtures. [VERIFIED: AGENTS.md:43; 12-UI-SPEC.md:90,98-101; ROADMAP.md:82]
- Preserve API 7 Mac evidence and the separate API 8 regression; hosted exact-source binding and other listed debt remain separately tracked. [VERIFIED: 12-CONTEXT.md:74-76,90-91; STATE.md:81-94]
- Preserve the shared mixed worktree and verify at the shipped consumer boundary; report exact check scope. [VERIFIED: AGENTS.md:38-42; WORKFLOW.md sections “Plan verification early” and “Execution summaries and verification”; STATE.md:84,114-116]
- Retain pinned Chrome, temporary HOME/profile, mock-Keychain, cleanup, and foreground-restoration safeguards. If an OS Keychain prompt appears, cancel and stop native browser launches until diagnosed; never reset the system Keychain. The report's mock-Keychain mode does not establish system-Keychain isolation. [VERIFIED: WORKFLOW.md section “Browser qualification keychain isolation”; STATE.md:90]

## Architecture Patterns

### Data Flow

    User
      -> native picker and named controls
      -> static HTML/CSS + existing browser-side state
      -> installed API 7 Wasm consumer
      -> canvas output and status/audio feedback

The static player runs in the browser; the installed API 7 consumer remains the runtime boundary. [VERIFIED: ROADMAP.md:82; index.html:9-10,23-96; player.mjs:78-101; REQUIREMENTS.md:16-18]

### Recommended Project Structure

No new product directories are needed. Edit examples/web-player/index.html and player.css; update player.mjs only so the hint ID survives updateControls(); add focused assertions to tests/browser/mac-player-host.test.mjs. For active-state evidence, extend tests/browser/mac-player.mjs, tests/browser/mac-player-build.test.mjs, and the screenshot allowlist in scripts/check-browser-host-worktree.sh. [VERIFIED: 12-CONTEXT.md:50-57,64-76; player.mjs:88-92; mac-player-build.test.mjs:307-327; check-browser-host-worktree.sh:99-105]

### Reuse Existing Action Groups

Keep existing elements, IDs, handlers, and state visibility. Pause/Resume are state-exclusive; make the visible action primary and Stop secondary. Preserve the separate console group and audio divider. [VERIFIED: index.html:44-72; player.mjs:78-101; player.css:90-123; 12-UI-SPEC.md:75,96-97]

### Keep the Hint in the Rebuilt Accessible Description

updateControls() replaces the picker's description from a base list, then conditionally appends replacement-session help. Add the new hint's ID to the initial HTML attribute and the base list. Test empty, ready, running, paused, and replacement-warning states. [VERIFIED: index.html:26-42; player.mjs:88-92; mac-player-host.test.mjs:301-348; 12-UI-SPEC.md:98]

### Extend the Existing 360px Breakpoint

At 360px and below, the approved rule is “set the native file-selector button padding to 8px on each side and its right margin to 4px; keep its minimum height at 44px.” Let helper/status/profile copy wrap. Do not shrink text or replace the native control. [VERIFIED: 12-UI-SPEC.md:60,99-100; player.css:69-80,156-162]

**Anti-patterns:** Do not move handlers or change IDs, introduce a custom picker, override hidden semantics, echo a basename/path, or change guest lifecycle. Current CSS preserves hidden console actions and focused tests cover visibility. [VERIFIED: player.mjs:27-44,78-101; player.css:90-96; mac-player-host.test.mjs:301-329; 12-UI-SPEC.md:90,98-101]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Local file selection | Custom picker, upload, localization UI | Existing native file input | Preserves accessible picker and local-only contract. [VERIFIED: 12-CONTEXT.md:21-24; 12-UI-SPEC.md:98-101] |
| Action behavior | New state machine/handlers | Existing updateControls() and controls | Avoids lifecycle regressions. [VERIFIED: player.mjs:78-101; mac-player-host.test.mjs:301-329,385-433] |
| Responsive layout | New layout system/dependency | Existing CSS breakpoint and spacing | Contract defines 360px adjustment and 320px/200% behavior. [VERIFIED: player.css:12-16,150-162; 12-UI-SPEC.md:31-45,94-101] |

## Common Pitfalls

1. **Hint omitted from later ARIA updates:** updateControls() replaces aria-describedby; update the base list as well as initial markup and test across states. [VERIFIED: player.mjs:88-92; mac-player-host.test.mjs:301-348]
2. **Capture misses running controls:** Current screenshots happen after Stop, so they do not show action hierarchy. Add a running-state crop while Pause, Stop, Reset, and Select are visible. [VERIFIED: mac-player.mjs:653-702,714-737,789-796]
3. **Capture leaks native filename:** A full-page capture during a selected session can record the browser-owned basename. Crop out the input row; retain empty-state 320px/zoom images for picker spacing and hint wrapping. [VERIFIED: 12-UI-SPEC.md:90,98-101; mac-player.mjs:695-737]
4. **Emulated width mistaken for actual zoom:** Keep 320 CSS-pixel measurement and real browser zoom separate; route checks actual ratio, width, and overflow. [VERIFIED: mac-player.mjs:714-731,739-809; REQUIREMENTS.md:18]
5. **Presentation alters lifecycle/privacy:** Preserve IDs, handlers, visibility and file cleanup; current tests cover replacement, refusal/retry, state visibility, and key cleanup. [VERIFIED: index.html:44-72; player.mjs:78-101,408-479; mac-player-host.test.mjs:301-383,385-433,435-456]

## Code Examples

Existing state/description pattern, selected lines quoted verbatim:

    const running = sessionState === "running";
    const resumable = sessionState === "paused" || sessionState === "hidden";
    const fileDescriptions = ["file-help", "file-error"];
    if (!elements.fileReplacementHelp.hidden) fileDescriptions.push("file-replacement-help");
    elements.pause.hidden = !running;
    elements.resume.hidden = !resumable;
    elements.stop.hidden = !hasContent;
    elements.consoleActions.hidden = !running;

Source: examples/web-player/player.mjs:78-101. [VERIFIED: examples/web-player/player.mjs:78-101]

Existing narrow breakpoint, verbatim:

    @media (max-width: 360px) {
      .page { padding: var(--gap-sm); }
      .controls-panel { padding: var(--gap-sm); }
      .session-actions, .console-actions { gap: var(--gap-sm); }
      .button { max-width: 100%; }
      .screen-frame { padding: var(--gap-xs); }
    }

Source: examples/web-player/player.css:156-162. [VERIFIED: examples/web-player/player.css:156-162]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|---|---|---|---|---|
| Node.js | Focused tests and Mac route | Yes | v26.10.0 | None needed. [VERIFIED: node --version] |
| Docker daemon | Pinned Emscripten/API 7 build | Yes | Client 29.5.2; server linux/aarch64 | No build-route fallback. [VERIFIED: docker --version; docker info] |
| C compiler | Generated fixture helper | Yes | Apple Clang 21.0.0 | None needed. [VERIFIED: cc --version] |
| Native Mac host | Visible browser route | Yes | Darwin 25.6.0 arm64 | Route requires native macOS arm64. [VERIFIED: uname -srm; check-browser-macos-player.sh:21-24] |
| Chrome for Testing | Visible route and actual zoom | Cached | Pinned 158.0.8127.36 mac-arm64 archive; route validates digest. | Route extracts its per-run copy. [VERIFIED: shell ls -l; check-browser-macos-player.sh:39-46] |

The pinned value appears verbatim in the build script: readonly CFT_VERSION='158.0.8127.36'. [VERIFIED: scripts/check-browser-macos-player.sh:41]

## Validation Architecture

Nyquist validation is enabled and configured full test command is ./scripts/check.sh. [VERIFIED: .planning/config.json:21-53; exact values "nyquist_validation": true and "test_command": "./scripts/check.sh"]

| Check | Command | Purpose |
|---|---|---|
| Focused source test | node --check examples/web-player/player.mjs && node --test tests/browser/mac-player-host.test.mjs | Check updated DOM/CSS assertions and player syntax. |
| Full project suite | ./scripts/check.sh | Configured project test command; run at phase gate. |
| Current installed API 7 qualification | scripts/check-browser-host-worktree.sh mac-player | Build/install the consumer and run visible pinned Mac browser scenarios, 320px layout, and actual 200% zoom. |

The Mac build route itself runs the player syntax check, mac-player-build.test.mjs, mac-player-host.test.mjs, and C fixture syntax check before building. [VERIFIED: scripts/check-browser-macos-player.sh:84-90]

### Phase Behavior → Evidence Map

| Behavior | Test Type | Automated Command | Coverage |
|---|---|---|---|
| Primary Pause/Resume, secondary Stop, separate console/audio groups | DOM/CSS plus rendered crop | Focused test and Mac route | Source test exists; add active-state crop. [VERIFIED: mac-player-host.test.mjs:301-329,435-456; mac-player.mjs:653-702] |
| Fixed hint and persistent accessible description | DOM/CSS contract and browser route | Focused test and Mac route | Extend aria-describedby assertions across states. [VERIFIED: mac-player-host.test.mjs:301-348; player.mjs:88-92] |
| Narrow picker, wrapping, 320px and actual 200% overflow | CSS contract and rendered route | scripts/check-browser-host-worktree.sh mac-player | Current route verifies both width/zoom; hint appears in empty-state capture. [VERIFIED: mac-player.mjs:714-731,739-809; 12-UI-SPEC.md:99-100] |
| Lifecycle/privacy non-regression | Installed consumer plus visible qualification | scripts/check-browser-host-worktree.sh mac-player | Existing API 7 route; do not substitute smoke mode or API 8. [VERIFIED: REQUIREMENTS.md:16-18; mac-player-evidence.mjs:94-119] |

**Per task:** Run the focused Node test after edits.  
**Phase gate:** Run ./scripts/check.sh and scripts/check-browser-host-worktree.sh mac-player after the final UI change. Inspect current 320px and actual-zoom images plus the new active-control crop. The route briefly activates pinned Chrome for real zoom, then restores the prior foreground app. [VERIFIED: config.json:42; mac-player.mjs:739-809,798-804]

**Wave 0 gap:** Add the running-state crop; update mac-player-build.test.mjs, which currently expects exactly three screenshots, and the wrapper screenshot preservation allowlist. [VERIFIED: mac-player-build.test.mjs:315-327; check-browser-host-worktree.sh:99-105]

## Security Domain

Security enforcement is enabled at ASVS level 1; the project config values are "security_enforcement": true and "security_asvs_level": 1. Official ASVS 5.0.0 is stable and released 2025-05-30; current chapter names differ from the older generic template. [VERIFIED: .planning/config.json:50-53; CITED: https://asvs.owasp.org/; https://asvs.owasp.org/news/; [tagged v5.0.0 requirements CSV](https://github.com/OWASP/ASVS/raw/v5.0.0/5.0/docs_en/OWASP_Application_Security_Verification_Standard_5.0.0_en.csv)]

| ASVS 5.0.0 Category | Applies | Phase Control |
|---|---|---|
| V2 Validation and Business Logic | Inherited | Preserve file admission/refusal; no validation logic changes. [CITED: official CSV V2.2; VERIFIED: player.mjs:408-479; REQUIREMENTS.md:16] |
| V3 Web Frontend Security | Limited | Keep hint fixed in markup; never insert selected path/name into DOM text or evidence. [CITED: official CSV V3; VERIFIED: 12-UI-SPEC.md:90,98-101] |
| V5 File Handling | Inherited | Preserve native local selection and no upload/persistence; do not change byte handling. [CITED: official CSV V5; VERIFIED: player.mjs:408-479; REQUIREMENTS.md:16] |
| V6 Authentication | No | No account/authentication feature is added. [CITED: official CSV V6; VERIFIED: index.html:13-97] |
| V7 Session Management | No authenticated-session change | This is guest emulator lifecycle under HOST-13; preserve pause/hide/stop. [CITED: official CSV V7; VERIFIED: REQUIREMENTS.md:17; player.mjs:78-101,300-405] |
| V8 Authorization | No | No users, roles, or resource permissions are introduced. [CITED: official CSV V8; VERIFIED: index.html:13-97] |
| V11 Cryptography | No | No key, secret, or cryptographic behavior changes. [CITED: official CSV V11; VERIFIED: 12-CONTEXT.md:6-9,87-91] |

Known threat: a basename/path in custom copy or evidence reveals local content identity. Keep the hint fixed and crop the selected picker out of active-state evidence; the existing route checks names absent from page text and storage. [VERIFIED: 12-UI-SPEC.md:90,98-101; mac-player.mjs:695-702]

## State of the Art

No package, framework, or new rendering technique is warranted. Continue semantic HTML, native controls, CSS, Canvas, and browser APIs. [VERIFIED: 12-UI-SPEC.md:17-27,122-124]

## Assumptions Log

None. Scope and route are grounded in approved context/spec, source, and official ASVS documentation.

## Open Questions

None requiring maintainer input. Choose a unique hint ID and an action-area crop within approved discretion; do not change scope. [VERIFIED: 12-CONTEXT.md:30-33; 12-UI-SPEC.md:96-101]

## Sources

- Phase decisions/spec: .planning/workstreams/browser-host/phases/12-mac-browser-player-ui-clarity-follow-up/12-CONTEXT.md and 12-UI-SPEC.md.
- Product source: examples/web-player/index.html, player.css, player.mjs.
- Focused tests/route: tests/browser/mac-player-host.test.mjs, mac-player.mjs, mac-player-build.test.mjs.
- Route scripts: scripts/check-browser-host-worktree.sh and scripts/check-browser-macos-player.sh.
- Scope/status: browser-host REQUIREMENTS.md, STATE.md, ROADMAP.md, and milestones/v2.3-MILESTONE-AUDIT.md.
- Official tagged OWASP ASVS 5.0.0 requirements CSV: https://github.com/OWASP/ASVS/raw/v5.0.0/5.0/docs_en/OWASP_Application_Security_Verification_Standard_5.0.0_en.csv
- Official ASVS release page: https://asvs.owasp.org/

## Metadata

**Confidence breakdown:** Standard stack HIGH; architecture/pitfalls HIGH; ASVS applicability MEDIUM (official chapter labels are verified; applicability is a scoped assessment).  
**Research date:** 2026-11-22  
**Valid until:** 2026-12-22 for implementation patterns; re-check pinned route tools only if route changes.

