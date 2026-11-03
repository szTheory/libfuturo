# Phase 07 — UI Review

**Audited:** 2026-11-03  
**Baseline:** Abstract 6-pillar standards and locked decisions in `07-CONTEXT.md`; no `UI-SPEC.md` exists.  
**Screenshots:** Not captured. This is a native AppKit app, and the responding server on port 8080 is the unrelated Traefik dashboard.  
**Interaction captures:** off (workflow.ui_interaction_capture is false)

The audit inspected source and existing evidence; it did not rerun automated checks. The preserved relocated-host report `build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt` records the nine nested host CTests passing for source commit `9cce985dd358eac6a0b0580a53e27634adba9d90`. Interaction findings below are code-derived; no interaction state was captured during this review.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Useful Open and error copy; a canceled initial picker leaves a blank canvas without an empty-state instruction. |
| 2. Visuals | 2/4 | The native smoke verifies presentation callbacks, but the RGB capture test builds a separate `CALayer` instead of capturing `LFHostView`. |
| 3. Color | 4/4 | Black letterbox chrome and the pinned 256-entry emulator palette keep app color usage deliberate; the adapter writes explicit RGBA. |
| 4. Typography | 3/4 | AppKit system fonts are consistent, but both controller mappings are compressed into one static footer line. |
| 5. Spacing | 2/4 | Footer geometry uses unrelated fixed coordinates and the resizable window declares no minimum content size. |
| 6. Experience Design | 2/4 | Error cleanup/retry is strong, but there is no visible loading state and the enabled Cmd+O menu item silently no-ops while opening. |

**Overall: 16/24**

---

## Top 3 Priority Fixes

1. **Capture pixels from the actual `LFHostView` or real window** — a regression that leaves the host canvas black or puts the image on the wrong layer can pass the current pixel oracle — make the registered display test exercise the production view/layer tree and compare literal RGB pixels there.
2. **Add visible unloaded and opening states** — after canceling the launch picker, the user sees an empty black area with no next step; during a slow open, only the button disables — show concise “No content loaded” and “Opening…” status text, then a ready state on first presented frame.
3. **Constrain the footer at narrow window sizes** — the resizable window has no minimum content size and the footer is laid out with fixed frames — use an AppKit layout stack or set a tested minimum size so the legend and Open action stay visible.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

- **WARNING:** When no `--content` argument is supplied, startup opens the picker (`main.m:525-529`). Canceling returns to the host with a black display and the static control legend; there is no visible “nothing loaded” instruction (`main.m:443-451`, `main.m:620-634`). Add a short empty-state line with the Open action as the next step.
- The main CTA is specific (`Open…`, `main.m:452-458`). The error explains both the problem and recovery action without exposing the selected path (`main.m:948-966`). The `OK` button is a conventional native alert dismissal label, not a primary task CTA.

### Pillar 2: Visuals (2/4)

- **WARNING:** The display test's `make_display_layer` creates a test-only root/video `CALayer` (`LFDisplayTests.m:92-119`) and checks that layer's rendered pixels at 1×/2× (`LFDisplayTests.m:219-299`). It does not instantiate or capture the production `LFHostView` (`main.m:38-68`, `main.m:113-159`). The real-window smoke checks visible/key-window state and completed presentation counts, not the window's pixel values (`main.m:1043-1055`, `run-native-smoke.sh:50-79`). A native screenshot was unavailable, so the actual interactive image and its placement remain unverified here. Extend the registered test to capture the production view/layer tree and assert the literal colors and letterboxing there.
- The intended hierarchy is simple and legible in source: a large display surface, a nearby control legend, and a separate Open button (`main.m:432-461`). The missing empty state makes the dominant black region ambiguous after picker cancellation.

### Pillar 3: Color (4/4)

- **No defect found in the inspected color implementation:** app chrome uses a black canvas/letterbox (`main.m:58-68`); guest pixels use the exact pinned 256-entry warm NTSC emulator palette (`LFDisplayAdapter.m:1-51`) and explicit red/green/blue/opaque-alpha extraction (`LFDisplayAdapter.m:105-119`). The literal-color test samples 13 declared indices and checks actual output from its test layer (`LFDisplayTests.m:28-42`, `LFDisplayTests.m:264-298`).
- There is no app accent-color sprawl. System-native controls supply their own appearance; the palette is game content rather than decorative chrome. The limitation on validating pixels from the production view is recorded under Visuals.

### Pillar 4: Typography (3/4)

- **WARNING:** No custom `NSFont` declarations appear in the host, so window chrome, button and label retain consistent AppKit system typography. However, the visible help is a single 20-point-high footer label containing both port mappings (`main.m:443-451`); the longer physical-key and sampling explanation is only in its accessibility help. Split the two port mappings into clearer groups if the control set grows, and keep the detailed guidance available to assistive technology.

### Pillar 5: Spacing (2/4)

- **WARNING:** The window is resizable from an initial 680×540 frame with no declared minimum content size (`main.m:413-421`). The game view, label and button use manual coordinates and unrelated values such as 12/40, 16/12 and 104/88 (`main.m:432-457`); there is no shared spacing token or constraint layout. Narrow resizing can clip the footer controls. Add a minimum-size policy or responsive AppKit stack and exercise the actual footer bounds at narrow sizes. The display-raster geometry tests do not cover footer layout (`LFDisplayTests.m:303-390`).

### Pillar 6: Experience Design (2/4)

- **WARNING:** The Open button is disabled during opening, close, picker presentation and error presentation (`main.m:531-535`), but the File menu's `Open…` item and Cmd+O action are created separately and never updated (`main.m:476-488`). Its handler silently returns while `_opening` or an alert/panel is active (`main.m:537-544`). Disable the menu item through the same state update or report why the command is unavailable.
- **WARNING:** `_opening` changes only the button's enabled state; the status label is initialized once with the key legend and is not updated to announce file loading (`main.m:443-451`, `main.m:658-671`, `main.m:850-876`). Add an accessible visible busy status for slower opens. The error alert appears after cleanup and supports retry; the existing event-loop tests cover picker cancel, failure alerts, retry and presentation (`07-02-SUMMARY.md`, `07-06-SUMMARY.md`).
- **Positive evidence:** The input help explains focus-safe controls and advance-start sampling (`main.m:439-451`); registered host tests cover all ten controls/focus loss, serialized timing, asynchronous close and one-time destruction (relocated report lines 35-46). No destructive confirmation is needed because the host does not persist a mutable game state in this phase.

---

## Files Audited

- `AGENTS.md`, `.planning/WORKFLOW.md`, `.planning/phases/07-silent-interactive-host/07-CONTEXT.md`
- `.planning/phases/07-silent-interactive-host/07-01-PLAN.md` through `07-06-PLAN.md`
- `.planning/phases/07-silent-interactive-host/07-01-SUMMARY.md` through `07-06-SUMMARY.md`
- `tests/installed-macos-host/main.m`, `LFDisplayAdapter.m`, `LFDisplayTests.m`, `LFInputState.m`, `LFHostSession.m`, `run-native-smoke.sh`
- `build/check/relocation-reports/relocate-libfuturo-relocate.OipK4p.txt`
