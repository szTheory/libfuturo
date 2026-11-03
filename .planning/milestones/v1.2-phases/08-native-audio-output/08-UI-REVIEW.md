# Phase 08 — UI Review

**Audited:** 2026-11-03  
**Baseline:** Abstract 6-pillar standards; no `UI-SPEC.md` exists. Phase 08 adds audio output to the existing native AppKit host and does not change its layout.  
**Screenshots:** Not captured. Ports 3000 and 5173 had no server; port 8080 served an unrelated Traefik Proxy page. The relocated smoke's backing-raster capture verifies game pixels and geometry, not the full window's visual composition.  
**Interaction captures:** off (`workflow.ui_interaction_capture` is false).

This is a code and evidence review, not a human judgment of visual feel. The visible host UI remains the Phase 07 game view, keyboard legend, and Open action. Phase 08 adds system audio without adding a visible audio control or state indicator.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | The content error is clear, but an audio or scheduler startup failure is presented as “Could not open content.” |
| 2. Visuals | 3/4 | The video view remains the focal point, but no full-window screenshot was available to assess composition. |
| 3. Color | 4/4 | The warm emulator palette and explicit sRGB presentation remain consistent and are checked at the production view. |
| 4. Typography | 3/4 | Native AppKit typography is consistent; the 20-point footer line combines both controller maps. |
| 5. Spacing | 2/4 | The resizable window uses fixed frames and has no minimum content size. |
| 6. Experience Design | 2/4 | Audio starts automatically after the buffer prime, with no visible mute, volume, or playback status control. |

**Overall: 17/24**

---

## Top 3 Priority Fixes

1. **Add an audio control and status** — audio begins automatically after the initial buffers are queued, with no visible way to mute or adjust it — provide an accessible mute or volume control and a concise audio state.
2. **Separate audio startup errors from content errors** — a scheduler/audio startup failure reaches the generic “Could not open content” alert — show a message that identifies the failed audio or playback action and offers a recovery path.
3. **Set a supported minimum window size** — the fixed footer and display frames can become cramped when the resizable window is reduced — define a minimum content size or use a native layout that adapts, then verify the smallest supported size.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

- **WARNING:** `showOpenError:` always displays “Could not open content” and “The selected content could not be opened…” (`main.m:1492-1495`). A failed scheduler start is delivered through that same callback after content has opened (`LFHostSession.m:712-718`, `main.m:989-1002`), so the message can describe the wrong failure.
- **Positive:** The main action says “Open…” and exposes the accessible label “Open content” (`main.m:927-933`). The content failure alert explains that the item must be supported and can be retried (`main.m:1492-1510`).
- **Carry-over:** Canceling the initial picker still leaves the black display without an unloaded-state instruction; the footer remains the controller legend (`main.m:918-926`).

### Pillar 2: Visuals (3/4)

- **Positive:** The game view uses most of the window and is separated from the controller legend and Open action (`main.m:907-937`). The automated production-view capture checks a generated frame's pixels and fit geometry, but no full-window screenshot was captured to review menu composition, window chrome, or narrow layouts.
- **Limit:** Phase 08 adds no visible audio affordance. The view remains the only visual content feedback while audio is queued and playing. The available automated capture covers the generated startup raster at the observed display scale; it is not an aesthetic review.

### Pillar 3: Color (4/4)

- **Positive:** The display keeps the documented warm NTSC emulator approximation and explicit opaque sRGB RGBA path. Literal palette checks and the relocated production-view capture verify the actual displayed raster (`07-07-SUMMARY.md`; `docs/native-macos-host.md:91-108`). Phase 08 introduces no new UI colors or conflicting accents.
- **Limit:** Color evidence covers the generated diagnostic and one observed display scale; it does not establish calibrated Atari hardware or CRT appearance.

### Pillar 4: Typography (3/4)

- **Positive:** The host uses native AppKit text and controls without introducing a second typography system. The view and legend expose accessibility labels/help (`main.m:914-926`).
- **WARNING:** The controller legend puts both port mappings into a single 20-point-high line (`main.m:918-926`). It can become cramped at smaller window sizes and is harder to scan than two short labels.

### Pillar 5: Spacing (2/4)

- **WARNING:** The window is resizable from a 680×540-point initial frame (`main.m:888-894`), while the display, footer, and Open action use manually positioned frames (`main.m:907-932`). No minimum content size is set, and the host has no layout check for a narrow window. The raster geometry test validates the game image, not footer/control spacing.

### Pillar 6: Experience Design (2/4)

- **WARNING:** The normal interactive path enables `LFAudioOutput` (`main.m:1340-1349`). It starts the engine/player after the initial buffer prime (`LFAudioOutput.m:241-253`), and subsequent `lf_advance` samples are scheduled for playback (`LFHostSession.m:287-295`). The UI offers no mute/volume control or visible playback state, so audio starts without an explicit user control.
- **WARNING:** The Open button is disabled while opening, but the footer label remains the controller legend and does not show “Opening…” or an audio error state (`main.m:918-926`, `main.m:1150-1163`). The separate Cmd+O item can remain enabled while the action is guarded, as recorded in the Phase 07 UI review.
- **Positive:** Failure cleanup is ordered before a generic error sheet, and the host can return to the picker for retry (`main.m:1492-1532`; `07-02-SUMMARY.md`). The audio guide accurately describes what live playback evidence establishes and what it does not (`docs/native-macos-host.md:101-115`).

---

## Files Audited

- `AGENTS.md`, `.planning/WORKFLOW.md`
- `.planning/phases/08-native-audio-output/08-01-PLAN.md`, `08-02-PLAN.md`
- `.planning/phases/08-native-audio-output/08-01-SUMMARY.md`, `08-02-SUMMARY.md`
- `.planning/phases/07-silent-interactive-host/07-UI-REVIEW.md`
- `tests/installed-macos-host/main.m`, `LFHostSession.m`, `LFAudioOutput.m`
- `docs/native-macos-host.md`
