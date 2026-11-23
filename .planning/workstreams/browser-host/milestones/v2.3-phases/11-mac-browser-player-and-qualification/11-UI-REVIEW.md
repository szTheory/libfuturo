# Phase 11 — UI Review

## Final current-source critique (2026-11-22)

**Method:** Two independent Impeccable assessments reviewed the latest native Chrome captures and the current player source. The captures show the empty state only; state transitions were exercised by the separate 10-scenario qualification, but their visual treatment was not captured. The source detector scanned `examples/web-player/index.html` and returned `[]` (zero findings). No live overlay was injected.

**Design health:** Assessment A scored the six Impeccable pillars 18/24 (3/4 each). Its Nielsen scores are 28/40 — Good:

| # | Heuristic | Score | Key issue |
|---|---|---:|---|
| 1 | Visibility of system status | 3 | The empty state is clear; changing states are source-only in this review. |
| 2 | Match between system and real world | 3 | `.a78` and API/profile terminology assume some emulator knowledge. |
| 3 | User control and freedom | 3 | Source provides session controls and replacement warning; those active states are not pictured. |
| 4 | Consistency and standards | 3 | Native browser file-picker text is French within the English page. |
| 5 | Error prevention | 3 | Input constraints and replacement warning are in source; error state not pictured. |
| 6 | Recognition rather than recall | 3 | File and game-key instructions are visible. |
| 7 | Flexibility and efficiency | 2 | Session controls have no shortcut path. |
| 8 | Aesthetic and minimalist design | 3 | Restrained dark/amber palette; blank playfield dominates before content is selected. |
| 9 | Error recovery | 3 | Recovery messages exist in source; no error state is pictured. |
| 10 | Help and documentation | 2 | Inline controls/privacy help is present, with little explanation of the file format/profile terms. |
| **Total** |  | **28/40** | **Good** |

The native screenshots are [default](evidence/11-final-mac-player-default.png), [320 CSS px](evidence/11-final-mac-player-320.png), and [actual 200% zoom](evidence/11-final-mac-player-200-percent.png). The 320px and zoom measurements both report a 320px document width. At 320px, the browser-owned French file-selection text truncates; this is a minor native-control fit issue. At 200% the page scrolls vertically as expected. The empty black playfield is part of the specified no-cartridge state.

**Cognitive load:** One checklist failure: minimal choices. The running state exposes five controls (Choose file, Pause, Stop, Reset, Select), and may expose Resume audio as a sixth. Keep these required controls but separate session actions from console actions visually. No decision point reaches eight options.

**Working well:** The next action is obvious in the empty state; local-only/no-save copy gives useful privacy reassurance; product details (Atari 7800, NTSC, `.a78`, game keys) give the page a clear identity. Keyboard labels, visible focus styling, and the canvas name are present in source.

**Priority observations:**

1. **[P2] Running controls can compete.** Visually separate file replacement, session, and console actions while preserving the required controls. Suggested command: `$impeccable layout`.
2. **[P3] Native picker localization and truncation.** At narrow width, the English label sits above browser-provided French text and the selected-file string truncates. Keep the native picker unless the product's language policy changes. Suggested command: `$impeccable harden`.
3. **[P3] Explain `.a78` briefly.** A first-time user may not know what file to choose; “API 7 NTSC profile” also assumes emulator terminology. Suggested command: `$impeccable clarify`.

**Personas:** Jordan (first-timer) sees the next action but may not know what an `.a78` file is; Alex (power user) has no session-control shortcuts and sees five running actions; Sam (accessibility-dependent) benefits from native labels and live-region/source semantics, but screenshots do not establish screen-reader announcements or focus behavior. The API7/profile mismatch in the specification body copy was aligned to the existing implementation; no runtime code changed for that copy cleanup.

**Evidence limits:** The source detector does not evaluate layout and found no source rules to report. The actual Mac qualification screenshots were inspected. No browser-based detector scan or overlay injection was run, so no user-visible overlay exists. The critiques do not establish OS dialog state; the qualification report records mock-Keychain mode only. The full route outcome and exact hashes are in [local qualification](evidence/11-local-qualification.md).

---

## Historical review and superseded diagnostics (2026-11-21)

