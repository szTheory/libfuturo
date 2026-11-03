# Phase 07 — UI Review

**Audited:** 2026-11-03  
**Baseline:** Abstract 6-pillar standards and the locked decisions in `07-CONTEXT.md`; no `UI-SPEC.md` exists.
**Screenshots:** Not captured. This is a native AppKit host. Ports 3000 and 5173 had no server; port 8080 served an unrelated Traefik Proxy page.
**Interaction captures:** off (workflow.ui_interaction_capture is false)

This is a code and evidence review, not a human judgment of visual feel. The canonical relocated smoke now captures the bounded backing raster from the attached production `LFHostView`; it checks literal startup RGBA and actual view geometry. That integration evidence does not produce a screenshot for aesthetic review. No checks were rerun for this review.

The fresh Plan 07-07 evidence records backing scale 2, a 656×480-point view rendered to 1312×960 backing pixels, and a centered 960×726 video frame at `(176,117)`. The production marker and RGB/geometry controls passed in the canonical run recorded in `07-07-SUMMARY.md`. This covers the generated startup diagnostic and one observed display scale only.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Open and error messages are clear, but canceling the initial picker leaves a black canvas with no unloaded-state instruction. |
| 2. Visuals | 3/4 | The production view's pixels and letterbox geometry now have automated evidence; no screenshot was captured to assess visual composition. |
| 3. Color | 4/4 | The pinned emulator palette, explicit sRGB RGBA packing, and actual-view startup oracle agree. |
| 4. Typography | 3/4 | AppKit system typography is consistent, while the compact footer puts both controller maps on one line. |
| 5. Spacing | 2/4 | The resizable window uses fixed view frames and has no minimum content size or tested narrow-window layout. |
| 6. Experience Design | 2/4 | Error cleanup and retry are strong, but opening has no visible status and Cmd+O can silently do nothing while opening. |

**Overall: 17/24**

---

## Top 3 Priority Fixes

1. **Show unloaded and opening states** — after canceling the picker or during a slow load, the black canvas gives no progress or next step — add visible, accessible “No content loaded” and “Opening…” status text, then change it when the first frame is presented.
2. **Keep the File menu action in sync with Open** — Cmd+O stays enabled while opening, then returns without feedback — disable the menu item with the button or explain why it is unavailable.
3. **Define a narrow-window layout** — the fixed footer controls can become cramped as the resizable window shrinks — add a minimum content size or use an AppKit layout stack, then cover the smallest supported window in a native layout check.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

- **WARNING:** The footer always displays the key legend (`main.m:877-885`). With no `--content` argument, startup shows the picker (`main.m:971-975`); canceling returns to the black display without indicating that no content is loaded. Add a concise unloaded-state instruction next to the display.
- **Positive:** The primary button says `Open…` and exposes the accessible label “Open content” (`main.m:886-892`). Load errors are presented after cleanup and retain a recovery action; the earlier event-loop tests cover retry (`07-02-SUMMARY.md`).

### Pillar 2: Visuals (3/4)

- **Resolved since the prior review:** `LFHostView` now captures its existing attached layer tree only after the current frame's generation and sequence have completed presentation (`main.m:199-221`). It uses a bounded sRGB RGBA backing capture (`main.m:225-284`); the canonical smoke checks literal startup colors and actual 320:242 fit, letterboxing, nearest filters, and corruption controls (`07-07-SUMMARY.md`).
- **Positive:** The source hierarchy gives the raster most of the window, with a separate controller legend and Open action (`main.m:866-895`). The software raster check addresses the prior black-canvas uncertainty at the production view boundary.
- **Limit:** No screenshot or visual-feel review was produced. The automated evidence covers one generated startup image at one observed 2× backing scale; it does not evaluate menu composition, multiple display configurations, or broader content appearance.

### Pillar 3: Color (4/4)

- **No defect found in the inspected color path:** the adapter maps the pinned warm NTSC table to explicit opaque RGBA bytes (`LFDisplayAdapter.m:95-124`). `LFDisplayTests.m` carries literal expectations for 13 palette indices, and the production-view smoke independently checks the generated startup raster (`LFDisplayTests.m:28-42`, `main.m:334-365`, `07-07-SUMMARY.md`).
- The actual-view capture uses an sRGB color space and explicit byte order (`main.m:250-284`). The host correctly describes the palette as an emulator approximation, not calibrated Atari hardware or CRT output (`main.m:873-885`).

### Pillar 4: Typography (3/4)

- **WARNING:** No custom font declarations were found in the host; native controls use AppKit system typography. The visible legend is a single 20-point-high line containing both port mappings (`main.m:877-885`). Keep the detailed physical-key and sampling explanation in accessibility help, and consider separating the port mappings if the legend grows.

### Pillar 5: Spacing (2/4)

- **WARNING:** The window is resizable from a 680×540-point frame and has no declared minimum content size (`main.m:847-856`). The display, legend, and Open button use manual frames with fixed offsets (`main.m:866-895`). The raster geometry tests cover the game image, not footer layout at narrow window sizes (`LFDisplayTests.m:303-390`). Add a supported minimum or responsive native layout and test it.

### Pillar 6: Experience Design (2/4)

- **WARNING:** `_opening` disables the Open button, but the status label remains the key legend; no visible busy state is set during content loading (`main.m:877-885`, `main.m:977-981`, `main.m:1105-1120`). Show progress and a clear ready state after first presentation.
- **WARNING:** The File menu creates a separate `Open…`/Cmd+O item (`main.m:913-925`), while `updateOpenAction` updates only the button (`main.m:977-981`). The shared action is rejected by guards when opening or when a panel/alert is already active (`main.m:983-989`), leaving Cmd+O enabled with no feedback.
- **Positive:** Invalid content follows cleanup before showing a generic native error and supports retry; panel cancel, failure recovery and retry were exercised by the installed host (`07-02-SUMMARY.md`, `07-07-SUMMARY.md`). No destructive confirmation is needed for this phase's non-persistent host.

---

## Files Audited

- `AGENTS.md`, `.planning/WORKFLOW.md`, `.planning/phases/07-silent-interactive-host/07-CONTEXT.md`
- `.planning/phases/07-silent-interactive-host/07-01-PLAN.md` through `07-07-PLAN.md`
- `.planning/phases/07-silent-interactive-host/07-01-SUMMARY.md` through `07-07-SUMMARY.md`
- `tests/installed-macos-host/main.m`, `LFHostSession.m`, `LFDisplayAdapter.m`, `LFDisplayTests.m`, `LFInputState.m`, `run-native-smoke.sh`
- `cmake/CheckMacOSHostEvidence.cmake`
- `build/check/relocation-reports/relocate-libfuturo-relocate.WVbSpj.txt` and the evidence references in `07-07-SUMMARY.md`