**Audited:** 2026-11-21
**Baseline:** Approved [11-UI-SPEC.md](11-UI-SPEC.md)
**Screenshots:** Historical saved captures inspected (default, 320 CSS px, and 200% zoom); no new capture was taken. The captures predate the post-audit source changes, so they are not current-source qualification.
**Interaction captures:** Not captured in this historical review. Later user clarification established that the screenshot was old and the dialog had not recurred for a long time. The old timestamp correlation remains inconclusive and is not evidence of a current prompt. No saved report captures the old Keychain dialog, child-process arguments, or Keychain activity, so its source and effects remain unproven; see the [historical timestamp correlation](evidence/11-05-readiness-isolation.md#saved-mac-report-correlation-and-the-native-stop). A later smoke used the mock-keychain flag but failed before Wasm readiness and did not record dialog state; the final current-source native route subsequently passed and is recorded above.

## Pillar Scores

| Pillar | Score | Key Finding |
|---|---:|---|
| 1. Copywriting | 4/4 | Product copy matches the contract; native picker labels follow the French browser locale. |
| 2. Visuals | 3/4 | The simple player hierarchy is appropriate, but the saved “default” screenshot is actually taken after browser zoom. |
| 3. Color | 4/4 | CSS colors and accent use match the approved palette. |
| 4. Typography | 4/4 | System type, sizes, line heights, and weights match the spec. |
| 5. Spacing | 3/4 | Spacing follows the 4px scale and the 320px capture has no horizontal overflow; localized native filename text is crowded. |
| 6. Experience Design | 1/4 | **BLOCKER:** Reset and Select are visible before a session is running, contrary to the state contract. |

**Overall: 19/24.** The Experience Design blocker prevents this from being a clean UI sign-off.

## Post-review disposition (2026-11-21)

The scores and findings above describe the historical captured source. Two findings now have focused source fixes:

1. The empty/paused Reset and Select controls are hidden by `.console-actions[hidden] { display: none; }`; tests cover empty, running, and paused states plus the CSS override.
2. The harness now saves `mac-player-default.png` before sending the real browser zoom shortcut; a source-order regression guards that capture sequence.

The focused player suite passes 63/63 after these changes. These are implementation-level results only: the screenshot predates the fixes, and no updated native capture was made because the CFT Keychain dialog source remains unconfirmed. The small-width French native file chooser truncation remains a minor visual warning; the native control stays in place to preserve the accepted contract. Final rendered UI sign-off is pending a safe, current-source native route.

## Top 3 Priority Fixes

1. **Hide console actions outside a running session — BLOCKER.** `#console-actions` has the HTML `hidden` attribute and `updateControls()` toggles it, but `.console-actions { display: flex }` overrides the browser’s default hidden presentation. The empty-state captures show Reset and Select even though no cartridge is selected. Keep `[hidden]` authoritative in CSS and cover initial, paused, and running states with a focused regression.
2. **Correct default screenshot timing — WARNING.** The route captures `mac-player-default.png` after the 200% zoom scenario and restores window bounds without restoring browser zoom. Capture the default image before changing zoom, or reset zoom and assert it before labeling the image as default. Existing screenshots are historical; no relaunch was performed for this review.
3. **Recheck the native file control at 320px — WARNING.** In the French-locale capture the browser’s native “no file chosen” text is truncated beside the large chooser button. The native control remains usable and the contract explicitly favors it; if further polish is needed, reduce only the file-selector button’s narrow-screen padding and verify without replacing the native picker or echoing the filename elsewhere.

## Detailed Findings

### Pillar 1: Copywriting (4/4)

- `examples/web-player/index.html:25-35,82-90` matches the empty-state, local-only, keyboard, audio, and compatibility-limit copy in the UI spec.
- The 320px screenshot shows browser-owned French text in the native file input. This is the browser’s locale, not application copy; the app does not display a custom path or filename.

### Pillar 2: Visuals (3/4)

- The source uses a two-column player at wide widths and stacks the compact control panel above the playfield below 760px (`examples/web-player/player.css:51-56,143-147`). The saved 320px image is readable and has no horizontal overflow.
- The saved default image is not a trustworthy default-layout reference: it is captured after the zoom shortcut, and browser zoom is not reset before capture. Re-capture only when the existing Keychain stop is resolved.
- The restrained palette and native controls suit this small utility player. No redesign is warranted by this review.

### Pillar 3: Color (4/4)

- `examples/web-player/player.css:6-16` defines the exact dominant, secondary, text, muted, accent, and error colors from the approved contract.
- The accent is limited to the native file-selector button, primary action, and visible focus outline (`:focus-visible`, lines 70-80 and 108-110). The focus treatment also has a forced-colors alternative.

### Pillar 4: Typography (4/4)

- `examples/web-player/player.css:3,26-27,39-40,66-69,113` uses the specified system font, 14/16/20/28px roles, and 400/600 weights. The screenshots retain legible text at 320px and 200% zoom.

### Pillar 5: Spacing (3/4)

- The spacing tokens in `examples/web-player/player.css:12-16` are all multiples of 4; the 320px breakpoint uses 8px outer gutters and the saved narrow capture reports no horizontal scroll.
- The native chooser’s translated status text has little room beside the file button at 320px. This is a minor fit issue, not a reason to replace the native control.

### Pillar 6: Experience Design (1/4)

- **Historical blocker, resolved in current source — `examples/web-player/player.css`.** `.console-actions` uses `display: flex`, but current CSS includes `.console-actions[hidden] { display: none; }`, so the HTML `hidden` state remains authoritative. The current source test covers initial visibility; the old screenshots that showed the controls are historical and do not reflect the current CSS.
- The page provides a single live status, clear recovery text, native keyboard-accessible actions, and a visible playfield focus instruction. This review did not repeat those interactions because no browser was launched.

## Evidence and Limits

- Inspected saved captures: `build/browser-host-worktree/mac-player-20261121T134238Z-50862/mac-player-build/evidence/mac-player-default.png`, `mac-player-320.png`, and `mac-player-200-percent.png`.
- The route records the pre-zoom layout at 1200 CSS pixels and DPR 2, then observes DPR 4 after zoom. It captures `mac-player-default.png` after the zoom scenario and restores window bounds only; the browser zoom remains changed. Treat that image as post-zoom, not as a default desktop screenshot.
- The screenshots predate the security-driven implementation changes and cannot qualify the current source. No new screenshots or interaction captures were created. No component registry is used.

## Files Audited

- `.planning/workstreams/browser-host/phases/11-mac-browser-player-and-qualification/11-UI-SPEC.md`
- `examples/web-player/index.html`
- `examples/web-player/player.css`
- `examples/web-player/player.mjs`
- `tests/browser/mac-player.mjs`
- The three saved screenshots listed above

## Current-source Linux capture review (2026-11-21)

The isolated Phase 11 plan captured the current empty player in pinned Linux/amd64 headless Chrome at 1200x900 and 320x900 CSS pixels. The digest-bound captures and the independent Impeccable assessments are recorded in [the 11-06 evidence review](evidence/11-06-linux-ui-review.md). This review is additive to the historical notes above; it does not replace them or change the accepted UI-SPEC.

The empty state reads clearly and the 320px image visibly stacks the player sections. The captured Linux typography appears monospaced although source declares the approved system sans-serif stack; the cause is unknown and should be checked in a supported platform render. Source review also found a 40px `.button-small` (the spec requires 44px at 320px), missing Shift rejection in playfield shortcuts, and two status/profile copy mismatches. A reviewer also flagged the selected-file state's concurrent picker and Start accents; that state was not captured and needs confirmation in a later isolated render. The 320px horizontal-width value is `scrollWidth=305` vs `innerWidth=320`; since `clientWidth` was not recorded, the numeric check can miss scrollbar-width overflow. The screenshot shows no obvious clipping, but the measurement does not strictly prove no overflow.

`impeccable` was unavailable on PATH during this earlier review and no deterministic detector result was produced then. No host browser, overlay, or Keychain operation was performed. These local screenshots do not establish native Mac appearance, actual browser 200% zoom, keyboard flow, screen-reader behavior, gameplay/audio, or hosted status. The 06:03 report confirms our runner visibly launched the pinned CFT app bundle, making that launch possibly the Chrome window in the screenshot; the report does not capture the dialog or Keychain activity, so prompt cause and effects remain unproven and the native launch remains stopped.

## Current-source polish disposition (2026-11-22 UTC)

The current source now addresses the 11-06 critique's 44px control-height gap, Shift-modified shortcut capture, profile/status copy drift, and selected-file accent hierarchy. The profile/status, selected-state CSS contract, Shift behavior, and 44px minimum are covered by the focused player-host suite (19/19 passed). The complete current-source package/consumer/readiness chain is summarized in [the UI polish readiness note](evidence/11-ui-polish-readiness.md), with source-bound reports alongside it.

This was not a rendered UI review: no new screenshot was captured after the edits. The latest isolated Linux/amd64 readiness run confirms the selected-file status and fixture admission but did not click Start or capture the page. Native macOS, actual 200% zoom, keyboard/focus, screen-reader, playback/audio, and hosted exact-source checks remain unrun or pending. The Linux monospaced rendering observation remains unexplained. Keep UI signoff open and native Chrome fail-closed; the 06:03 report confirms our visible CFT app launch and makes it possibly the source of the window, while prompt cause and Keychain effects remain unproven.

## Periodic Impeccable source scan (2026-11-22 UTC)

The installed Impeccable context was loaded for `examples/web-player/index.html`, and `impeccable detect --json examples/web-player/index.html` returned an empty findings array. That is a markup-source scan result, not a layout or accessibility signoff. I inspected the saved wide and 320px Linux captures again; they predate the latest copy/control refinements and show monospaced text despite the system sans-serif declaration. The cause remains unknown, so no font change is justified from these captures. No new screenshot was captured because the immutable Phase 11 capture route refuses to overwrite its existing evidence and the currently safe browser route does not produce a new UI capture. The remaining useful step is a fresh current-source capture through an isolated route that preserves those original screenshots; native macOS remains stopped.


## Maintainer correction (2026-11-22)

The maintainer clarified that the supplied screenshot was old and the Keychain dialog has not recurred for a long time. The timestamp-based source attribution in this document is speculative; proximity does not establish that the runner caused the historical dialog or indicate a current issue. See [the later native executor diagnostic](evidence/11-native-cft-shell-diagnostic-2026-11-22.md).
